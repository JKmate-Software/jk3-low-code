# Design

## Context

- `validarGuardar` (`eventos/1111111530-FORM_SCRIPTS.js:366`) se llama como `return validarGuardar();` al final de
  `FORM_ONBEFOREUPDATERECORD.js`, después de `normalizarImportesDetalle()` y del respaldo
  `PROC_IMPUTAC_DET_MOD_ASEMI`. Llama a `WebserviceJKMT.Ejecutar("PROC_VAL_CC_ASIENTO_MODULO", ..., false)`: el
  quinto parámetro es `asincrono`, así que la llamada es síncrona, pero los `return false` están dentro de los
  callbacks y la función siempre devuelve `true`.
- `PROC_VAL_CC_ASIENTO_MODULO(COD_ASIENTO)` lee `DET_ASIENTOS_MODULOS` + `CUENTAS` (`ASIGNA_CENTRO_COSTO = 1`) +
  `IMPUTACIONES_DET_MOD` de la base y devuelve `RESULTADO` 0/1 y `MENSAJE_ERROR` (sin cuentas pendientes, o
  distribuciones que no suman 100).
- `FORM_ONAFTERUPDATERECORD.js` solo ejecuta `PROC_IMPUTAC_DET_MOD_DESDESEMI` (síncrono), que restaura la
  distribución respaldada. Recién después de eso la base tiene el detalle y las imputaciones finales. Ahí está
  disponible `clave` (el `COD_ASIENTO`).
- Al guardar, la plataforma llama a `FORM_ONAFTERUPDATERECORD` y enseguida recarga la página
  (`location.href = ...`, `api/cABMForm.js:771-778`). `BSAlert` no frena esa recarga: un aviso mostrado en ese
  evento desaparece casi al instante (el `alert` nativo sí la frenaba).
- `CONTROL_FORM_5541_ANTESAGREGARFILAFORM.js` calcula `ultimoItem + 1` con el `ITEM` de la última fila no
  eliminada de `FuncionesGrillas.data("CONTROL_FORM_5541").fila`. Los valores de la grilla son texto, por eso
  concatena. Termina con `return false` después de `agregarFilaInline` (agrega la fila él mismo).

## Goals / Non-Goals

**Goals:**
- Que el aviso refleje lo grabado y no muestre `alert` nativos.
- Que el ítem nuevo sea consecutivo y no repita ni desborde.

**Non-Goals:**
- Bloquear el guardado por centros de costo: un renglón nuevo recién existe en la base después de guardar, y
  recién ahí se puede distribuir. Bloquear antes impediría guardar renglones nuevos con cuenta que asigna C.C
  (decisión del desarrollador: avisar después de guardar).
- Avisar en el alta (`onAfterInsertRecord`): hoy no se valida en el alta y en un asiento nuevo todavía no se
  pudo distribuir nada.
- Cambiar `PROC_VAL_CC_ASIENTO_MODULO`. Ese SP solo considera `ASIGNA_CENTRO_COSTO = 1`, mientras que el change
  `ap-ticket-73822-centro-costo-al-cambiar-cuenta` muestra el botón C.C también para cuentas con centros
  asignados y sin la marca. Unificar el criterio en la validación queda fuera de este change.
- Renumerar ítems ya grabados con la numeración vieja.

## Decisions

1. **Validar en `onAfterUpdateRecord`, después de `PROC_IMPUTAC_DET_MOD_DESDESEMI`.** Es el primer momento en
   que la base tiene el detalle y las imputaciones finales. Las dos llamadas son síncronas, así que basta con el
   orden en el evento.
   - *Alternativa descartada*: validar en `onBefore` mandando la grilla a un SP nuevo. Exige un SP nuevo y
     sigue sin resolver el caso de los renglones nuevos.
2. **`validarGuardar` pasa a ser `avisarCentrosCostoPendientes(codAsiento)`, sin valor de retorno.**
   - Recibe la clave del evento, en lugar de leer `ABMForm.clave`.
   - Si la respuesta está vacía, no hace nada: no se espera respuesta vacía de un SP con `SUSPEND`. Si
     `RESULTADO` es 0, deja `MENSAJE_ERROR` para mostrar después de la recarga (decisión 3). Si falla el callback
     de error, deja "Error al validar los centros de costo: " + error.
   - La función vieja queda comentada con fecha. El nombre nuevo evita que alguien la vuelva a usar como
     validación bloqueante.
   - En `FORM_ONBEFOREUPDATERECORD.js`, `return validarGuardar();` pasa a `return true;`, con la línea vieja
     comentada y fechada.
3. **El mensaje se guarda en `sessionStorage` y se muestra en `onLoad`.** `avisarCentrosCostoPendientes` deja
   `{ codAsiento, mensaje }` en la clave `AVISO_CC_ASIENTO_MODULO`. `mostrarAvisoCentrosCosto()`, al final de
   `FORM_ONLOAD.js`, la borra y muestra el mensaje con `BSAlert` si es del asiento abierto.
   - Se ve una sola vez: refrescar la página no lo repite.
   - *Alternativa descartada*: validar en `onLoad` cuando la URL trae `realizado=actualizado`. El aviso se
     repetiría con cada refresco.
   - Al recargar, la plataforma también llama a `BSAlert("Registro modificado correctamente")`, después de
     `FORM_ONLOAD`. `BSAlert` ignora un segundo mensaje mientras hay uno abierto: cuando hay aviso de centros de
     costo, se ve ese y no la confirmación de guardado.
4. **Ítem nuevo = máximo numérico + 1.** `data.reduce((max, f) => Math.max(max, parseInt(f.ITEM, 10) || 0), 0) + 1`
   sobre las filas con `_ESTADO_ != 3`.
   - El filtro de eliminadas se mantiene como está hoy.
   - Con grilla vacía da 1.
   - `parseInt(...) || 0` tolera un `ITEM` vacío en una fila recién agregada.
   - El código viejo queda comentado con fecha.

## Risks / Trade-offs

- [Un asiento queda guardado con cuentas sin distribuir, igual que hoy] → el aviso ahora es fiel y el botón C.C
  rojo marca el renglón. El usuario distribuye y vuelve a guardar.
- [Ítems de la numeración vieja muy altos (por ejemplo 3111111) dejan poco margen hasta el máximo de INTEGER] →
  con máximo + 1 cada renglón suma de a uno. Un asiento ya desbordado no se pudo guardar, así que no existe en
  la base.
- [El change del ticket 73822 edita el mismo `FORM_SCRIPTS.js`] → implementar sobre la versión vigente y releer
  en frío el archivo completo antes de compilar.

## Migration Plan

Sin migración de datos. Para volver atrás, se descomentan las líneas viejas de los eventos, se quita la llamada a
`mostrarAvisoCentrosCosto()` de `FORM_ONLOAD.js` y se compila.
