# Resultados — carga inicial (lote 1)

Archivo: `data/source/clientes_lote_inicial.csv` · Ejecutado por: Alejandro Corrales Rivera · Fecha: 2026-12-04

## Conteos por capa (script 07, consulta 1)

| Medida | Esperado | Obtenido |
|---|---|---|
| Filas en Bronze | 10 | 10 |
| Válidas en Silver | 10 | 10 |
| Rechazadas | 0 | 0 |
| Clientes nuevos | 10 | 10 |
| Clientes modificados | 0 | 0 |
| Cambios SCD0 reportados | 0 | 0 |
| Cuadre Bronze = Silver | OK | OK |

## Gold (script 07, consulta 11)

| Tabla | Filas esperadas | Vigentes esperadas | Obtenido |
|---|---|---|---|
| gold.DimCliente | 10 | 10 | 10 |
| gold.DimClienteSCD2 | 10 | 10 | 10 |
| gold.HistClienteSCD4 | 10 | 10 | 10 |
| gold.DimClienteSCD6 | 10 | 10 | 10 |
| gold.ReporteCambioSCD0 | 0 | — | 0 |

## Limpieza comprobada en Silver/Gold

| Cliente | Valor en el archivo | Valor esperado en Gold | Obtenido |
|---|---|---|---|
| 1001 | `ANA.RODRIGUEZ@CORREO.COM` | `ana.rodriguez@correo.com` | `ana.rodriguez@correo.com` |
| 1002 | `"  Carlos Mora "`, `estandar` | `Carlos Mora`, `Estandar` | `Carlos Mora`, `Estandar` |
| 1003 | `Estándar` | `Estandar` | `Estandar` |
| 1005 | `"  heredia  "`, `PREMIUM` | `HEREDIA`, `Premium` | `HEREDIA`, `Premium` |

## Pruebas de integridad (consulta 9)

Todas deben decir OK: **sí** (las 4 pruebas en OK)

## Evidencias

- `evidencias/01_inicial_conteos.png`
- `evidencias/02_inicial_dimcliente.png`
- `evidencias/03_inicial_integridad.png`
- `evidencias/04_inicial_totales_gold.png`
