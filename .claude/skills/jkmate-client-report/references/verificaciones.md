# Verificaciones antes de afirmar

El `proposal.md` describe la situación al proponer, no la final. Antes de escribir una afirmación de
este tipo, confirmala donde indica la tabla. Se amplía con el paso 6 cada vez que un dato resulte
desactualizado o incorrecto.

| Afirmación | Dónde confirmarla | Caso que la originó |
|---|---|---|
| "Hay N registros por corregir" / "ya se corrigió" | `db-scripts/*/aplicados/` y `rollback/` del período (un rollback con el código del caso significa que la corrección se corrió), y `tasks.md` | Tepic 11/2026: el proposal decía 182 renglones de Embotelladora del Nayar por corregir, pero el rollback `tasa0-prov-10258` mostraba que ya se habían corregido |
| "El procedimiento no cambia su firma" | Proposal de cada change que lo toca: buscar "nueva columna de salida", "parámetros nuevos" | Tepic 11/2026: se afirmó que ninguno cambiaba, pero `PROC_DATOS_ARTICULOS` y `PROC_EXPORTAR_DIOT_BORRADOR` sí cambiaron |
| "Está implementado" un ajuste anotado "para el change definitivo" | El código o el `tasks.md` del change definitivo. Si solo figura como nota, es un pendiente | Tepic 11/2026: el descuento de ajustes de saldo 2025 en abonos 2026 estaba solo anotado |
| "Tiene respaldo" | `rollback/` del formulario o `sql-prod/**/*rollback*` del change | — |
| "En producción" | Preguntar al desarrollador por los changes que van por migración; los aplicados directo figuran en `aplicados/` con base de producción | — |
| Cifras de impacto (filas, importes) | El encabezado del script en `aplicados/` (trae la verificación) o el documento de la exploración, no el proposal | — |
| Fecha de una decisión del cliente | La exploración o consulta con la respuesta registrada. Si solo existe la fecha del change, avisale al desarrollador que es aproximada | Tepic 11/2026: fechas de decisiones tomadas de la fecha del change |
