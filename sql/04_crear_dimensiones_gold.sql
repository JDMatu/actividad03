USE ClientesMedallion;
GO

IF OBJECT_ID('gold.DimCliente') IS NULL
CREATE TABLE gold.DimCliente (
    ClienteKey           INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente           INT NOT NULL UNIQUE,
    fecha_registro       DATE NOT NULL,           -- SCD0
    nombre               NVARCHAR(100) NOT NULL,  -- SCD1
    correo               NVARCHAR(150) NOT NULL,  -- SCD1
    ciudad_actual        NVARCHAR(80) NOT NULL,   -- SCD3
    ciudad_anterior      NVARCHAR(80) NULL,       -- SCD3
    segmento_actual      NVARCHAR(20) NOT NULL,   -- SCD4 (actual)
    fecha_actualizacion  DATE NOT NULL,
    LoteCargaId          INT NOT NULL
);
GO

IF OBJECT_ID('gold.DimClienteSCD2') IS NULL
CREATE TABLE gold.DimClienteSCD2 (
    ClienteSCD2Key       INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente           INT NOT NULL,
    segmento             NVARCHAR(20) NOT NULL,
    FechaInicio          DATE NOT NULL,
    FechaFin             DATE NOT NULL,
    EsActual             BIT NOT NULL,
    LoteCargaId          INT NOT NULL
);
GO

IF OBJECT_ID('gold.HistClienteSCD4') IS NULL
CREATE TABLE gold.HistClienteSCD4 (
    HistId               INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente           INT NOT NULL,
    nombre               NVARCHAR(100) NOT NULL,
    correo               NVARCHAR(150) NOT NULL,
    ciudad               NVARCHAR(80) NOT NULL,
    segmento             NVARCHAR(20) NOT NULL,
    FechaInicio          DATE NOT NULL,
    FechaFin             DATE NOT NULL,
    EsActual             BIT NOT NULL,
    LoteCargaId          INT NOT NULL
);
GO

IF OBJECT_ID('gold.DimClienteSCD6') IS NULL
CREATE TABLE gold.DimClienteSCD6 (
    ClienteSCD6Key       INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente           INT NOT NULL,
    segmento             NVARCHAR(20) NOT NULL,   -- tipo 2
    ciudad_historica     NVARCHAR(80) NOT NULL,   -- tipo 2
    ciudad_actual        NVARCHAR(80) NOT NULL,   -- tipo 1
    ciudad_anterior      NVARCHAR(80) NULL,       -- tipo 3
    FechaInicio          DATE NOT NULL,
    FechaFin             DATE NOT NULL,
    EsActual             BIT NOT NULL,
    LoteCargaId          INT NOT NULL
);
GO

IF OBJECT_ID('gold.ReporteCambioSCD0') IS NULL
CREATE TABLE gold.ReporteCambioSCD0 (
    ReporteId            INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente           INT NOT NULL,
    ValorGuardado        DATE NOT NULL,
    ValorRecibido        DATE NOT NULL,
    LoteCargaId          INT NOT NULL,
    FechaReporte         DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

-- Una sola versión vigente por cliente
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_SCD2_Vigente')
    CREATE UNIQUE INDEX UX_SCD2_Vigente ON gold.DimClienteSCD2 (id_cliente) WHERE EsActual = 1;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_SCD4_Vigente')
    CREATE UNIQUE INDEX UX_SCD4_Vigente ON gold.HistClienteSCD4 (id_cliente) WHERE EsActual = 1;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_SCD6_Vigente')
    CREATE UNIQUE INDEX UX_SCD6_Vigente ON gold.DimClienteSCD6 (id_cliente) WHERE EsActual = 1;
GO

SELECT TABLE_NAME AS tabla
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'gold'
ORDER BY TABLE_NAME;
GO
