# Resultados — carga posterior (lote 2) y reproceso (lote 3)

Archivo: `data/source/clientes_lote_posterior.csv` · Ejecutado por: Alejandro Corrales Rivera · Fecha: 2026-12-04

## Conteos por lote (script 07, consulta 1)

| Medida | Lote 2 esperado | Lote 2 obtenido | Lote 3 (reproceso) esperado | Lote 3 obtenido |
|---|---|---|---|---|
| Filas en Bronze | 15 | 15 | 15 | 15 |
| Válidas | 9 | 9 | 9 | 9 |
| Rechazadas | 6 | 6 | 6 | 6 |
| Clientes nuevos | 2 | 2 | 0 | 0 |
| Clientes modificados | 5 | 5 | 0 | 0 |
| Cambios SCD0 reportados | 1 | 1 | 0 | 0 |

## Rechazos (consulta 2, lote 2)

| id_cliente | Motivo esperado | Obtenido |
|---|---|---|
| 1009 (fila con fecha 2026-11-20) | id_cliente duplicado en el lote | id_cliente duplicado en el lote |
| ABC | id_cliente no es un numero entero positivo | id_cliente no es un numero entero positivo |
| 1013 | correo con formato invalido | correo con formato invalido |
| 1014 | segmento no permitido | segmento no permitido |
| 1015 | nombre vacio | nombre vacio |
| 1016 | fecha_registro invalida | fecha_registro invalida |

## Resultado por SCD

| SCD | Caso | Esperado | Obtenido |
|---|---|---|---|
| 0 | 1006 | `fecha_registro` sigue en 2024-05-09; 1 fila en `gold.ReporteCambioSCD0` (recibido 2023-05-09) | Sí |
| 1 | 1003 | correo `maria.jimenez@empresa.cr` | Sí |
| 1 | 1009 | nombre `Valeria Rojas Soto` | Sí |
| 2 | 1004 | Estandar 2024-03-22 → 2026-11-30 (0); Premium 2026-12-01 → 9999-12-31 (1) | Sí |
| 2 | 1007 | Estandar → 2026-11-30 (0); Corporativo desde 2026-12-01 (1) | Sí |
| 3 | 1005 | ciudad_anterior HEREDIA, ciudad_actual ALAJUELA | Sí |
| 3 | 1007 | ciudad_anterior LIMÓN, ciudad_actual CARTAGO | Sí |
| 4 | 1003, 1004, 1005, 1007, 1009 | 2 filas cada uno en `gold.HistClienteSCD4`; `segmento_actual` de 1004 = Premium | Sí |
| 6 | 1007 | Fila cerrada: Estandar / histórica LIMÓN / actual CARTAGO / anterior LIMÓN. Vigente: Corporativo / CARTAGO / CARTAGO / LIMÓN | Sí |
| — | 1008 | Sin cambios | Sí |
| — | 1011, 1012 | Clientes nuevos en todas las tablas Gold | Sí |

## Gold final (consulta 11) — igual después del reproceso

| Tabla | Filas | Vigentes | Obtenido después del lote 2 | Obtenido después del lote 3 |
|---|---|---|---|---|
| gold.DimCliente | 12 | 12 | 12 | 12 |
| gold.DimClienteSCD2 | 14 | 12 | 14 | 14 |
| gold.HistClienteSCD4 | 17 | 12 | 17 | 17 |
| gold.DimClienteSCD6 | 15 | 12 | 15 | 15 |
| gold.ReporteCambioSCD0 | 1 | — | 1 | 1 |

## Reproceso

- Al cargar otra vez el mismo archivo, Bronze crea el lote 3 con 15 filas: **sí**
- Gold queda igual que después del lote 2: **sí**

## Evidencias

- `evidencias/10_posterior_conteos.png`
- `evidencias/11_posterior_rechazos.png`
- `evidencias/12_posterior_dimcliente.png`
- `evidencias/13_posterior_scd0.png`
- `evidencias/14_posterior_scd2.png`
- `evidencias/15_posterior_scd3.png`
- `evidencias/16_posterior_scd4.png`
- `evidencias/17_posterior_scd6.png`
- `evidencias/18_posterior_integridad.png`
- `evidencias/19_posterior_totales_gold.png`
- `evidencias/21_reproceso_conteos.png`
- `evidencias/22_reproceso_totales_gold.png`
