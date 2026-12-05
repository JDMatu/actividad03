# Bitácora de ejecuciones

Cada integrante agrega **una fila al final** después de ejecutar el proceso completo en su máquina (fases 1, 2 y 3 de la guía). Antes de editar: `git checkout main && git pull origin main`.

Resultado esperado en cada ejecución: lote 1 = 10/10/0, lote 2 = 15/9/6, lote 3 = 15/9/6; Gold final 12 · 14 · 17 · 15 · 1; pruebas de integridad todas OK.

| Fecha | Integrante | Rol | Versión de SQL Server | Fases completadas | Lotes (bronze / válidas / rechazadas) | Gold final (Dim · SCD2 · SCD4 · SCD6 · SCD0) | Integridad | Observaciones |
|---|---|---|---|---|---|---|---|---|
| 2026-12-04 | Alejandro Corrales Rivera | P4 | 2025 Developer (17.0.1155.3) | 1, 2, 3 | 10/10/0 · 15/9/6 · 15/9/6 | 12 · 14 · 17 · 15 · 1 | OK | Sin errores. Lote 3 (reproceso): nuevos 0, modificados 0, SCD0 0. |
