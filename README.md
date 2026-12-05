# Actividad 03 — Arquitectura Medallion y SCD en SQL Server

ETL en T-SQL que carga archivos CSV de clientes por tres capas (Bronze → Silver → Gold) y aplica los tipos de dimensión lentamente cambiante SCD0, SCD1, SCD2, SCD3, SCD4 y SCD6.


## Requisitos

- SQL Server 2017 o más nuevo (recomendado 2019/2022 Developer o Express).
- SQL Server Management Studio (SSMS).

## Estructura

```
actividad-03-medallion-scd/
├── README.md
├── docs/
│   ├── arquitectura-medallion.md   capas, flujo, reglas de validación e integridad
│   ├── reglas-scd.md               qué SCD aplica a cada atributo y cómo se implementa
│   └── diagrama-flujo.puml
├── data/source/
│   ├── clientes_lote_inicial.csv    10 clientes nuevos
│   └── clientes_lote_posterior.csv  cambios, 2 nuevos, 1 duplicado y 5 inválidos
├── sql/
│   ├── 00_crear_base_datos_y_esquemas.sql
│   ├── 01_crear_tablas_bronze_stage.sql
│   ├── 02_cargar_archivos_a_bronze.sql
│   ├── 03_transformar_y_validar_stage.sql
│   ├── 04_crear_dimensiones_gold.sql
│   ├── 05_aplicar_scd0_scd1_scd2.sql
│   ├── 06_aplicar_scd3_scd4_scd6.sql
│   └── 07_consultas_verificacion.sql
├── logs/ejecuciones.md
└── entregables/
    ├── resultados_carga_inicial.md
    ├── resultados_carga_posterior.md
    └── evidencias/
```

## Cómo ejecutar

Abrir cada script en SSMS y presionar F5. Por cada lote el orden es **02 → 03 → 05 → 06**; los scripts 03, 05 y 06 siempre trabajan sobre el último lote cargado.

| Fase | Pasos |
|---|---|
| 1. Carga inicial | `00` → `01` → `02` (PASO A) → `03` → `04` → `05` → `06` → `07` |
| 2. Carga posterior | `02` (seleccionar el PASO B y F5) → `03` → `05` → `06` → `07` |
| 3. Reproceso | `02` (PASO B otra vez) → `03` → `05` → `06` → `07`: Bronze guarda un lote nuevo y Gold no cambia |

## Resultados esperados

| | Lote 1 (inicial) | Lote 2 (posterior) | Lote 3 (reproceso) |
|---|---|---|---|
| Filas en Bronze | 10 | 15 | 15 |
| Válidas / rechazadas | 10 / 0 | 9 / 6 | 9 / 6 |
| Clientes nuevos | 10 | 2 | 0 |
| Clientes modificados | 0 | 5 | 0 |
| Cambios SCD0 reportados | 0 | 1 | 0 |

Gold al final: `DimCliente` 12 · `DimClienteSCD2` 14 (12 vigentes) · `HistClienteSCD4` 17 (12 vigentes) · `DimClienteSCD6` 15 (12 vigentes) · `ReporteCambioSCD0` 1.

## Asignación de SCD

| Atributo | SCD | Dónde |
|---|---|---|
| `fecha_registro` | 0 — no se cambia, se reporta | `gold.DimCliente` + `gold.ReporteCambioSCD0` |
| `nombre`, `correo` | 1 — se sobrescribe | `gold.DimCliente` |
| `segmento` | 2 — versiones con fechas | `gold.DimClienteSCD2` |
| `ciudad` | 3 — actual y anterior | `gold.DimCliente` |
| nombre, correo, ciudad, segmento | 4 — tabla actual + historial | `gold.DimCliente` + `gold.HistClienteSCD4` |
| `segmento` + `ciudad` | 6 — 1 + 2 + 3 | `gold.DimClienteSCD6` |