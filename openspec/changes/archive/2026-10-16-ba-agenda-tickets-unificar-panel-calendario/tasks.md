## 1. Unificación visual del panel (header + calendario + footer)

- [x] 1.1 Inspeccionar `form.html` de `abm/agendaEventoTickets` (buscar `#contenedorCalendarioTickets`,
  `ul.nav`, `#calendar`) con `obtener_estado_formulario` o lectura directa del archivo, para confirmar
  la jerarquía actual de controles y decidir si alcanza con CSS/clases sobre los existentes o si hace
  falta un contenedor nuevo. Verificar: se identifica con precisión el `ID` real de cada control
  involucrado.
- [x] 1.2 Decisión tomada junto al desarrollador: hizo falta un contenedor nuevo -- se creó el control
  `PANEL` del sistema `panelCalendarioAgenda` (título "Calendario") con `crear_control`, y se movió el
  HTMLBOX `CONTROL_CALENDARIO_MODAL` a su `card-body` con `mover_control` (en vez de solo ajustar
  clases sobre lo existente, para reusar el estilo de panel ya estandarizado en el resto del portal,
  ej. `panelAgendas`). El `ul.nav` original y el footer nativo de FullCalendar se reemplazaron por
  navegación de fecha (`#navFechaCalendario`) y los 3 botones de vista, inyectados por JS en el
  `card-header` del panel (centrados y a la derecha respectivamente).
- [x] 1.3 Ejecutado `compilar_y_previsualizar` en cada tanda de cambios y confirmado en `form.html`
  (lectura fresca) que `panelCalendarioAgenda`, su `card-header`/`card-body` y el HTMLBOX anidado
  aparecen con la estructura y propiedades esperadas.

## 2. Alto del calendario y botones del footer

- [x] 2.1 En `eventos/170421186-FORM_SCRIPTS.js`, `iniciarAgendaEventoTickets()`: el alto fijo
  `$(window).height() * 0.73` se reemplazó por `contentHeight: 'auto'` en la config de
  `FullCalendar.Calendar` más `calcularAltoMaximoDisponible()`/`aplicarAlturasDisponibles()` (jQuery),
  que miden el alto natural del contenido (`.fc-head`/`.fc-body`) y solo fuerzan `contentHeight` a un
  valor fijo (con scroll interno acotado a la grilla horaria) cuando ese contenido excede el espacio
  disponible -- nunca se estira de más. Se recalcula en `datesRender` (cambio de vista) y en el
  `resize` de la ventana.
- [x] 2.2 Los 3 botones de vista (`#btnVistaMensual`/`#btnVistaSemanal`/`#btnVistaDiaria`) ya no son
  el footer nativo de FullCalendar -- se renderizan como `btn-group` en el slot derecho del
  `card-header` del panel, con CSS propio del HTMLBOX, sin anchos fijos en línea; se ven completos
  (texto y bordes) en vista de escritorio estándar.
- [x] 2.3 Editado directamente `170421186-FORM_SCRIPTS.js` (evento ya existente) en cada tanda, con
  `compilar_y_previsualizar` al final de cada una antes de dar los cambios por confirmados.

## 3. Verificación de no regresión

- [x] 3.1 Confirmado (código + test de Playwright "seleccionar un rango...") que la selección de rango
  sigue abriendo `#modalNuevoEvento` sin cambios de comportamiento.
- [x] 3.2 Confirmado (código + test de Playwright "click en un evento existente...") que el click en un
  evento existente sigue abriendo `#modalNuevoEvento` en modo edición.
- [x] 3.3 Confirmado (código + test de Playwright "los 3 botones de vista cambian...") que
  `#btnVistaMensual`/`#btnVistaSemanal`/`#btnVistaDiaria` siguen cambiando de vista correctamente,
  manteniendo el panel unificado y el alto ajustado en las tres vistas.

## 4. Testing

### Verificación manual
- [x] 4.1 El desarrollador revisó visualmente cada iteración del layout (panel unificado, header con
  título/navegación/botones, bordes, fondos de la fila "Todo el día") directamente en el diseñador y
  confirmó explícitamente cada ajuste a lo largo de la implementación (layout/visual, no cubierto por
  Playwright).
- [x] 4.2 El desarrollador confirmó explícitamente que el calendario ocupa el alto máximo disponible
  sin estirarse de más cuando el contenido entra completo, y que el scroll interno (acotado a la
  grilla horaria, sin tapar el header de días ni "Todo el día") aparece solo cuando hace falta.

### Testing automatizado (Playwright)
- [x] 4.3 Agregado `test.describe('panel unificado del calendario (header, botones de vista y
  no-regresión)')` en `playwright/specs/agendaEventoTickets.spec.js`: el header agrupa título +
  navegación + los 3 botones, los 3 botones cambian de vista correctamente, y el click en un evento
  existente sigue abriendo el modal en modo edición (además de la cobertura ya existente de selección
  de rango). Las 11 pruebas del spec (10 aplicables + 1 skip por fecha) pasan.
