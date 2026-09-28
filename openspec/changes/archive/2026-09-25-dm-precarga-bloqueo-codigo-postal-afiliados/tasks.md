## 1. Dependencias

- [x] 1.1 Mostrar al desarrollador una tabla con el webservice a linkear (`PROC_GET_BARRIOS_X_LOCAL_PROV`,
  111741489) y, después de su confirmación, linkearlo con `linkear_webservice_formulario` al formulario 1002011645.
  Verificar: `listar_webservices_del_formulario` lo lista y aparece en `dependencias/dependencias.json`.

## 2. Lógica en SCRIPT (`1002011645-FORM_SCRIPTS.js`)

- [x] 2.1 Agregar la función `cargarCodigoPostalColonia(codBarrio)` según design.md, decisión 1: sale si no es
  `PRJ_MEXICO`; limpia `#codigo_postal`; llama a `WebserviceJKMT.Ejecutar("PROC_GET_BARRIOS_X_LOCAL_PROV", ...)`
  con `undefined` para localidad y provincia vacías; chequea que la respuesta no esté vacía; `BSAlert` en error;
  y descarta respuestas cuya colonia ya no sea la actual. Verificar: el archivo se guarda en el VFS (si `Write`
  falla por mtime, copiar desde el scratchpad) y la función aparece en el `.js` releído.
- [x] 2.2 En `inicializarCamposMexico()`, después del `.show()`, agregar `$("#codigo_postal").prop("disabled", true);`.
  Verificar releyendo el archivo.
- [x] 2.3 En `modificamosReg()`, llamar `cargarCodigoPostalColonia(valor_barrio)` después del `selectItem` de
  `COD_BARRIO`. En `limpiarInput()`, agregar `$("#codigo_postal").val("")`. Verificar releyendo el archivo.

## 3. Eventos que llaman a la función

- [x] 3.1 `1002011645-100202533-COD_BARRIO_ONSELECTITEM.js`: agregar `cargarCodigoPostalColonia(value);` y
  conservar el bloque viejo comentado con una nota fechada. Verificar releyendo el archivo.
- [x] 3.2 `1002011645-100202534-CONTROL_FORM_100202534_CLICKBUSCAR.js`: con `PRJ_MEXICO`, reemplazar la asignación
  `$("#codigo_postal").val(seleccionado.CODIGO_POSTAL)` por `cargarCodigoPostalColonia(seleccionado.COD_BARRIO)`
  después del `selectItem` de `COD_BARRIO`. Fuera de México se mantiene la línea original. Verificar releyendo el
  archivo.
- [x] 3.3 `1002011645-10084281-CHECKBARRIOTITULAR_CLICK.js`: llamar `cargarCodigoPostalColonia(codbarrio)` en la
  rama que marca el check y `cargarCodigoPostalColonia("")` en la rama que limpia. Verificar releyendo el archivo.
- [x] 3.4 `1002011645-10084294-COD_LOCALIDAD_ONSELECTITEM.js`: llamar `cargarCodigoPostalColonia("")` en la rama que
  limpia `COD_BARRIO`. Verificar releyendo el archivo.

## 4. Compilación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` para el formulario 1002011645 y esperar `exitoso: true`. Después,
  releer en frío `form.html` y buscar `codigo_postal` para confirmar que el control sigue renderizado como `<input>`.
  Ante la duda, confirmar en `eventos/` que los `.js` quedaron con el código nuevo, porque `form.html` no trae el JS
  de los eventos.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/crm_datos_afiliados.spec.js`, en una instancia con `PRJ_MEXICO` activo, con estos
  casos: selección de colonia con CP (el CP se carga); cambio de colonia (el CP se reemplaza); colonia sin CP (queda
  vacío); `codigo_postal` deshabilitado (`toBeDisabled()`); cambio de localidad (el CP se limpia). Verificar:
  `npx playwright test specs/crm_datos_afiliados.spec.js` pasa, con el toolchain aparte y sin `npm install` en
  `playwright/`. Si la instancia no tiene `PRJ_MEXICO`, dejar el spec con `test.skip` condicionado y anotarlo.

  - Nota (2026-09-25): DESARROLLO solo tiene `PRJ_PARAGUAY`, y `query_database` no estaba disponible para
    confirmarlo. Por decisión del desarrollador, el spec queda creado con `test.skip` justificado y los casos se
    cubren con la verificación manual 6.3.

## 6. Verificación manual

- [x] 6.1 Traer un cliente existente por documento cuyo CP guardado difiera del de su colonia, confirmar que se
  muestra el CP de la colonia, guardar y verificar en `DOMICILIOS.CODIGO_POSTAL` (con `query_database`, solo
  lectura) que se guardó el CP de la colonia. El desarrollador lo confirma con una captura o una descripción.
- [x] 6.2 Marcar y desmarcar `CHECKBARRIOTITULAR` y confirmar que el CP sigue a la colonia del titular y que se
  limpia al desmarcar. El desarrollador lo confirma con una captura o una descripción.
- [x] 6.3 En una instancia con `PRJ_MEXICO`, verificar que: elegir una colonia con CP lo carga; cambiar de colonia
  lo reemplaza; una colonia sin CP deja el campo vacío; `codigo_postal` no se puede editar, aun vacío; cambiar
  la localidad o limpiar la colonia vacía el CP; al editar un integrante desde la grilla (`modificamosReg`) se
  muestra el CP de su colonia. El desarrollador lo confirma con una captura o una descripción.

> Verificación manual 6.1–6.3 confirmada por el desarrollador (2026-09-25): "quedó la validación manual perfecta".
