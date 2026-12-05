USE ClientesMedallion;
GO

IF OBJECT_ID('etl.LoteCarga') IS NULL
CREATE TABLE etl.LoteCarga (
    LoteCargaId          INT IDENTITY(1,1) PRIMARY KEY,
    ArchivoOrigen        NVARCHAR(200) NOT NULL,
    FechaInicio          DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FechaFin             DATETIME2(0) NULL,
    Estado               VARCHAR(20) NOT NULL DEFAULT 'INGESTADO',  -- INGESTADO, VALIDADO, PUBLICADO
    FilasBronze          INT NULL,
    FilasValidas         INT NULL,
    FilasRechazadas      INT NULL,
    ClientesNuevos       INT NULL,
    ClientesModificados  INT NULL,
    CambiosSCD0          INT NULL
);
GO

-- Tabla de paso para el BULK INSERT
IF OBJECT_ID('bronze.ClienteTemporal') IS NULL
CREATE TABLE bronze.ClienteTemporal (
    id_cliente           NVARCHAR(500) NULL,
    nombre               NVARCHAR(500) NULL,
    correo               NVARCHAR(500) NULL,
    ciudad               NVARCHAR(500) NULL,
    segmento             NVARCHAR(500) NULL,
    fecha_registro       NVARCHAR(500) NULL,
    fecha_actualizacion  NVARCHAR(500) NULL
);
GO

IF OBJECT_ID('bronze.ClienteRaw') IS NULL
CREATE TABLE bronze.ClienteRaw (
    BronzeId             INT IDENTITY(1,1) PRIMARY KEY,
    LoteCargaId          INT NOT NULL REFERENCES etl.LoteCarga(LoteCargaId),
    ArchivoOrigen        NVARCHAR(200) NOT NULL,
    FechaIngesta         DATETIME2(0) NOT NULL,
    id_cliente           NVARCHAR(500) NULL,
    nombre               NVARCHAR(500) NULL,
    correo               NVARCHAR(500) NULL,
    ciudad               NVARCHAR(500) NULL,
    segmento             NVARCHAR(500) NULL,
    fecha_registro       NVARCHAR(500) NULL,
    fecha_actualizacion  NVARCHAR(500) NULL
);
GO

IF OBJECT_ID('stage.Cliente') IS NULL
CREATE TABLE stage.Cliente (
    StageId              INT IDENTITY(1,1) PRIMARY KEY,
    LoteCargaId          INT NOT NULL REFERENCES etl.LoteCarga(LoteCargaId),
    id_cliente           INT NOT NULL,
    nombre               NVARCHAR(100) NOT NULL,
    correo               NVARCHAR(150) NOT NULL,
    ciudad               NVARCHAR(80) NOT NULL,
    segmento             NVARCHAR(20) NOT NULL,
    fecha_registro       DATE NOT NULL,
    fecha_actualizacion  DATE NOT NULL,
    CONSTRAINT UQ_StageCliente UNIQUE (LoteCargaId, id_cliente)
);
GO

IF OBJECT_ID('stage.ClienteRechazado') IS NULL
CREATE TABLE stage.ClienteRechazado (
    RechazoId            INT IDENTITY(1,1) PRIMARY KEY,
    LoteCargaId          INT NOT NULL REFERENCES etl.LoteCarga(LoteCargaId),
    id_cliente           NVARCHAR(500) NULL,
    nombre               NVARCHAR(500) NULL,
    correo               NVARCHAR(500) NULL,
    ciudad               NVARCHAR(500) NULL,
    segmento             NVARCHAR(500) NULL,
    fecha_registro       NVARCHAR(500) NULL,
    fecha_actualizacion  NVARCHAR(500) NULL,
    MotivoRechazo        NVARCHAR(200) NOT NULL
);
GO

SELECT TABLE_SCHEMA AS esquema, TABLE_NAME AS tabla
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('etl', 'bronze', 'stage')
ORDER BY TABLE_SCHEMA, TABLE_NAME;
GO
