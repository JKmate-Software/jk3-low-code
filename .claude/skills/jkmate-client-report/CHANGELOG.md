# CHANGELOG — jkmate-client-report

Cambios al skill, con su motivo. Los que salen del paso 6 indican el cliente de origen.

| Fecha | Cambio | Motivo | Origen |
|---|---|---|---|
| 2026-11-22 | Versión inicial: informes gerencial y por área, con numeración compartida | Pedido del desarrollador | Tepic |
| 2026-11-22 | Salida en `.md` versionado en lugar de Claude Docs | Preferencia del desarrollador: versionar; la conversión a PDF u otro medio queda a su criterio | Tepic |
| 2026-11-22 | Regla de verificar afirmaciones de estado contra `aplicados/`, `rollback/` y `tasks.md` | En la prueba, tres datos del proposal estaban desactualizados | Tepic |
| 2026-11-22 | Ciclo de mejora: paso 0 (diff `.generado/` contra lo revisado, continuidad), paso 6 (propuestas con confirmación), glosario, filtros, verificaciones, indicadores, preferencias por cliente, preguntas recibidas e informe consolidado | Pedido del desarrollador | Tepic |
| 2026-11-23 | Herramienta `scripts/informe_pdf.py` y `graficos.json` por período: PDF con estilo formal y gráficos (kpis, columnas, barras) generados a partir de las tablas | Pedido del desarrollador: PDF con gráficos para enviar al cliente | Tepic |
| 2026-11-23 | Firma del informe desde `DEV_FIRMA_INFORMES` del `.env` (separada del autor de git usado para relevar) | El usuario de git ("Andres") no sirve como firma formal; cada desarrollador define la suya | Tepic |
