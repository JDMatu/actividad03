# Reglas SCD

Cada SCD compara el último lote de `stage.Cliente` con Gold, uniendo por `id_cliente` (clave de negocio). Las tablas con historial tienen además una clave sustituta (`IDENTITY`), `FechaInicio`, `FechaFin` y `EsActual`.

Cuando se crea una versión nueva, empieza en `fecha_actualizacion` y la anterior termina el día antes. La versión vigente tiene `FechaFin = 9999-12-31` y `EsActual = 1`. La primera versión de un cliente nuevo empieza en su `fecha_registro`.

## Resumen

| SCD | Atributo | Tabla | Qué pasa cuando cambia | Script |
|---|---|---|---|---|
| 0 | `fecha_registro` | `gold.DimCliente` | No se modifica. Se anota en `gold.ReporteCambioSCD0` | 05 |
| 1 | `nombre`, `correo` | `gold.DimCliente` | Se sobrescribe; no queda historial | 05 |
| 2 | `segmento` | `gold.DimClienteSCD2` | Se cierra la versión vigente y se inserta una nueva | 05 |
| 3 | `ciudad` | `gold.DimCliente` | `ciudad_anterior` ← la que estaba; `ciudad_actual` ← la nueva | 06 |
| 4 | nombre, correo, ciudad, segmento | Actual: `gold.DimCliente`. Historial: `gold.HistClienteSCD4` | La tabla actual tiene el valor vigente; en el historial se cierra la fila vigente y se inserta una nueva | 06 |
| 6 | `segmento` y `ciudad` | `gold.DimClienteSCD6` | Tipo 2: versión nueva con `ciudad_historica`. Tipo 1: `ciudad_actual` igual en todas las filas. Tipo 3: `ciudad_anterior` | 06 |

## Ejemplos con los datos de prueba (lote posterior, 2026-12-01)

**SCD0 — 1006.** El archivo trae `fecha_registro` 2023-05-09; Gold tiene 2024-05-09. Gold no cambia y el reporte guarda los dos valores.

**SCD1 — 1003 y 1009.** 1003 cambia el correo a `maria.jimenez@empresa.cr`; 1009 cambia el nombre a "Valeria Rojas Soto". El valor viejo desaparece.

**SCD2 — 1004 y 1007.**

| id_cliente | segmento | FechaInicio | FechaFin | EsActual |
|---|---|---|---|---|
| 1004 | Estandar | 2024-03-22 | 2026-11-30 | 0 |
| 1004 | Premium | 2026-12-01 | 9999-12-31 | 1 |
| 1007 | Estandar | 2024-06-18 | 2026-11-30 | 0 |
| 1007 | Corporativo | 2026-12-01 | 9999-12-31 | 1 |

**SCD3 — 1005 y 1007.** 1005: anterior HEREDIA, actual ALAJUELA. 1007: anterior LIMÓN, actual CARTAGO. Solo guarda un nivel: si se muda otra vez, HEREDIA se pierde.

**SCD4 — 1003, 1004, 1005, 1007 y 1009.** `gold.DimCliente` muestra solo lo vigente; `gold.HistClienteSCD4` tiene 2 filas para cada uno (17 filas en total, 12 vigentes).

**SCD6 — 1007** (cambia ciudad y segmento):

| segmento | ciudad_historica | ciudad_actual | ciudad_anterior | FechaInicio | FechaFin | EsActual |
|---|---|---|---|---|---|---|
| Estandar | LIMÓN | CARTAGO | LIMÓN | 2024-06-18 | 2026-11-30 | 0 |
| Corporativo | CARTAGO | CARTAGO | LIMÓN | 2026-12-01 | 9999-12-31 | 1 |

`ciudad_historica` dice dónde vivía en esa versión; `ciudad_actual` dice dónde vive hoy, desde cualquier fila; `ciudad_anterior` guarda la ciudad previa.

## Por qué no se duplica al reprocesar

- Los clientes y versiones nuevas se insertan con `NOT EXISTS` (solo si no existen).
- Los `UPDATE` solo tocan filas donde el valor es distinto.
- El reporte SCD0 no repite una diferencia ya reportada.
- Los índices únicos `WHERE EsActual = 1` impiden dos versiones vigentes.
