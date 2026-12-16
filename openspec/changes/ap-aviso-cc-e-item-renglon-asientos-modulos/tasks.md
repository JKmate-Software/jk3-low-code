# Tasks

Formulario: `JK3-ADA/Forms/1111111530-asientos_modulos/` (formId 1111111530). Solo se editan eventos existentes
(Edit sobre el `.js`, código completo y relectura en frío contra el original). No hay tools estructurales ni
scripts de BD.

## 1. Aviso de centros de costo después de guardar

- [ ] 1.1 En `eventos/1111111530-FORM_SCRIPTS.js`, comentar `validarGuardar` con fecha y agregar
  `avisarCentrosCostoPendientes(codAsiento)`:
  - solo con `existePrecompilador("PRJ_PLENITUD")`;
  - `WebserviceJKMT.Ejecutar("PROC_VAL_CC_ASIENTO_MODULO", { COD_ASIENTO: codAsiento }, ..., false)`;
  - `BSAlert(MENSAJE_ERROR)` si `RESULTADO == 0`, `BSAlert` en el callback de error, sin `alert` ni valor de
    retorno.

  Verificar con `node --check` sobre una copia en el scratchpad y con `grep -n "alert(" ` (sin `alert` nativo
  nuevo).
- [ ] 1.2 En `eventos/1111111530-FORM_ONBEFOREUPDATERECORD.js`, reemplazar `return validarGuardar();` por
  `return true;` y dejar la línea vieja comentada con fecha. Verificar que `normalizarImportesDetalle()` y
  `PROC_IMPUTAC_DET_MOD_ASEMI` siguen intactos (relectura en frío).
- [ ] 1.3 En `eventos/1111111530-FORM_ONAFTERUPDATERECORD.js`, agregar `avisarCentrosCostoPendientes(clave);`
  después de la llamada a `PROC_IMPUTAC_DET_MOD_DESDESEMI`, sin tocarla. Verificar con relectura en frío.

## 2. Numeración del renglón nuevo

- [ ] 2.1 En `eventos/1111111530-5540-CONTROL_FORM_5541_ANTESAGREGARFILAFORM.js`, calcular el ítem como
  `max(parseInt(ITEM) || 0) + 1` sobre las filas con `_ESTADO_ != 3`, y 1 con la grilla vacía. Dejar el cálculo
  viejo comentado con fecha y mantener `agregarFilaInline(...)` y `return false`. Verificar con
  `node --check` (envuelto en función) y relectura en frío.

## 3. Compilación y verificación

- [ ] 3.1 `compilar_y_previsualizar` (formId 1111111530) con `exitoso: true`. Después, buscar en `form.html` el
  código nuevo (`avisarCentrosCostoPendientes`, `parseInt(`) para confirmar que quedó compilado.

## 4. Testing con Claude in Chrome (DESARROLLO, `PRJ_PLENITUD`)

- [ ] 4.1 En un asiento con ítems 1-3, agregar dos renglones: deben quedar `ITEM` 4 y 5. Guardar y confirmar con
  un `SELECT` sobre `DET_ASIENTOS_MODULOS` que se grabaron sin error.
- [ ] 4.2 En un asiento con ítems de la numeración vieja (por ejemplo 1332101, con 31 y 311), agregar un renglón:
  debe quedar `ITEM` 312, sin renumerar los existentes.
- [ ] 4.3 Guardar un asiento con un renglón de cuenta con `ASIGNA_CENTRO_COSTO = 1` sin distribuir:
  - no aparece `alert` nativo antes de guardar;
  - el asiento se graba;
  - después aparece el `BSAlert` "Las siguientes cuentas no tienen CC: <cuenta>".

  Cambiar la cuenta de un renglón distribuido sin redistribuir y guardar: el aviso nombra la cuenta nueva.
- [ ] 4.4 Guardar un asiento con todo distribuido al 100 %: sin aviso. Si hay un asiento con una distribución
  que no suma 100 % (o se arma con un `UPDATE` de prueba en DESARROLLO), confirmar el aviso
  "no distribuyen el 100%".

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `asientos_modulos` ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico
  (no hay spec nuevo): `npm test -- -g "asientos_modulos" --project=DESARROLLO`, con el toolchain externo de
  `playwright/README.md`. Exit 78 = entorno inalcanzable, se reporta.
