USE master;
GO

IF DB_ID('ClientesMedallion') IS NULL
    CREATE DATABASE ClientesMedallion;
GO

USE ClientesMedallion;
GO

IF SCHEMA_ID('etl') IS NULL EXEC('CREATE SCHEMA etl');
IF SCHEMA_ID('bronze') IS NULL EXEC('CREATE SCHEMA bronze');
IF SCHEMA_ID('stage') IS NULL EXEC('CREATE SCHEMA stage');
IF SCHEMA_ID('gold') IS NULL EXEC('CREATE SCHEMA gold');
GO

SELECT name AS esquema
FROM sys.schemas
WHERE name IN ('etl', 'bronze', 'stage', 'gold');
GO

/* Reinicio: borra la base completa (seleccionar y ejecutar)
USE master;
ALTER DATABASE ClientesMedallion SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE ClientesMedallion;
*/
