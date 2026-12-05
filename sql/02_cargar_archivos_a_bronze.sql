USE ClientesMedallion;
GO

-- Carga inicial
IF EXISTS (SELECT 1 FROM etl.LoteCarga WHERE ArchivoOrigen = 'clientes_lote_inicial.csv')
BEGIN
    PRINT 'El lote inicial ya estaba cargado.';
END
ELSE
BEGIN
    TRUNCATE TABLE bronze.ClienteTemporal;

    BULK INSERT bronze.ClienteTemporal
    FROM 'C:\repos\actividad-03-medallion-scd\data\source\clientes_lote_inicial.csv'
    WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',',
          ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

    IF NOT EXISTS (SELECT 1 FROM bronze.ClienteTemporal)
    BEGIN
        PRINT 'ERROR: no se cargó ninguna fila. Revisar la ruta del archivo.';
        RETURN;
    END

    INSERT INTO etl.LoteCarga (ArchivoOrigen, Estado)
    VALUES ('clientes_lote_inicial.csv', 'INGESTADO');

    DECLARE @LoteA INT = SCOPE_IDENTITY();

    INSERT INTO bronze.ClienteRaw (LoteCargaId, ArchivoOrigen, FechaIngesta,
        id_cliente, nombre, correo, ciudad, segmento, fecha_registro, fecha_actualizacion)
    SELECT @LoteA, 'clientes_lote_inicial.csv', SYSDATETIME(),
        id_cliente, nombre, correo, ciudad, segmento, fecha_registro, fecha_actualizacion
    FROM bronze.ClienteTemporal;

    UPDATE etl.LoteCarga
    SET FilasBronze = (SELECT COUNT(*) FROM bronze.ClienteRaw WHERE LoteCargaId = @LoteA)
    WHERE LoteCargaId = @LoteA;
END
GO

/* Carga posterior y reproceso (seleccionar desde TRUNCATE hasta el final y ejecutar)

TRUNCATE TABLE bronze.ClienteTemporal;

BULK INSERT bronze.ClienteTemporal
FROM 'C:\repos\actividad-03-medallion-scd\data\source\clientes_lote_posterior.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',',
      ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

IF NOT EXISTS (SELECT 1 FROM bronze.ClienteTemporal)
BEGIN
    PRINT 'ERROR: no se cargó ninguna fila. Revisar la ruta del archivo.';
    RETURN;
END

INSERT INTO etl.LoteCarga (ArchivoOrigen, Estado)
VALUES ('clientes_lote_posterior.csv', 'INGESTADO');

DECLARE @LoteB INT = SCOPE_IDENTITY();

INSERT INTO bronze.ClienteRaw (LoteCargaId, ArchivoOrigen, FechaIngesta,
    id_cliente, nombre, correo, ciudad, segmento, fecha_registro, fecha_actualizacion)
SELECT @LoteB, 'clientes_lote_posterior.csv', SYSDATETIME(),
    id_cliente, nombre, correo, ciudad, segmento, fecha_registro, fecha_actualizacion
FROM bronze.ClienteTemporal;

UPDATE etl.LoteCarga
SET FilasBronze = (SELECT COUNT(*) FROM bronze.ClienteRaw WHERE LoteCargaId = @LoteB)
WHERE LoteCargaId = @LoteB;

*/

SELECT LoteCargaId, ArchivoOrigen, Estado, FilasBronze, FechaInicio
FROM etl.LoteCarga
ORDER BY LoteCargaId;
GO
