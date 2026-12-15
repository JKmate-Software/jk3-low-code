## 1. Verificación previa

- [x] 1.1 Verificar con `search_objects`/grep sobre el VFS que la clase `grilla-paginado-integrado`
  no existe ya en ningún `form.json` o `plantilla.css` del sistema, para descartar colisión de
  nombre (ver design.md -- Risks).

## 2. CSS de la plantilla "Portal de Tickets"

- [x] 2.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, agregar la clase
  `.grilla-paginado-integrado .dataTables_wrapper.dt-bootstrap4 > .row:nth-child(3)` con
  `border: 1px solid #ddd`, `border-top: none !important` y `border-radius: 0 0 0.5rem 0.5rem`, y
  verificar que el archivo guarda sin errores de sintaxis CSS.
- [x] 2.2 En el mismo bloque, estilar los dos divs hijos de ese row: primer div con
  `background: #fff` y `border-radius: 0 0 0 0.5rem`, segundo div con `background: #fff` y
  `border-radius: 0 0 0.5rem 0`, y verificar visualmente (ver sección 4) que cada esquina queda del
  lado correcto.
- [x] 2.3 Agregar la regla aditiva `.tabla-sin-bordes.grilla-paginado-integrado
  .dataTables_scrollBody { border-radius: 0 !important; }` inmediatamente después del bloque
  existente de `.tabla-sin-bordes .dataTables_scrollBody` (~línea 2590), sin modificar esa regla
  original, y verificar que las demás grillas con solo `tabla-sin-bordes` no cambian su estilo (ver
  sección 4).

## 3. Aplicación en el formulario abm/dashboardDocumentacionProcesos

- [x] 3.1 Usar `modificar_control` para agregar la clase `grilla-paginado-integrado` al campo
  `CLASE` de `GRID_PRIORIDAD_DOC_PROC` (hoy `tabla-sin-bordes`), dejando ambas clases juntas.
- [x] 3.2 Usar `modificar_control` para agregar la clase `grilla-paginado-integrado` al campo
  `CLASE` de `GRID_CONSULTAR_DOC_PROC` (hoy `tabla-sin-bordes`), dejando ambas clases juntas.
- [x] 3.3 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDocumentacionProcesos`, esperar
  `exitoso: true`, y releer en frío (buscando los IDs `GRID_PRIORIDAD_DOC_PROC` y
  `GRID_CONSULTAR_DOC_PROC`) el `form.json` resultante para confirmar que el campo `CLASE` de ambos
  controles contiene las dos clases.

## 4. Testing automatizado (Playwright) y verificación manual

- [x] 4.1 Verificación manual: abrir `abm/dashboardDocumentacionProcesos` en la instancia local y
  confirmar visualmente, con captura, que en ambas grillas (`GRID_PRIORIDAD_DOC_PROC` y
  `GRID_CONSULTAR_DOC_PROC`) el paginado queda integrado al contenedor (borde + esquinas inferiores
  redondeadas), que los dos divs internos del paginado tienen fondo blanco con la esquina
  correspondiente redondeada, y que la última fila de datos ya no muestra esquina redondeada propia
  -- requiere confirmación explícita del desarrollador (captura o descripción de lo visto).
  Confirmado por el desarrollador.
- [x] 4.2 Verificación manual: abrir alguna otra grilla existente que use únicamente
  `tabla-sin-bordes` (sin la clase nueva) y confirmar, con captura, que su estilo no cambió respecto
  del comportamiento actual -- requiere confirmación explícita del desarrollador.
  Confirmado por el desarrollador.
