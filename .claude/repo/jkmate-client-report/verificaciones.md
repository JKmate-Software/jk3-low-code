# Verificaciones propias de jk3-low-code

Se suman a `references/verificaciones.md` del plugin: acá van solo las rutas de este repo y las
reglas que dependen de JK3. La base de producción de cada cliente está en su `preferencias.md`.

| Afirmación | Dónde confirmarla en este repo | Caso que la originó |
|---|---|---|
| "Hay N registros por corregir" / "ya se corrigió" | `db-scripts/*/aplicados/`, `otras-bases/` y `rollback/` del período (un rollback sobre la base de producción con el código del caso significa que la corrección se corrió), y `tasks.md` | Tepic 11/2026: el proposal decía 182 renglones de Embotelladora del Nayar por corregir, pero el rollback `tasa0-prov-10258` mostraba que ya se habían corregido |
| "El procedimiento no cambia su firma" | Proposal de cada change que lo toca | Tepic 11/2026: se afirmó que ninguno cambiaba, pero `PROC_DATOS_ARTICULOS` y `PROC_EXPORTAR_DIOT_BORRADOR` sí cambiaron |
| "Está implementado" un ajuste anotado "para el change definitivo" | El código o el `tasks.md` del change definitivo | Tepic 11/2026: el descuento de ajustes de saldo 2025 en abonos 2026 estaba solo anotado |
| "Tiene respaldo" | `rollback/` del formulario u objeto, `otras-bases/*rollback*` o `sql-prod/**/*rollback*` del change | — |
| "En producción" para un cambio de formulario (JK3-ADA, `FORM_SCRIPTS`) | `tasks.md` del change: una tarea "Verificación ... tras el pase a <base de producción>" marcada con "Hecho (fecha)" confirma que está en producción. Solo si no hay ninguna, va como "Terminado (próxima actualización)" o se pregunta | Tepic 22–28/11/2026: la tarea 6898 (cambio de tipo de comprobante) se informó como "próxima actualización", pero `tasks.md` 2.3 registraba la verificación en producción del 23/11 |
| Registros corregidos en producción | El resultado en `tasks.md` para la base de producción (por ejemplo, "tepic-prod: 189 + 2 = 191"), no el conteo en DESARROLLO ni una suma de otra base | Tepic 22–28/11/2026: la tarea 6951 se informó con 194 contratos sin estado; en producción fueron 191 |
| Fecha "vacía" o "sin fecha" en datos migrados | `design.md` del change: los datos migrados pueden tener `1900-01-01` (fecha inválida), no NULL | Tepic 22–27/11/2026: la tarea 7008 se informó como "fecha de baja vacía"; eran 457 contratos con 1900-01-01 |
