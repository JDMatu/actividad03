USE ClientesMedallion;

DECLARE @Lote INT = (SELECT MAX(LoteCargaId) FROM etl.LoteCarga);
DECLARE @Modificados INT;

-- SCD3: ciudad_anterior recibe la ciudad que estaba y ciudad_actual la nueva
UPDATE d
SET d.ciudad_anterior = d.ciudad_actual,
    d.ciudad_actual = s.ciudad,
    d.fecha_actualizacion = s.fecha_actualizacion,
    d.LoteCargaId = @Lote
FROM gold.DimCliente d
JOIN stage.Cliente s ON s.id_cliente = d.id_cliente
WHERE s.LoteCargaId = @Lote
  AND d.ciudad_actual <> s.ciudad;

-- SCD4 (tabla actual): segmento vigente
UPDATE d
SET d.segmento_actual = s.segmento,
    d.fecha_actualizacion = s.fecha_actualizacion,
    d.LoteCargaId = @Lote
FROM gold.DimCliente d
JOIN stage.Cliente s ON s.id_cliente = d.id_cliente
WHERE s.LoteCargaId = @Lote
  AND d.segmento_actual <> s.segmento;

-- SCD4 (historial): cerrar la fila vigente si cambió algún atributo
UPDATE h
SET h.FechaFin = DATEADD(DAY, -1, s.fecha_actualizacion),
    h.EsActual = 0
FROM gold.HistClienteSCD4 h
JOIN stage.Cliente s ON s.id_cliente = h.id_cliente
WHERE s.LoteCargaId = @Lote
  AND h.EsActual = 1
  AND (h.nombre <> s.nombre OR h.correo <> s.correo
       OR h.ciudad <> s.ciudad OR h.segmento <> s.segmento);

SET @Modificados = @@ROWCOUNT;

-- SCD4 (historial): nueva fila vigente (cliente modificado o nuevo)
INSERT INTO gold.HistClienteSCD4 (id_cliente, nombre, correo, ciudad, segmento,
                                  FechaInicio, FechaFin, EsActual, LoteCargaId)
SELECT s.id_cliente, s.nombre, s.correo, s.ciudad, s.segmento,
       CASE WHEN EXISTS (SELECT 1 FROM gold.HistClienteSCD4 x WHERE x.id_cliente = s.id_cliente)
            THEN s.fecha_actualizacion
            ELSE s.fecha_registro
       END,
       '9999-12-31', 1, @Lote
FROM stage.Cliente s
WHERE s.LoteCargaId = @Lote
  AND NOT EXISTS (SELECT 1 FROM gold.HistClienteSCD4 h
                  WHERE h.id_cliente = s.id_cliente AND h.EsActual = 1);

-- SCD6 tipo 1 y 3: ciudad actual y anterior en todas las filas del cliente
UPDATE v
SET v.ciudad_anterior = v.ciudad_actual,
    v.ciudad_actual = s.ciudad
FROM gold.DimClienteSCD6 v
JOIN stage.Cliente s ON s.id_cliente = v.id_cliente
WHERE s.LoteCargaId = @Lote
  AND v.ciudad_actual <> s.ciudad;

-- SCD6 tipo 2: cerrar la versión vigente si cambió segmento o ciudad
UPDATE v
SET v.FechaFin = DATEADD(DAY, -1, s.fecha_actualizacion),
    v.EsActual = 0
FROM gold.DimClienteSCD6 v
JOIN stage.Cliente s ON s.id_cliente = v.id_cliente
WHERE s.LoteCargaId = @Lote
  AND v.EsActual = 1
  AND (v.segmento <> s.segmento OR v.ciudad_historica <> s.ciudad);

-- SCD6 tipo 2: nueva versión vigente (cliente modificado o nuevo)
INSERT INTO gold.DimClienteSCD6 (id_cliente, segmento, ciudad_historica, ciudad_actual,
                                 ciudad_anterior, FechaInicio, FechaFin, EsActual, LoteCargaId)
SELECT s.id_cliente, s.segmento, s.ciudad, s.ciudad,
       (SELECT MAX(x.ciudad_anterior) FROM gold.DimClienteSCD6 x WHERE x.id_cliente = s.id_cliente),
       CASE WHEN EXISTS (SELECT 1 FROM gold.DimClienteSCD6 x WHERE x.id_cliente = s.id_cliente)
            THEN s.fecha_actualizacion
            ELSE s.fecha_registro
       END,
       '9999-12-31', 1, @Lote
FROM stage.Cliente s
WHERE s.LoteCargaId = @Lote
  AND NOT EXISTS (SELECT 1 FROM gold.DimClienteSCD6 v
                  WHERE v.id_cliente = s.id_cliente AND v.EsActual = 1);

UPDATE etl.LoteCarga
SET ClientesModificados = ISNULL(ClientesModificados, 0) + @Modificados,
    Estado = 'PUBLICADO',
    FechaFin = SYSDATETIME()
WHERE LoteCargaId = @Lote;

SELECT LoteCargaId, ArchivoOrigen, Estado, FilasBronze, FilasValidas, FilasRechazadas,
       ClientesNuevos, ClientesModificados, CambiosSCD0
FROM etl.LoteCarga
ORDER BY LoteCargaId;
