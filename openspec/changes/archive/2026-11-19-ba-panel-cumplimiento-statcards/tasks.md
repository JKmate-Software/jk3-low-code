## 1. Relevamiento previo

- [x] 1.1 Confirmar en el estado actual del formulario `abm/dashboardDetallexDesarrollador`
  (`PANEL_CUMPLIMIENTO`, `COD_PROCESO_SISTEMA_CONTROL` 170772706) que no existe ningún control
  `SELECT` de rango dentro del panel (verificado contra `form.json`/`form.html` al momento de
  escribir este change: el panel solo contiene `HTMLBOX_CUMPLIMIENTO`, sin selector) — si al
  implementar aparece un `SELECT` que no estaba contemplado, tratarlo como tarea 2.1 adicional en
  vez de asumir que ya no existe.
- [x] 1.2 Releer el contenido actual (`TEXTO`) de `HTMLBOX_CUMPLIMIENTO`
  (`COD_PROCESO_SISTEMA_CONTROL` 170772708) con `obtener_estado_formulario` o una lectura fresca de
  `form.json`/`form.html`, para partir del markup real y no de una copia desactualizada.

- [x] 1.3 (Hallazgo durante la implementación, no contemplado en 1.1) El selector de rango no es un
  control `SELECT` de formulario: se inyecta vía JS en `eventos/170771187-FORM_onLoad.js`
  (`$("#PANEL_CUMPLIMIENTO .ms-auto.pe-2").html(...)`, con `id="selector-periodo-cumplimiento"`,
  más la función `posicionarIndicadorSelectorMostrar()` y el bloque de estilos
  `estilo-selector-mostrar-dashdetdes`, ambos exclusivos de este selector). Se eliminó todo ese
  bloque (confirmado que ninguna otra parte del formulario usa esos nombres) y se recompiló.

## 2. Colores centralizados en la plantilla

- [x] 2.1 Agregar a la constante `COLORES_METRICA_STATCARD` en
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` dos claves nuevas, agrupadas con un
  comentario que identifique el formulario/panel de origen (mismo criterio que las claves
  existentes de `esperan-respuesta`/`con-tarea-en-curso`/`esperan-cliente`):
  - `cumplimiento-tareas-vencidas`: `#D97706` (mismo tono que usa hoy la barra de progreso de
    "tareas vencidas hoy")
  - `cumplimiento-tickets-sin-respuesta`: `#E74C3C` (tono de alerta, consistente con
    `esperan-respuesta` del panel "Tickets donde es responsable")
  - Verificar editando el archivo y revisando que `colorStatCardMetrica()` siga resolviendo ambas
    claves nuevas sin pasar por `_default`.

## 3. Rediseño del panel "Cumplimiento"

- [x] 3.1 Con `modificar_control` sobre `HTMLBOX_CUMPLIMIENTO`, envolver el contenido del panel en
  un contenedor con padding horizontal (ej. clase Bootstrap `px-3` o equivalente vía `RESPONSIVE`/
  clase, nunca un ancho fijo) para que el contenido no quede pegado a los bordes — hoy el
  `card-body` del panel solo tiene padding vertical (`padding:15px 0`), sin padding horizontal.
  Verificar con una revisión visual (ver tarea 5) que el contenido quedó separado de los bordes
  laterales del panel.
- [x] 3.2 En el mismo `TEXTO` de `HTMLBOX_CUMPLIMIENTO`, reemplazar el bloque de "tareas vencidas
  hoy" (hoy una barra `.progress`/`.progress-bar`) por una stat-card con el mismo markup que las de
  `PANEL_TICKETS_RESPONSABLE` (`<div class="card stat-card shadow-sm rounded-3 h-100"
  data-stat-metrica="cumplimiento-tareas-vencidas">...<p class="fw-bold fs-4 text-dark mb-0"
  id="cumplimiento-tareas-vencidas">1</p></div>`), conservando el `id="cumplimiento-tareas-vencidas"`
  para no romper si en el futuro se conecta a datos reales. Verificar que no quede ningún
  `style="color:...` ni `.progress`/`.progress-bar` inline asociado a esta métrica.
- [x] 3.3 Reemplazar de la misma forma el bloque de "tickets sin respuesta hace +2 días" por una
  stat-card con `data-stat-metrica="cumplimiento-tickets-sin-respuesta"` e
  `id="cumplimiento-tickets-sin-responder"` (mismo id ya existente), sin `.progress`/`.progress-bar`
  ni color inline.
- [x] 3.4 Confirmar que el bloque de "% de tareas cumplidas a tiempo" (`id="cumplimiento-pct"` /
  `cumplimiento-pct-detalle`) queda sin cambios de presentación (sigue sin ser stat-card ni perder
  su barra de progreso, que no está en alcance de este change).
- [x] 3.5 Verificar que el JS de la plantilla que invoca `aplicarColoresStatCardsDesdeDataAttrs()`
  se ejecuta también sobre las stat-cards nuevas de este panel (mismo mecanismo ya usado por
  `PANEL_TICKETS_RESPONSABLE` en el mismo formulario) — si el helper se llama sobre todo el
  documento o sobre un selector que ya incluye `PANEL_CUMPLIMIENTO`, no se requiere tocar el JS de
  eventos del formulario; si no, agregar la llamada correspondiente en el evento de carga existente.

## 4. Compilación y verificación en frío

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDetallexDesarrollador` y esperar
  `exitoso: true`.
- [x] 4.2 Releer en frío `form.html` (buscar puntualmente `PANEL_CUMPLIMIENTO` y
  `HTMLBOX_CUMPLIMIENTO`, no listar el árbol completo) y confirmar que el HTML generado refleja los
  cambios de las tareas 3.1-3.3: sin `SELECT`, con padding horizontal visible, y dos stat-cards con
  `data-stat-metrica` en vez de barras de progreso.

## 5. Testing

- [x] 5.1 Verificación manual: abrir `abm/dashboardDetallexDesarrollador` en la instancia local y
  confirmar visualmente (captura, o descripción explícita si no es posible) que el panel
  "Cumplimiento" no tiene selector de periodo, tiene padding interno visible, y muestra "tareas
  vencidas hoy" y "tickets sin respuesta hace +2 días" como stat-card con el color esperado
  (ámbar y rojo de alerta respectivamente) — confirmar con el desarrollador antes de dar la tarea
  por completa. Confirmado por el desarrollador con captura (2026-11-19); sobre esa captura se
  ajustó además: padding `p-3` agregado a las 3 columnas (antes solo `px-3` a nivel del HTMLBOX
  completo, quedaba apretado) y texto resumido de la primera columna (92%) a "cumplidas a tiempo" /
  "11 de 12 tareas" para que no quedara apretado.
- [x] 5.2 Testing automatizado (Playwright): si existe `playwright/specs/dashboarddetallexdesarrollador.spec.js`
  (o el nombre equivalente del formulario), actualizarlo para cubrir: ausencia de `SELECT` de rango
  en el panel "Cumplimiento", presencia de las stat-cards nuevas (`data-stat-metrica`) y ausencia de
  `.progress-bar` dentro del panel. Si el spec no existe todavía, crearlo con estos casos. Ya
  existía (`dashboardDetallexDesarrollador.spec.js`); se actualizó el test de "Cumplimiento" (quita
  las aserciones del selector eliminado, ajusta el texto resumido de la primera columna) y se
  agregó uno nuevo para las 2 stat-cards + padding. Corridos filtrados con
  `npm test -- specs/dashboardDetallexDesarrollador.spec.js -g Cumplimiento`: 2/2 passed.
