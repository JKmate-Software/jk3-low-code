## 1. Reposicionamiento del panel como flotante anclado a la derecha

- [x] 1.1 En `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` (o el
  bloque `SCRIPT` equivalente del formulario), agregar las funciones camelCase
  `abrirFiltrosPopoverMisTicketsInterno()`, `cerrarFiltrosPopoverMisTicketsInterno()` y
  `toggleFiltrosPopoverMisTicketsInterno()`, replicando el mecanismo de
  `abrirFiltrosPopover`/`cerrarFiltrosPopover`/`toggleFiltrosPopover` de
  `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` (líneas ~1823-1851), pero
  anclando al borde derecho de `#BTN_FILTROS` en vez de al izquierdo (ver `design.md` - Decisión 2:
  `rightBoton = anchoDisponible - (botonFiltros.position().left + botonFiltros.outerWidth())`,
  `{ right: Math.max(0, rightBoton), left: 'auto' }`). Verificar leyendo el archivo tras guardarlo
  y confirmando que las tres funciones están declaradas sin errores de sintaxis (sin caracteres
  fuera de ASCII/tildes problemáticas, jQuery únicamente).
- [x] 1.2 Editar `eventos/170421179-17042358-CONTROL_FORM_17042358_CLICK.js` (evento existente de
  `BTN_FILTROS`) reemplazando `$('#CONTROL_FORM_17042357').collapse('toggle');` por una llamada a
  `toggleFiltrosPopoverMisTicketsInterno();`. Verificar releyendo el archivo `.js` tras guardar.
- [x] 1.3 Agregar (o reusar) una clase CSS dedicada (ej. `.filtros-popover`) que fije `position:
  absolute`, `z-index` y ancho fijo (350-450px) para el panel `#CONTROL_FORM_17042357`, aplicada
  vía la propiedad de clases del control (nunca `style=` inline — ver `design.md` - Decisión 6).
  Si el formulario no tiene ya una hoja de estilos propia para esto, agregar la clase donde
  `misTareas` la haya definido como referencia (mismo patrón, ancho compartido). Verificar que la
  clase quede declarada y aplicada al control.

## 2. Mover BTN_LIMPIAR dentro del panel

- [x] 2.1 Usar la tool MCP `mover_control` para reubicar `BTN_LIMPIAR` como hijo del `PANEL
  COLLAPSE` (`#CONTROL_FORM_17042357`), agrupado junto al resto de los controles de filtro. No usar
  `crear_control` — el control ya existe. Verificar con `obtener_estado_formulario` (buscando el ID
  puntual de `BTN_LIMPIAR`) que su control padre ahora es el panel de filtros.
- [x] 2.2 Revisar la propiedad `RESPONSIVE` de `BTN_LIMPIAR` tras el movimiento y ajustarla si hace
  falta para que se vea agrupado correctamente junto a los demás filtros dentro del panel (ver
  `design.md` - Riesgo de layout). Usar `modificar_control` si requiere cambios.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` tras las tandas de cambios estructurales de las
  secciones 1 y 2, esperando `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` del formulario (buscando los IDs puntuales de
  `#CONTROL_FORM_17042357`, `BTN_FILTROS` y `BTN_LIMPIAR`) para confirmar que la estructura y las
  clases CSS quedaron aplicadas como se espera.

## 4. Testing

- [x] 4.1 Testing con Claude in Chrome: abrir `misTicketsInterno` contra una instancia real, hacer
  click en `BTN_FILTROS` y confirmar visualmente que el panel se abre flotante (no empuja el
  listado), anclado al borde derecho del botón, con `BTN_LIMPIAR` visible dentro del panel junto a
  los demás filtros. Repetir con click-afuera para confirmar el cierre, y click repetido en
  `BTN_FILTROS` para confirmar el toggle.
- [x] 4.2 Verificación manual: probar el mismo flujo en una resolución angosta (mobile/tablet,
  redimensionando la ventana o con el emulador de dispositivo del navegador) y confirmar que el
  panel permanece completamente visible dentro del viewport, anclado a la derecha, sin desplazar el
  listado. Requiere confirmación del desarrollador (captura o descripción explícita de lo visto).
- [x] 4.3 Testing automatizado (Playwright): agregar o actualizar
  `playwright/specs/misTicketsInterno.spec.js` con un caso que abra el panel de filtros, verifique
  que el listado no se desplaza (posición estable de un elemento de referencia del listado antes/
  después de abrir el panel) y que `BTN_LIMPIAR` es visible dentro del contenedor del panel.
