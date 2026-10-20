## 1. Label RTN para PRJ_HONDURAS

- [x] 1.1 En `eventos/100384994-FORM_ONLOAD.js`, en el bloque `if/else if` de `existePrecompilador`
  que arma `#lblRucCli` (documento fiscal del cliente, líneas ~97-124), agregar la rama
  `PRJ_HONDURAS` -> "RTN", siguiendo el mismo patrón que las ramas existentes de PRJ_MEXICO/
  PRJ_ARGENTINA/PRJ_COLOMBIA (incluyendo el sufijo `" *"` cuando `lblReqDoc` indica campo
  requerido).
- [x] 1.2 Replicar la misma rama `PRJ_HONDURAS` -> "RTN" en el bloque análogo que arma
  `#lblRucSol` (documento fiscal del solicitante), en el mismo archivo.
- [x] 1.3 Editar el `.js` de evento directamente (evento ya existente, no requiere
  `crear_evento_formulario`).

## 2. Domicilio Retiro siempre editable

- [x] 2.1 En `eventos/100384994-FORM_SCRIPTS.js`, en la función `bloquearCamposExtinto()`
  (~línea 2197), quitar `"#txtDomRetFin"` del arreglo de IDs que se pasa a `toggleCampos()`, sin
  modificar el resto de los IDs del arreglo.
- [x] 2.2 Editar el `.js` de evento directamente (evento ya existente, no requiere
  `crear_evento_formulario`).

## 3. Compilación y verificación

- [x] 3.1 Correr `compilar_y_previsualizar` sobre `abm/llamada_dat_per` tras aplicar los cambios
  de las secciones 1 y 2.
- [x] 3.2 Esperar `exitoso: true` y releer en frío (`Read`/búsqueda puntual del `ID`, no
  `obtener_estado_formulario` completo) `eventos/100384994-FORM_ONLOAD.js` y
  `eventos/100384994-FORM_SCRIPTS.js` para confirmar que el contenido servido coincide con lo
  editado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/llamada_dat_per.spec.js` (crear si no existe), agregar un caso que,
  con `PRJ_HONDURAS` activo, abra `abm/llamada_dat_per` y verifique que `#lblRucCli` y
  `#lblRucSol` muestran "RTN" (con y sin el sufijo `" *"` según `lblReqDoc`).
- [x] 4.2 Agregar un caso que seleccione un cliente en la solapa "Datos del Difunto" (por
  documento y por nombre/apellido) y verifique que `#txtDomRetFin` queda habilitado/editable
  antes y después de la selección.
- [x] 4.3 Agregar un caso de regresión que confirme que el resto de los campos que
  `bloquearCamposExtinto()` deshabilita siguen bloqueándose igual que antes.

## 5. Verificación manual

- [x] 5.1 Con el desarrollador: confirmar visualmente (captura) el label "RTN" en
  `abm/llamada_dat_per` con `PRJ_HONDURAS` activo y la edición del campo Domicilio Retiro tras
  seleccionar un cliente, ya que ambos dependen de la configuración de precompilador de una
  instalación de cliente puntual que puede no estar disponible en el entorno automatizado.
