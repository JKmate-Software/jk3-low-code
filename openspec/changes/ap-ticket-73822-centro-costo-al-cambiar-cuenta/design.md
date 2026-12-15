# Design

## Context

Motivación en `proposal.md` (Why). Estado técnico relevado el 2026-12-15:

- **Botón**: `CONTROL_FORM_5541_ONPINTARCELDA` llama a `getResolucionImputacion` con la cuenta de la grilla, pero
  `PROC_GET_RESULTO_IMP_CC` busca el renglón por (asiento, cuenta, ítem). Con la cuenta cambiada y sin guardar no lo
  encuentra y devuelve `CON_CENTRO_COSTO = 0`.
- **Modal**: `PROC_GET_DIST_CENTROS` tiene la misma búsqueda y además exige `ASIGNA_CENTRO_COSTO = 1`.
- La PK de `DET_ASIENTOS_MODULOS` es (`COD_ASIENTO`, `ITEM`): la cuenta no hace falta para ubicar el renglón.
- **Grabado del modal** (frame): `eliminarImpDeTmodXCCI` borra la distribución del ítem, de cualquier cuenta, y
  `PROC_SET_IMPUTACION_CUENTA` actualiza `DET_ASIENTOS_MODULOS.COD_CUENTA` e inserta la nueva. Ya graba el cambio de
  cuenta del renglón en ese momento. Después el callback hace `location.reload()` y se pierde lo demás sin guardar.
- **Guardado del asiento**: `PROC_IMPUTAC_DET_MOD_ASEMI` respalda la distribución y `PROC_IMPUTAC_DET_MOD_DESDESEMI` la
  restaura completa, incluida la de la cuenta anterior. Si se eliminó un renglón distribuido, la restauración viola la
  FK y el evento ignora el error.
- La grilla marca `COD_CUENTA` como clave: al editar una fila guarda los valores viejos en `_CLAVESOLD_` y
  `_VALORESOLD_`.
- Los tres procedures tienen el mismo cuerpo en DESARROLLO y en `tepic-prod`.

## Goals / Non-Goals

**Goals:**

- Resolver el caso en los procedures, sin cambiar firmas, para que lo hereden todos sus consumidores.
- Que el guardado posterior del asiento siga funcionando después de grabar la distribución sin recargar.

**Non-Goals:**

- Diferir la grabación del modal hasta guardar el asiento.
- Optimizar la llamada a `getResolucionImputacion` por cada renglón.

## Decisions

**1. Buscar el renglón por (`COD_ASIENTO`, `ITEM`) en los dos procedures de consulta.** La cuenta recibida solo se usa
para buscar sus centros y su distribución. Con cuentas sin cambios el resultado es el mismo. Alternativa descartada:
agregar un parámetro con el importe o la cuenta nueva (riesgo ALTO para Delphi y los demás formularios).

**2. Quitar `ASIGNA_CENTRO_COSTO = 1` de `PROC_GET_DIST_CENTROS`.** Los centros salen siempre de
`ASIGNACION_CENTROS_CUENTAS`, así que una cuenta sin centros sigue devolviendo vacío. `PROC_GET_RESULTO_IMP_CC` ya
aplicaba "marca o centros asignados" y no cambia en eso. Alternativa descartada: exigir la marca en los dos, porque
esconde el botón en las 18 cuentas de Tepic hasta que se corrija la configuración.

**3. Restaurar solo la distribución que coincide con el renglón.** `PROC_IMPUTAC_DET_MOD_DESDESEMI` hace `INNER JOIN` con
`DET_ASIENTOS_MODULOS` por asiento, ítem y cuenta. Resuelve la huérfana y la falla por renglón eliminado. Alternativa
descartada: borrar la distribución al cambiar la cuenta en la grilla, porque se perdería aunque se cancele la edición.

**4. Reemplazar `location.reload()` por repintar la grilla** (`FuncionesGrillas.recargar("CONTROL_FORM_5541")`) en
`FrameGrabarCentroCosto_Callback`. Antes de repintar, si la fila distribuida tiene `_CLAVESOLD_`/`_VALORESOLD_`, se
igualan a `_claves`/`_valores` y se actualiza `#GRID_DATA_5540`: la cuenta nueva ya está en la base, y el guardado
posterior no debe buscar el renglón por la cuenta vieja. `centroCostos_Click` guarda el índice de la fila en una
variable del formulario para que el callback sepa cuál es. Alternativa descartada: guardar el asiento completo antes
de abrir el modal, porque obliga a tener el asiento balanceado a mitad de la edición.

**5. Quitar el alta al vuelo** (`getDetalleAsientoModXCodigo` + `setDetalleAsientoModulos`) de `centroCostos_Click`,
comentada con fecha. Corregir solo el typo sería peor: insertaría el renglón y el guardado del asiento lo insertaría de
nuevo con la misma PK; `abm/guardar` informa éxito aunque falle el insert del detalle. Hoy un renglón nuevo no muestra
el botón, porque no tiene `COD_ASIENTO`, y eso se mantiene.

**6. Total del modal con `parsearImporte`** en lugar de `parseFloat`: un importe recién tipeado tiene el formato de la
empresa y `parseFloat("1,234.50")` da 1. Los callbacks de error que se tocan pasan de `alert` a `BSAlert`.

## Risks / Trade-offs

- [El cambio de cuenta queda grabado al confirmar el modal aunque después se cancele la edición] → es el comportamiento
  actual; se mantiene.
- [Si se cambia también el importe y no se guardó, el botón queda en rojo después de distribuir] → el procedure compara
  con el importe grabado; pasa a verde al guardar el asiento. Se verifica en la task 3.4.
- [Al volver a guardar un asiento viejo se limpian sus distribuciones huérfanas] → esperado: no corresponden a ninguna
  cuenta del renglón.
- [El diálogo Delphi lista centros de cuentas sin la marca] → es el mismo criterio que el botón de JK3.
- [Tareas en paralelo sobre `abm/frame_asientos_modulos`, tomado por otro desarrollador] → no se modifica; solo hereda
  el cambio de `PROC_GET_RESULTO_IMP_CC`.

## Migration Plan

1. Aplicar los tres scripts en DESARROLLO y después el evento.
2. Para Tepic: los tres procedures van por el repositorio central de migraciones y el formulario por su despliegue
   habitual. El orden es procedures primero; con el formulario viejo siguen siendo compatibles.
3. Rollback: scripts de `db-scripts/asientos_modulos/rollback/` y la versión previa de `FORM_SCRIPTS`.
