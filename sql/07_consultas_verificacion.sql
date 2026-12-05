USE ClientesMedallion;
GO

-- 1) Conteos por lote y capa
SELECT LoteCargaId, ArchivoOrigen, Estado,
       FilasBronze, FilasValidas, FilasRechazadas,
       ClientesNuevos, ClientesModificados, CambiosSCD0,
       CASE WHEN FilasBronze = FilasValidas + FilasRechazadas THEN 'OK' ELSE 'NO CUADRA' END AS Cuadre
FROM etl.LoteCarga
ORDER BY LoteCargaId;

-- 2) Rechazados
SELECT LoteCargaId, id_cliente, nombre, correo, segmento, fecha_registro,
       fecha_actualizacion, MotivoRechazo
FROM stage.ClienteRechazado
ORDER BY LoteCargaId, RechazoId;

-- 3) Estado actual (SCD0, SCD1, SCD3, SCD4 actual)
SELECT id_cliente,
       fecha_registro   AS [SCD0 fecha_registro],
       nombre           AS [SCD1 nombre],
       correo           AS [SCD1 correo],
       ciudad_actual    AS [SCD3 ciudad_actual],
       ciudad_anterior  AS [SCD3 ciudad_anterior],
       segmento_actual  AS [SCD4 segmento_actual],
       fecha_actualizacion, LoteCargaId
FROM gold.DimCliente
ORDER BY id_cliente;

-- 4) SCD0: cambios reportados y no aplicados
SELECT r.id_cliente, r.ValorGuardado, r.ValorRecibido,
       d.fecha_registro AS ValorActualEnGold, r.LoteCargaId
FROM gold.ReporteCambioSCD0 r
JOIN gold.DimCliente d ON d.id_cliente = r.id_cliente;

-- 5) SCD2: historial de segmento
SELECT id_cliente, segmento, FechaInicio, FechaFin, EsActual, LoteCargaId
FROM gold.DimClienteSCD2
ORDER BY id_cliente, FechaInicio;

-- 6) SCD2: segmento de cada cliente en una fecha
SELECT id_cliente, segmento
FROM gold.DimClienteSCD2
WHERE '2026-11-15' BETWEEN FechaInicio AND FechaFin
ORDER BY id_cliente;

-- 7) SCD3: cambios de ciudad
SELECT id_cliente, nombre, ciudad_anterior, ciudad_actual
FROM gold.DimCliente
WHERE ciudad_anterior IS NOT NULL;

-- 8) SCD4: historial de clientes con más de una versión
SELECT id_cliente, nombre, correo, ciudad, segmento, FechaInicio, FechaFin, EsActual
FROM gold.HistClienteSCD4
WHERE id_cliente IN (SELECT id_cliente FROM gold.HistClienteSCD4
                     GROUP BY id_cliente HAVING COUNT(*) > 1)
ORDER BY id_cliente, FechaInicio;

-- 9) SCD6: versiones con ciudad histórica, actual y anterior
SELECT id_cliente, segmento, ciudad_historica, ciudad_actual, ciudad_anterior,
       FechaInicio, FechaFin, EsActual
FROM gold.DimClienteSCD6
WHERE id_cliente IN (SELECT id_cliente FROM gold.DimClienteSCD6
                     GROUP BY id_cliente HAVING COUNT(*) > 1)
ORDER BY id_cliente, FechaInicio;

-- 10) Integridad
SELECT 'Un cliente por fila en DimCliente' AS Prueba,
       CASE WHEN (SELECT COUNT(*) FROM gold.DimCliente)
               = (SELECT COUNT(DISTINCT id_cliente) FROM gold.DimCliente)
            THEN 'OK' ELSE 'FALLA' END AS Resultado
UNION ALL
SELECT 'Una versión vigente por cliente en SCD2, SCD4 y SCD6',
       CASE WHEN (SELECT COUNT(*) FROM gold.DimCliente) = (SELECT COUNT(*) FROM gold.DimClienteSCD2  WHERE EsActual = 1)
             AND (SELECT COUNT(*) FROM gold.DimCliente) = (SELECT COUNT(*) FROM gold.HistClienteSCD4 WHERE EsActual = 1)
             AND (SELECT COUNT(*) FROM gold.DimCliente) = (SELECT COUNT(*) FROM gold.DimClienteSCD6  WHERE EsActual = 1)
            THEN 'OK' ELSE 'FALLA' END
UNION ALL
SELECT 'Bronze = válidas + rechazadas en todos los lotes',
       CASE WHEN EXISTS (SELECT 1 FROM etl.LoteCarga
                         WHERE FilasBronze <> FilasValidas + FilasRechazadas)
            THEN 'FALLA' ELSE 'OK' END
UNION ALL
SELECT 'Todo cliente de Gold viene de una fila válida de Silver',
       CASE WHEN EXISTS (SELECT 1 FROM gold.DimCliente d
                         WHERE NOT EXISTS (SELECT 1 FROM stage.Cliente s WHERE s.id_cliente = d.id_cliente))
            THEN 'FALLA' ELSE 'OK' END;

-- 11) Totales de Gold
SELECT 'gold.DimCliente' AS Tabla, COUNT(*) AS Filas FROM gold.DimCliente
UNION ALL SELECT 'gold.DimClienteSCD2', COUNT(*) FROM gold.DimClienteSCD2
UNION ALL SELECT 'gold.HistClienteSCD4', COUNT(*) FROM gold.HistClienteSCD4
UNION ALL SELECT 'gold.DimClienteSCD6', COUNT(*) FROM gold.DimClienteSCD6
UNION ALL SELECT 'gold.ReporteCambioSCD0', COUNT(*) FROM gold.ReporteCambioSCD0;
GO
