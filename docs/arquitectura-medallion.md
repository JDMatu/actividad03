# Arquitectura Medallion

Base de datos: `ClientesMedallion` (SQL Server 2017 o más nuevo).

## Capas y esquemas

| Capa | Esquema | Tablas | Qué guarda |
|---|---|---|---|
| Control | `etl` | `etl.LoteCarga` | Una fila por archivo cargado: archivo, fechas, estado y conteos por capa |
| Bronze | `bronze` | `bronze.ClienteTemporal`, `bronze.ClienteRaw` | El CSV tal cual, todo como texto, con `LoteCargaId`, `ArchivoOrigen` y `FechaIngesta`. Nunca se borra un lote anterior |
| Silver | `stage` | `stage.Cliente`, `stage.ClienteRechazado` | Datos limpios y con tipos (una fila por cliente en cada lote) y filas rechazadas con su motivo |
| Gold | `gold` | `DimCliente`, `DimClienteSCD2`, `HistClienteSCD4`, `DimClienteSCD6`, `ReporteCambioSCD0` | Dimensiones con las reglas SCD |

## Flujo por cada archivo (lote)

1. **Script 02 — Bronze.** `BULK INSERT` del CSV a `bronze.ClienteTemporal` (tabla de paso), se crea el lote en `etl.LoteCarga` y las filas se copian a `bronze.ClienteRaw` con los datos de auditoría. Estado: `INGESTADO`.
2. **Script 03 — Silver.** Limpia, valida y quita duplicados del último lote. Las válidas van a `stage.Cliente`, las inválidas a `stage.ClienteRechazado`. Estado: `VALIDADO`.
3. **Scripts 05 y 06 — Gold.** Aplican SCD0, 1 y 2 (05) y SCD3, 4 y 6 (06) con los datos del último lote. Estado: `PUBLICADO`.
4. **Script 07 — Verificación.** Conteos entre capas, cada SCD y pruebas de integridad.

El orden por lote siempre es **02 → 03 → 05 → 06**.

## Reglas de validación (Silver)

**Limpieza previa:** se quitan espacios al inicio y al final (`LTRIM(RTRIM())`), el correo pasa a minúsculas, la ciudad a MAYÚSCULAS y el segmento se escribe siempre igual (`Estandar`, `Premium` o `Corporativo`, sin importar mayúsculas ni la tilde de "Estándar").

**Validaciones**, en este orden; se guarda el primer motivo que falle:

| # | Regla | Motivo |
|---|---|---|
| 1 | `id_cliente` no vacío | id_cliente vacio |
| 2 | `id_cliente` es número entero mayor que 0 | id_cliente no es un numero entero positivo |
| 3 | `nombre` no vacío | nombre vacio |
| 4 | `correo` no vacío | correo vacio |
| 5 | `correo` con forma `algo@algo.algo` | correo con formato invalido |
| 6 | `ciudad` no vacía | ciudad vacia |
| 7 | `segmento` es Estandar, Premium o Corporativo | segmento no permitido |
| 8 | `fecha_registro` es fecha válida (yyyy-mm-dd) | fecha_registro invalida |
| 9 | `fecha_actualizacion` es fecha válida (yyyy-mm-dd) | fecha_actualizacion invalida |
| 10 | `fecha_actualizacion` no es menor que `fecha_registro` | fecha_actualizacion menor que fecha_registro |
| 11 | Largo máximo: nombre 100, correo 150, ciudad 80 | texto demasiado largo |
| 12 | Un `id_cliente` por lote: se queda la fila con `fecha_actualizacion` más reciente | id_cliente duplicado en el lote |

En `stage.ClienteRechazado` se guarda el valor original (sin limpiar) y el motivo.

## Integridad

- En cada lote: filas de Bronze = válidas + rechazadas (lo muestran los scripts 03 y 07).
- `stage.Cliente` tiene `UNIQUE (LoteCargaId, id_cliente)`: un cliente por lote.
- Gold tiene índices únicos filtrados (`WHERE EsActual = 1`): un cliente no puede tener dos versiones vigentes.
- **Reproceso:** cargar otra vez el mismo archivo crea un lote nuevo en Bronze (queda el registro de que llegó), pero Gold no cambia, porque cada paso de Gold solo inserta lo que no existe (`NOT EXISTS`) y solo actualiza lo que es distinto.
