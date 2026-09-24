## 1. Helpers en FORM_SCRIPTS

- [x] 1.1 Agregar en `eventos/100841368-FORM_SCRIPTS.js` (edición directa del evento existente) las
  funciones `obtenerCantidadContratos()`, `bloquearBoton(id)` y `liberarBoton(id)` según design.md
  (decisión 1); verificar releyendo el archivo que quedan declaradas con `let` internas, jQuery y
  `BSAlert` (sin `alert`)

## 2. Agregar producto (BTN_ASIGNAR)

- [x] 2.1 Editar `eventos/100841368-100846016-BTN_ASIGNAR_CLICK.js`: al inicio llamar
  `obtenerCantidadContratos()` y cortar si devuelve `null`; enviar ese entero en
  `CANTIDAD_CONTRATOS`; verificar que ya no se lee `$("#CANTIDAD_CONTRATOS").val()` crudo en el evento
- [x] 2.2 En el mismo evento, `bloquearBoton("BTN_ASIGNAR")` antes de invocar
  `PROC_INS_CONTRATOS_ARTICULOS_IV` y `liberarBoton("BTN_ASIGNAR")` al final de la cadena (éxito de
  `PROC_GET_TOTALES_IV`), en la rama `MENSAJE_ERROR` y en cada callback de error (reemplazando
  `alert` por `BSAlert`); verificar recorriendo el código que no queda ninguna rama sin liberar

## 3. Agregar artículo (ARTICULOS_ADICIONALES)

- [x] 3.1 Editar `eventos/100841368-100846030-ARTICULOS_ADICIONALES_CLICK.js`: antes de
  `BrowsersJKMT.Iniciar`, validar `obtenerCantidadContratos()`, que `LISTA_PRECIOS_ADICIONAL` tenga
  valor y que `GRILLA_DESCUENTOS_2` tenga filas, con `BSAlert` específico por caso; declarar
  `cod_contrato` con `let` (hoy es implícita); verificar leyendo el archivo
- [x] 3.2 En el callback de selección del browser, `bloquearBoton("ARTICULOS_ADICIONALES")` antes de
  `PROC_INS_ARTICULOS_ADICIONAL_IV` y liberar al final de la cadena, en `MENSAJE_ERROR` y en cada
  callback de error; enviar `CANTIDAD` como entero; verificar que cerrar el browser sin elegir no
  deja el botón deshabilitado

## 3b. Medio de cobro obligatorio (BTN_GUARDAR_CONTRATO_VAL)

- [x] 3b.1 Editar `eventos/100841368-100845962-BTN_GUARDAR_CONTRATO_VAL_CLICK.js`: al inicio, si
  `$("#COD_MEDIO_COBRO").val()` y `$("#FRAME_MODCOBRO_MODALIDAD").val()` están vacíos →
  `BSAlert("Debe registrar el medio de cobro antes de guardar el contrato validado")` y `return`, sin
  llamar a `guardarContrato()` ni limpiar/recargar; no tocar `BTN_GUARDAR_CONTRATO_PRE_CLICK` ni
  `guardarContrato()`. Verificar releyendo el archivo y con chequeo de sintaxis (node)
- [x] 3b.2 Llamar `compilar_y_previsualizar` (formulario 100841368), esperar `exitoso: true` y releer en
  fresco el `.js` de `BTN_GUARDAR_CONTRATO_VAL_CLICK` desde `eventos/` para confirmar que quedó persistido

## 4. Compilación

- [x] 4.1 Llamar `compilar_y_previsualizar` para el formulario 100841368, esperar `exitoso: true` y
  releer en fresco `form.html` buscando `BTN_ASIGNAR` y `ARTICULOS_ADICIONALES` para confirmar que el
  JS nuevo (`obtenerCantidadContratos`, `bloquearBoton`) está incluido
  _(Nota: `form.html` no embebe el JS de eventos —ni el previo—; se verificó releyendo en fresco los
  `.js` de `eventos/` proyectados desde BD tras compilar + chequeo de sintaxis con node)_

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/ingreso_contratos.spec.js` con casos: cantidad vacía / `abc` / `0`
  en `BTN_ASIGNAR` muestran BSAlert y no llaman a `PROC_INS_CONTRATOS_ARTICULOS_IV`; doble click
  rápido en `BTN_ASIGNAR` con datos válidos genera una sola fila nueva en `GRILLA_DESCUENTOS_2`;
  `ARTICULOS_ADICIONALES` sin lista de precios muestra BSAlert. Verificar que el spec corre verde
  contra la instancia DESARROLLO (sin `npm install` dentro de `playwright/`)

- [x] 5.2 Ampliar `playwright/specs/ingreso_contratos.spec.js` (mockeando `PROC_GUARDAR_CONTRATO_IV`
  vía `page.route`, sin grabar en BD) con: guardar validado sin `COD_MEDIO_COBRO` ni modalidad → BSAlert,
  0 llamadas a `PROC_GUARDAR_CONTRATO_IV`, sin recarga y con `COD_CONTRATO`/`OBSERVACIONES` intactos;
  guardar validado con `COD_MEDIO_COBRO` cargado → 1 llamada con `GUARDAR_CONTRATO_VALIDADO=1`;
  guardar pre ingresado sin medio de cobro → 1 llamada con `GUARDAR_CONTRATO_VALIDADO=0`. Correr solo
  este spec y verificar que pasa en verde

## 6. Verificación manual

- [x] 6.1 Con un pre-contrato real, reproducir el reclamo original (varios clicks en "Agregar
  producto" y cantidad vacía) y confirmar con captura que no hay duplicados ni error "Input string"
  _(Confirmado por el desarrollador 2026-09-24: varios clicks cargan un solo producto; sin cantidad
  muestra el mensaje de validación.)_
- [x] 6.2 Con un pre-contrato real sin medio de cobro, presionar "Guardar contrato validado" y confirmar
  con captura que aparece el mensaje, el contrato no se guarda y los datos cargados siguen en pantalla
  _(Confirmado por el desarrollador 2026-09-24: aparece el mensaje de validación de medio de cobro,
  el contrato no se guarda y los datos se mantienen en pantalla.)_
