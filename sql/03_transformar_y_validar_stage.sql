USE ClientesMedallion;

DECLARE @Lote INT = (SELECT MAX(LoteCargaId) FROM etl.LoteCarga);

DELETE FROM stage.Cliente WHERE LoteCargaId = @Lote;
DELETE FROM stage.ClienteRechazado WHERE LoteCargaId = @Lote;

-- 1) Limpieza
IF OBJECT_ID('tempdb..#Limpio') IS NOT NULL DROP TABLE #Limpio;

SELECT
    BronzeId,
    LTRIM(RTRIM(id_cliente))     AS id_cliente,
    LTRIM(RTRIM(nombre))         AS nombre,
    LOWER(LTRIM(RTRIM(correo)))  AS correo,
    UPPER(LTRIM(RTRIM(ciudad)))  AS ciudad,
    CASE UPPER(LTRIM(RTRIM(segmento)))
        WHEN 'ESTANDAR'    THEN 'Estandar'
        WHEN N'ESTÁNDAR'   THEN 'Estandar'
        WHEN 'PREMIUM'     THEN 'Premium'
        WHEN 'CORPORATIVO' THEN 'Corporativo'
        ELSE LTRIM(RTRIM(segmento))
    END                          AS segmento,
    LTRIM(RTRIM(fecha_registro)) AS fecha_registro,
    LTRIM(RTRIM(REPLACE(fecha_actualizacion, CHAR(13), ''))) AS fecha_actualizacion,
    CAST(NULL AS NVARCHAR(200))  AS MotivoRechazo
INTO #Limpio
FROM bronze.ClienteRaw
WHERE LoteCargaId = @Lote;

-- 2) Validación: queda el primer motivo que falle (NULL = válida)
UPDATE #Limpio
SET MotivoRechazo = CASE
    WHEN ISNULL(id_cliente, '') = ''                          THEN 'id_cliente vacio'
    WHEN TRY_CONVERT(INT, id_cliente) IS NULL
      OR TRY_CONVERT(INT, id_cliente) <= 0                    THEN 'id_cliente no es un numero entero positivo'
    WHEN ISNULL(nombre, '') = ''                              THEN 'nombre vacio'
    WHEN ISNULL(correo, '') = ''                              THEN 'correo vacio'
    WHEN correo NOT LIKE '%_@_%._%'                           THEN 'correo con formato invalido'
    WHEN ISNULL(ciudad, '') = ''                              THEN 'ciudad vacia'
    WHEN segmento NOT IN ('Estandar', 'Premium', 'Corporativo') OR segmento IS NULL
                                                              THEN 'segmento no permitido'
    WHEN TRY_CONVERT(DATE, fecha_registro, 23) IS NULL        THEN 'fecha_registro invalida'
    WHEN TRY_CONVERT(DATE, fecha_actualizacion, 23) IS NULL   THEN 'fecha_actualizacion invalida'
    WHEN TRY_CONVERT(DATE, fecha_actualizacion, 23)
       < TRY_CONVERT(DATE, fecha_registro, 23)                THEN 'fecha_actualizacion menor que fecha_registro'
    WHEN LEN(nombre) > 100 OR LEN(correo) > 150 OR LEN(ciudad) > 80
                                                              THEN 'texto demasiado largo'
END;

-- 3) Duplicados: se conserva la fila más reciente de cada id_cliente
WITH Numeradas AS (
    SELECT MotivoRechazo,
           ROW_NUMBER() OVER (PARTITION BY TRY_CONVERT(INT, id_cliente)
                              ORDER BY TRY_CONVERT(DATE, fecha_actualizacion, 23) DESC, BronzeId DESC) AS fila
    FROM #Limpio
    WHERE MotivoRechazo IS NULL
)
UPDATE Numeradas
SET MotivoRechazo = 'id_cliente duplicado en el lote'
WHERE fila > 1;

-- 4) Válidas y rechazadas
INSERT INTO stage.Cliente (LoteCargaId, id_cliente, nombre, correo, ciudad, segmento,
                           fecha_registro, fecha_actualizacion)
SELECT @Lote,
       TRY_CONVERT(INT, id_cliente),
       nombre, correo, ciudad, segmento,
       TRY_CONVERT(DATE, fecha_registro, 23),
       TRY_CONVERT(DATE, fecha_actualizacion, 23)
FROM #Limpio
WHERE MotivoRechazo IS NULL;

INSERT INTO stage.ClienteRechazado (LoteCargaId, id_cliente, nombre, correo, ciudad, segmento,
                                    fecha_registro, fecha_actualizacion, MotivoRechazo)
SELECT @Lote, r.id_cliente, r.nombre, r.correo, r.ciudad, r.segmento,
       r.fecha_registro, r.fecha_actualizacion, l.MotivoRechazo
FROM #Limpio l
JOIN bronze.ClienteRaw r ON r.BronzeId = l.BronzeId
WHERE l.MotivoRechazo IS NOT NULL;

-- 5) Conteos del lote
UPDATE etl.LoteCarga
SET FilasValidas    = (SELECT COUNT(*) FROM stage.Cliente WHERE LoteCargaId = @Lote),
    FilasRechazadas = (SELECT COUNT(*) FROM stage.ClienteRechazado WHERE LoteCargaId = @Lote),
    Estado = 'VALIDADO'
WHERE LoteCargaId = @Lote;

SELECT LoteCargaId, ArchivoOrigen, FilasBronze, FilasValidas, FilasRechazadas,
       CASE WHEN FilasBronze = FilasValidas + FilasRechazadas THEN 'OK' ELSE 'NO CUADRA' END AS Cuadre
FROM etl.LoteCarga
WHERE LoteCargaId = @Lote;

SELECT id_cliente, nombre, correo, segmento, fecha_registro, fecha_actualizacion, MotivoRechazo
FROM stage.ClienteRechazado
WHERE LoteCargaId = @Lote;
