USE ClientesMedallion;

DECLARE @Lote INT = (SELECT MAX(LoteCargaId) FROM etl.LoteCarga);
DECLARE @Nuevos INT, @CambiosSCD0 INT;

-- Clientes nuevos
INSERT INTO gold.DimCliente (id_cliente, fecha_registro, nombre, correo,
                             ciudad_actual, ciudad_anterior, segmento_actual,
                             fecha_actualizacion, LoteCargaId)
SELECT s.id_cliente, s.fecha_registro, s.nombre, s.correo,
       s.ciudad, NULL, s.segmento,
       s.fecha_actualizacion, @Lote
FROM stage.Cliente s
WHERE s.LoteCargaId = @Lote
  AND NOT EXISTS (SELECT 1 FROM gold.DimCliente d WHERE d.id_cliente = s.id_cliente);

SET @Nuevos = @@ROWCOUNT;

-- SCD0: fecha_registro no se actualiza, solo se reporta el cambio
INSERT INTO gold.ReporteCambioSCD0 (id_cliente, ValorGuardado, ValorRecibido, LoteCargaId)
SELECT d.id_cliente, d.fecha_registro, s.fecha_registro, @Lote
FROM stage.Cliente s
JOIN gold.DimCliente d ON d.id_cliente = s.id_cliente
WHERE s.LoteCargaId = @Lote
  AND s.fecha_registro <> d.fecha_registro
  AND NOT EXISTS (SELECT 1 FROM gold.ReporteCambioSCD0 r
                  WHERE r.id_cliente = s.id_cliente
                    AND r.ValorRecibido = s.fecha_registro);

SET @CambiosSCD0 = @@ROWCOUNT;

-- SCD1: nombre y correo se sobrescriben
UPDATE d
SET d.nombre = s.nombre,
    d.correo = s.correo,
    d.fecha_actualizacion = s.fecha_actualizacion,
    d.LoteCargaId = @Lote
FROM gold.DimCliente d
JOIN stage.Cliente s ON s.id_cliente = d.id_cliente
WHERE s.LoteCargaId = @Lote
  AND (d.nombre <> s.nombre OR d.correo <> s.correo);

-- SCD2: cerrar la versión vigente si cambió el segmento
UPDATE v
SET v.FechaFin = DATEADD(DAY, -1, s.fecha_actualizacion),
    v.EsActual = 0
FROM gold.DimClienteSCD2 v
JOIN stage.Cliente s ON s.id_cliente = v.id_cliente
WHERE s.LoteCargaId = @Lote
  AND v.EsActual = 1
  AND v.segmento <> s.segmento;

-- SCD2: nueva versión vigente (cambio de segmento o cliente nuevo)
INSERT INTO gold.DimClienteSCD2 (id_cliente, segmento, FechaInicio, FechaFin, EsActual, LoteCargaId)
SELECT s.id_cliente,
       s.segmento,
       CASE WHEN EXISTS (SELECT 1 FROM gold.DimClienteSCD2 x WHERE x.id_cliente = s.id_cliente)
            THEN s.fecha_actualizacion
            ELSE s.fecha_registro
       END,
       '9999-12-31',
       1,
       @Lote
FROM stage.Cliente s
WHERE s.LoteCargaId = @Lote
  AND NOT EXISTS (SELECT 1 FROM gold.DimClienteSCD2 v
                  WHERE v.id_cliente = s.id_cliente AND v.EsActual = 1);

UPDATE etl.LoteCarga
SET ClientesNuevos = ISNULL(ClientesNuevos, 0) + @Nuevos,
    CambiosSCD0 = ISNULL(CambiosSCD0, 0) + @CambiosSCD0
WHERE LoteCargaId = @Lote;

SELECT @Lote AS Lote, @Nuevos AS ClientesNuevos, @CambiosSCD0 AS CambiosSCD0Reportados;
