## Context

`abm/dashboardDetallexDesarrollador` (`JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/`) es
hoy un shell vacío (sin controles ni eventos) ya montado en esta instancia de desarrollo. Ver
`proposal.md` - Why para la motivación. El formulario hermano `abm/dashboardDesarrollo`
(`JK3-ADA/Forms/170421184-dashboardDesarrollo/`) ya resuelve, para el caso de equipo, un gráfico de
barras apiladas con Chart.js (`eventos/170421184-FORM_SCRIPTS.js`, función que arma
`cerradosVsCreadosChart`/`tiempoResolucionChart`), pero no tiene un combo de desarrollador
condicionado por admin — ese patrón no existe aún resuelto en ningún formulario relevado hasta
ahora.

## Goals / Non-Goals

**Goals:**
- Dejar el layout completo y visualmente final del formulario, con los 8 bloques indicados en el
  mockup de la tarea (encabezado+combo, 5 stat cards, 2 paneles de gráfico, 3 paneles de detalle).
- Reutilizar el mismo enfoque de Chart.js que `abm/dashboardDesarrollo` para los gráficos de barras
  apiladas, en vez de introducir una librería o patrón nuevo.
- Dejar nombres de variables/IDs de control ya pensados para que una iteración futura pueda
  enchufar datos reales sin tener que rehacer el layout.

**Non-Goals:**
- No se decide en este change el diseño del/los procedure(s) que eventualmente alimentarán cada
  panel con datos reales — eso es explícitamente una iteración futura (ver proposal.md - What
  Changes).
- No se resuelve el comportamiento real del `SELECT` de rango del panel "Cumplimiento" más allá de
  dejarlo visible y funcional como control (cambia su valor seleccionado, no recalcula nada).

## Decisions

- **Gráficos Chart.js**: clonar el enfoque de `abm/dashboardDesarrollo` — un `<canvas>` por gráfico,
  inicializado en un evento de formulario (`FORM_ONLOAD` o un script de scripts propio) con
  `new Chart(ctx, {...})`, usando `type: "bar"` con `scales.x.stacked`/`scales.y.stacked` en `true`
  para las barras apiladas del panel "Horas por semana". Alternativa descartada: armar el gráfico a
  mano con SVG/CSS — se descarta porque el proyecto ya tiene Chart.js resuelto y probado en el
  formulario hermano, y duplicar lógica de render a mano no aporta nada.
- **Combo "Desarrollador" condicionado por admin**: dado que no se identificó, en la exploración
  acotada de esta propuesta, un control estándar ya resuelto para "combo de desarrollador visible
  solo para admin" en otro formulario, la identificación del control/catálogo exacto a reutilizar
  (o, si no existe ninguno comparable, el patrón de armado de un combo nuevo poblado por catálogo de
  desarrolladores) se resuelve en la fase de implementación (`openspec-apply-change`), tal como
  indica la especificación técnica de la tarea original. La condición de visibilidad en sí
  (`_usuario.ES_ADMIN = 1`) se evalúa en el evento `FORM_ONLOAD`, ocultando/no renderizando el
  control en vez de deshabilitarlo, para que no ocupe espacio en el layout (criterio de aceptación
  de la tarea).
- **Datos hardcodeados**: cada stat card, gráfico y panel lee sus valores desde una estructura
  JavaScript estática (arrays/objetos literales) en vez de desde un control oculto o variable de
  formulario — simplifica la iteración futura (reemplazar la estructura estática por el resultado
  de un webservice sin tocar el render) y evita crear infraestructura de datos que esta tarea
  explícitamente no necesita.
- **Panel "Cumplimiento"**: el `SELECT` de rango se arma como un control nativo del sistema (mismo
  patrón que cualquier combo del formulario) sin evento `onChange` que dispare ningún recálculo —
  cambiar de opción solo cambia el valor seleccionado visualmente, consistente con el alcance
  "Fuera de alcance" de la tarea.

## Risks / Trade-offs

- [Riesgo] El combo de desarrollador puede terminar reinventado si la fase de implementación no
  encuentra un control reutilizable → Mitigación: la tarea de implementación debe primero consultar
  `dependencias/dependencias.json` y los formularios de catálogo de desarrolladores conocidos
  (p.ej. los usados por `crear-tarea-dev`/`listar_desarrolladores` en el dominio de tickets) antes
  de crear un control nuevo desde cero; si no aparece nada reutilizable tras 1-2 búsquedas puntuales,
  seguir con un combo nuevo poblado a mano es aceptable para este alcance.
- [Riesgo] Como todo el dato es hardcodeado, existe la tentación de saltear la condición
  `_usuario.ES_ADMIN` "total total no hay datos reales" → Mitigación: el criterio de aceptación de
  la tarea exige igual la condición de visibilidad real, que es justamente lo único no-hardcodeado
  de este change — debe implementarse igual, sin excepción.
