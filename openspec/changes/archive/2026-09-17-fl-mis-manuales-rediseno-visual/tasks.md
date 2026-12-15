## 1. View model de progreso

- [x] 1.1 En `eventos/1125813953-FORM_SCRIPTS.js`, agregar `armarViewModelManuales(manuales)`
      que reciba la salida de `agruparManualesConModulosYAyudas(filas)` (sin modificar esa
      función) y calcule: `overallPct` (promedio de `porcentaje` de manual), `tally`
      (`completados`/`pendientes`/`modulos`), `continueTarget` (primer manual con
      `porcentaje < 100`, con su primer módulo y cantidad de ayudas, o `null`) y los conteos
      para los filtros.
- [x] 1.2 Agregar helper de iniciales de avatar (`obtenerInicialesManual(nombre)`) según la
      regla del design.md (2+ palabras → primera letra de las dos primeras; 1 palabra →
      primeras dos letras), reutilizando `escaparHtml` para el nombre completo mostrado.

## 2. Tarjetas superiores (progreso general + "Seguí por acá")

- [x] 2.1 Reemplazar el inicio de `armarHtmlManuales` para renderizar la tarjeta de progreso
      general: anillo `conic-gradient` con `overallPct` en el centro y los 3 contadores de
      `tally`, con los colores del mockup (azul `#2563eb`, verde `#16a34a`/`#15803d`, gris
      `#94a3b8`).
- [x] 2.2 Renderizar la tarjeta "Seguí por acá" solo cuando `continueTarget !== null` (nombre
      del manual, módulo y cantidad de ayudas), con los textos "Abrir manual" y "Marcar como
      leído" **sin `cursor: pointer` ni handler de click** (decisión de diseño: sin
      interactividad real).
- [x] 2.3 Cuando `continueTarget === null` (todos los manuales completos), no renderizar la
      tarjeta "Seguí por acá".

## 3. Filtros visuales

- [x] 3.1 Renderizar la fila de filtros ("Todos" / "Pendientes (n)" / "Completados (n)") usando
      los conteos de `tally`, sin `cursor: pointer` ni lógica de filtrado — clickear cualquiera
      no oculta ni reordena manuales.

## 4. Listado agrupado (manual → módulo → ayuda)

- [x] 4.1 Reescribir `armarHtmlManual(manual)` para la nueva card de manual: avatar de
      iniciales, nombre, meta (cantidad de módulos/ayudas) y barra de progreso con `PORC_MANUAL`
      a la derecha. Agregar atributo `data-manual="<NOMBRE_MANUAL escapado>"` en la card y
      `data-barra-progreso-manual` en su barra de progreso (ver design.md, Decisión 6).
- [x] 4.2 Reescribir `armarHtmlModulo(modulo)` para mostrar nombre + label de progreso ("X de
      Y") y separador, agregando `data-barra-progreso-modulo` si se muestra barra a nivel
      módulo.
- [x] 4.3 Reescribir `armarHtmlAyuda(ayuda)` para la fila con círculo (número u check),
      título, badge de estado (Pendiente/Completada, colores distintos) y texto de acción
      ("Abrir"/"Repasar") **sin `cursor: pointer` ni handler de click**. Agregar
      `data-ayuda="<NOMBRE_AYUDA escapado>"` en la fila y `data-estado-badge` en el badge.
- [x] 4.4 Confirmar que `escaparHtml`/`formatearPorcentaje` se siguen usando para todo texto y
      porcentaje interpolado (nombres de manual/módulo/ayuda, iniciales).

## 5. Verificación de compilación

- [x] 5.1 Correr `compilar_y_previsualizar` sobre `1125813953-misManuales` y esperar
      `exitoso: true` antes de dar el cambio por terminado (edición de evento ya existente, no
      hay cambios de estructura previstos, pero igual hace falta para que `form.html` sirva el
      JS actualizado).
- [x] 5.2 Releer `form.html`/`form.json` en frío (no reusar copias previas) para confirmar que
      el control `htmlMisManuales` sigue existiendo igual (`COD_TIPO_CONTROL 29`,
      `RESPONSIVE: col-md-12`) — no se esperan cambios ahí.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/mis_manuales.spec.js`: reemplazar los selectores atados
      a clases visuales viejas (`#htmlMisManuales .card`, `li.list-group-item`, `.badge`,
      `.progress-bar.bg-success`) por los atributos `data-*` nuevos (`data-manual`,
      `data-ayuda`, `data-estado-badge`, `data-barra-progreso-manual`/
      `data-barra-progreso-modulo`) definidos en la Tarea 4, manteniendo la misma intención de
      cada test:
      - "ve el manual Funeraria con su módulo y ayudas listadas" → usar `[data-manual="Funeraria"]`
        y `[data-ayuda="CB Sucursal"]`.
      - "marcar una ayuda como completada actualiza el badge y la barra de progreso del módulo"
        → verificar `[data-estado-badge]` con texto "Completada" y que
        `[data-barra-progreso-modulo]` tenga un ancho > 0.
      - El test de `ALCANCE='E'` no toca el DOM (usa `WebserviceJKMT.Ejecutar` directo), no
        requiere cambios.
- [x] 6.2 Agregar un caso nuevo que cubra la tarjeta de progreso general y "Seguí por acá":
      con el usuario piloto (que tiene manuales pendientes), verificar que la tarjeta "Seguí
      por acá" es visible y muestra el nombre del primer manual pendiente; y que los filtros
      muestran los conteos correctos de pendientes/completados.

## 7bis. Cards de manual colapsables (agregado tras revisión visual del desarrollador)

- [x] 7bis.1 En `armarHtmlManual`, agregar clase `mm-manual-card` a la card y `mm-manual-header`
      al header; agregar la clase `mm-colapsado` de entrada cuando `manual.porcentaje === 100`
      (colapsado por defecto), junto con un chevron (`.mm-manual-chevron`) que rote vía CSS
      según esa clase.
- [x] 7bis.2 Registrar en `cargarMisManuales` (tras el `.html()`) un handler delegado sobre
      `#htmlMisManuales` para `.mm-manual-header` que alterne `mm-colapsado` en el
      `.mm-manual-card` más cercano — delegado sobre el contenedor para sobrevivir a
      re-renders futuros del `.html()`.
- [x] 7bis.3 Verificar en el navegador: un manual completo (100%) arranca colapsado, uno
      pendiente arranca expandido, y el click en el header de cualquiera alterna su propio
      colapso sin afectar a los demás.

## 7. Verificación manual

- [x] 7.1 Con `capturar_vista_previa_formulario`, confirmar visualmente contra el mockup
      (`JKmate Manuales.dc.html`): anillo de progreso, tarjeta "Seguí por acá", filtros y
      listado agrupado con colores/badges — pedir confirmación del desarrollador (captura o
      descripción explícita de lo visto), ya que el layout/paleta no se puede validar 100% por
      Playwright.
- [x] 7.2 Confirmar con el desarrollador que ningún botón/filtro visual dispara una acción real
      (click en "Abrir", "Repasar", "Abrir manual", "Marcar como leído" o cualquier filtro no
      debe producir ningún efecto observable), coherente con el alcance visual-only acordado.
