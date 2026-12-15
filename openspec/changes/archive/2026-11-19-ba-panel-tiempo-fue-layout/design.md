## Context

Ver proposal.md - Why. El panel "En que se fue el tiempo" ya consume datos reales por tipo de
tarea; este change es puramente de presentación sobre el HTML que arma
`renderizarPanelEnQueSeFueElTiempo()` en `eventos/170771187-FORM_SCRIPTS.js`, más un ajuste de
altura de header entre dos `.card-header` del mismo formulario.

El JS de eventos JK3 arma HTML dinámico con plantillas `[MARCADOR]` + `.replace()`, DOM solo vía
jQuery, y el mapa de colores por tipo de tarea (`COLORES_TIPO_TAREA`/`COLOR_TIPO_TAREA_FALLBACK`)
ya existe en la misma función — se reusa tal cual, sin tocar el cálculo de horas/porcentaje ni la
llamada a `WebserviceJKMT.Ejecutar()`.

Para la paridad de altura de headers, el precedente ya resuelto en `abm/dashboardDesarrollo`
(comentarios `ba-dashboard-desarrollo-sin-scroll`, 2026-10-26) combina dos técnicas en ese
formulario:
1. CSS scoped `[data-nombre_control="PANEL - #<ID>"] .card { height: 100%; }` dentro de
   `@media screen and (min-width: 768px)`, para estirar el **`.card` completo** de dos paneles en
   la misma fila a igual altura.
2. Un placeholder invisible (mismo markup/clases que los badges reales del otro header, con
   `visibility: hidden` y sin `onclick`) para igualar el ancho/alto de la zona derecha del header
   cuando un header tiene badges y el otro no.

## Goals / Non-Goals

**Goals:**
- Igualar la altura del `.card-header` de `PANEL_HORAS_POR_SEMANA` y
  `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`, sin importar si el título de alguno envuelve a dos líneas.
- Reusar un criterio ya validado en el sistema (el de `abm/dashboardDesarrollo`) en vez de inventar
  uno nuevo.

**Non-Goals:**
- No se busca igualar la altura del `.card` completo (body incluido) de ambos paneles — ninguna
  especificación ni criterio de aceptación de la tarea #6837 pide eso, y los cuerpos de ambos
  paneles ya tienen contenido de alturas naturalmente distintas (gráfico Chart.js vs. lista de
  filas) que no hay que forzar a coincidir.
- No se reescribe el combo `COMBO_DESARROLLADOR` ni la lógica de carga de ninguno de los dos
  paneles.

## Decisions

### Layout de fila individual (panel "En que se fue el tiempo")
La función `renderizarPanelEnQueSeFueElTiempo()` sigue recibiendo las mismas horas/porcentajes por
tipo de tarea ya calculados en cliente. Se reemplaza únicamente la plantilla HTML de cada fila:
- Se quita el marcado de la barra horizontal segmentada superior (0-100% compartida).
- Cada fila pasa de "círculo + nombre + horas/porcentaje al fondo" a dos líneas: una línea superior
  con nombre a la izquierda y `<strong>horas</strong> <span class="text-muted">porcentaje</span>` a
  la derecha, y una línea inferior con una barra de progreso Bootstrap (`.progress`/`.progress-bar`)
  individual, `width` seteado al porcentaje de esa fila y `background-color` con el color propio de
  `COLORES_TIPO_TAREA`.
- Alternativa descartada: mantener la barra segmentada superior y solo agregar las barras
  individuales — se descarta porque el mockup del desarrollador (tarea #6837) no la incluye y
  duplicaría la misma información dos veces.

### Paridad de altura de headers (Horas por semana / En que se fue el tiempo)
Se aplica la **técnica 1** del precedente (CSS scoped dentro de `@media screen and
(min-width: 768px)`), pero apuntando al `.card-header` en vez de al `.card` completo:

```css
@media screen and (min-width: 768px) {
  [data-nombre_control="PANEL - #PANEL_HORAS_POR_SEMANA"] .card-header,
  [data-nombre_control="PANEL - #PANEL_EN_QUE_SE_FUE_EL_TIEMPO"] .card-header {
    min-height: <alto que necesita el título de dos líneas>;
  }
}
```

- Se descarta estirar el `.card` completo (`height: 100%`) porque acá el problema está acotado al
  header (el título "En que se fue el tiempo" envuelve a dos líneas en su `col-md-5`); estirar todo
  el `.card` no resuelve esa causa y además violaría el Non-Goal de igualar body.
- Se descarta la técnica 2 (placeholder invisible con badges) porque ninguno de los dos headers
  tiene badges reales en su zona derecha (`.ms-auto.pe-2` vacío en ambos, según la tarea) — no hay
  nada que igualar ahí, el placeholder de esa técnica responde a un problema distinto (asimetría de
  badges, no de wrapping de título).
- El valor concreto de `min-height` se fija en la implementación midiendo la altura real que ocupa
  el título de dos líneas de "En que se fue el tiempo" con el `font-size`/`line-height` vigente del
  `.card-header`, en vez de adivinar un valor fijo acá.

## Risks / Trade-offs

- [Un futuro cambio de texto en cualquiera de los dos títulos podría volver a desalinear los
  headers si el `min-height` quedó ajustado muy justo] → dejar el comentario inline con fecha +
  motivo (convención JK3: no borrar/ajustar sin dejar rastro) para que quien lo toque después sepa
  por qué existe ese `min-height` y lo recalibre si hace falta.
- [Los colores de `COLORES_TIPO_TAREA` dependen de que no se agregue un octavo tipo de tarea sin
  actualizar el mapa] → no es un riesgo nuevo introducido por este change (el mapa ya existía),
  pero las barras individuales lo hacen más visible; sin acción de este change — fuera de alcance.
