## 1. Ajuste del evento CUIT_CLICKBUSCAR (búsqueda manual por lupa)

- [x] 1.1 Leer en frío el contenido actual de
  `eventos/1002011707-1117412207-CUIT_CLICKBUSCAR.js` (confirmar el nombre exacto de archivo contra
  `obtener_estado_formulario`/VFS si difiere) y localizar el callback que recibe la fila elegida de
  `BrowsersJKMT.Iniciar('getProveedoresXCuit', ...)` — hoy hace `$("#PROVEEDOR").val(RAZON_SOCIAL)`
  y asigna `COD_PROVEEDOR`.
- [x] 1.2 Editar directamente ese `.js` (excepción prevista para eventos ya existentes) agregando
  `$("#CUIT").val(<CUIT de la fila elegida>)` junto a las dos líneas existentes, usando el mismo
  nombre de parámetro con el que el callback ya referencia `RAZON_SOCIAL`/`COD_PROVEEDOR` (columna
  `CUIT`, confirmada en `consultar_webservice_por_nombre` sobre `PROC_GET_PROVEEDORES_X_CUIT`). No
  tocar ninguna otra línea del archivo.
- [x] 1.3 Verificar que el archivo quedó bien formado (sin romper la sintaxis del callback) con una
  relectura del `.js` tras la edición.

## 2. Ajuste del evento CUIT_BLUR (resolución automática, caso "más de un resultado")

- [x] 2.1 Leer en frío el contenido actual de `eventos/1002011707-1117412207-CUIT_BLUR.js` y
  localizar, dentro de la rama de "más de un resultado", el callback pasado a
  `BrowsersJKMT.Iniciar('getProveedoresXCuit', ...)` (mismo patrón que el de `CUIT_CLICKBUSCAR`).
  No tocar la rama de "1 resultado" (el campo `CUIT` ya tiene el valor tipeado por el usuario, sigue
  igual) ni la rama de "0 resultados" (`BSAlert`).
- [x] 2.2 Editar directamente ese `.js` agregando en ese callback la misma línea
  `$("#CUIT").val(<CUIT de la fila elegida>)` agregada en la tarea 1.2, manteniendo el resto de la
  rama sin cambios.
- [x] 2.3 Verificar que el archivo quedó bien formado con una relectura del `.js` tras la edición.

## 3. Ajuste del evento PROVEEDOR_CLICKBUSCAR (búsqueda por razón social)

- [x] 3.1 Leer en frío el contenido actual de
  `eventos/1002011707-100203771-PROVEEDOR_CLICKBUSCAR.js` (confirmar el nombre exacto de archivo
  contra `obtener_estado_formulario`/VFS si difiere) y localizar el callback que recibe la fila
  elegida de `BrowsersJKMT.Iniciar('BrowserProveedores', ...)` — hoy hace
  `$("#PROVEEDOR").val(RAZON_SOCIAL)` y asigna `COD_PROVEEDOR`.
- [x] 3.2 Confirmado que `BrowserProveedores` ya expone `CUIT` como columna de salida (consultado en
  `FORMULARIOS_BROWSERS_SALIDAS`, título "Clave Fiscal", `ORDEN` 4) — no hace falta
  `agregar_columna_salida_browser`. Editar directamente el `.js` de la tarea 3.1 agregando
  `$("#CUIT").val(<CUIT de la fila elegida>)` junto a las líneas existentes, con el mismo patrón
  usado en las tareas 1.2/2.2. No tocar ninguna otra línea del archivo.
- [x] 3.3 Verificar que el archivo quedó bien formado con una relectura del `.js` tras la edición.

## 4. Verificación estructural

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre el formulario
  `1002011707-ver_comprobantes_proveedores` y confirmar `exitoso: true` (no se esperan cambios de
  estructura, solo confirmar que la edición de JS no rompió la compilación).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/ver_comprobantes_proveedores.spec.js` (ya existe, creado en
  el change archivado del ticket #74219) agregando: tras buscar por un CUIT con múltiples
  coincidencias y elegir una fila del browser `getProveedoresXCuit`, el control `CUIT` queda
  completado con el CUIT de la fila elegida (no solo `PROVEEDOR`); el mismo caso disparado desde el
  botón de lupa (`CUIT_CLICKBUSCAR`) sin haber tipeado un CUIT previo; y, simétricamente, tras
  buscar por razón social con `PROVEEDOR_CLICKBUSCAR` y elegir una fila del browser
  `BrowserProveedores`, el control `CUIT` queda completado con el CUIT del proveedor elegido.
  Verificar que la spec corre en verde contra la instancia local.

## 6. Verificación manual

- [x] 6.1 Verificación manual (con captura o descripción explícita del desarrollador) reproduciendo
  el caso de la captura original del cliente: buscar por CUIT con múltiples proveedores, elegir uno
  del browser, y confirmar que "Buscar por identificación" queda con el CUIT del proveedor elegido
  (no vacío) junto con "Buscar Proveedor" mostrando su razón social.
- [x] 6.2 Verificación manual del caso simétrico: buscar un proveedor por razón social (lupa de
  `PROVEEDOR`) y confirmar que, al elegir una fila, "Buscar por identificación" queda completado con
  el CUIT de ese proveedor.
