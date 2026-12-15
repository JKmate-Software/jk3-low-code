## 1. Quitar click en stat-cards

- [x] 1.1 En `JK3-ADA/Forms/170421174-dashboardTicketsInterno/eventos/170421174-FORM_SCRIPTS.js`,
  eliminar el bloque "STAT-CARDS CLICKEABLES (tarea #6315)" completo: el `$(document).ready(...)`
  que agrega `cursor: pointer` y el handler `.on('click', ...)` sobre
  `#CONTROL_FORM_17042119 .stat-card[data-stat-estado], [data-stat-metrica]`, junto con las
  constantes que solo usa ese bloque (`ESTADOS_TOTAL_SISTEMA`, `ESTADOS_PENDIENTES_ACTIVOS`,
  `ESTADOS_SIN_FINALIZAR`, `TOKEN_PRESUPUESTO_PENDIENTE`, `METRICAS_DASHBOARD`), siempre que ninguna
  otra función del mismo archivo las siga usando (confirmar con una búsqueda de cada identificador
  antes de borrarlo). Se edita el `.js` de evento directo (ya existe), sin tools MCP de estructura.
  Verificar: el archivo ya no contiene el comentario "STAT-CARDS CLICKEABLES" ni ninguna de esas
  constantes huérfanas.
- [x] 1.2 Compilar con `compilar_y_previsualizar` y, tras la respuesta `exitoso: true`, releer en
  frío (no confiar en el estado previo) el bloque de `form.html`/`form.json` correspondiente a
  `CONTROL_FORM_17042119` para confirmar que el compilado no quedó referenciando JS roto.

## 2. Colores del gráfico de prioridades desde la paleta centralizada

- [x] 2.1 En el mismo archivo, dentro del módulo `GraficoPrioridades`, reemplazar el objeto
  `MAPA_PRIORIDADES` (hex hardcodeados `CRITICA`/`URGENTE`/`ALTA`/`MEDIA`/`BAJA`/`SIN ASIGNAR`) por
  una resolución de color vía las funciones globales ya expuestas por `plantilla.js` (Plantilla
  "Portal de Tickets"): `getEstiloPrioridad(prioridad).color` para el relleno del segmento y
  `getColorBadgeCss(getEstiloPrioridad(prioridad).badge)` (equivalente a
  `colorStatCardPrioridad(prioridad)`) para el borde, manteniendo igual el resto de
  `procesarTickets`/`construirConfigChart` (labels, data, rutas de navegación por click de
  segmento). Confirmar antes de implementar que `getEstiloPrioridad`/`colorStatCardPrioridad` quedan
  accesibles como funciones globales en el scope de este formulario (mismo patrón ya usado por
  `misTicketsInterno` en `170421179-FORM_SCRIPTS.js:821,834`) — si no estuvieran disponibles al
  compilar, es una dependencia de plantilla faltante a resolver con el desarrollador antes de seguir
  con esta tarea.
  Verificar: `MAPA_PRIORIDADES` ya no existe en el archivo; el color de cada segmento proviene de
  `getEstiloPrioridad`/`getColorBadgeCss`.
- [x] 2.2 Compilar con `compilar_y_previsualizar` y, tras `exitoso: true`, verificar manualmente en
  el dashboard que el gráfico "Distribución de tickets por prioridad" pinta cada prioridad con el
  mismo color que usan los badges/stat-cards de esa misma prioridad en `misTicketsInterno` (misma
  identidad visual: fondo y borde).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar o crear `playwright/specs/dashboardTicketsInterno.spec.js`: agregar un caso que
  haga click sobre una stat-card (de estado y de métrica agregada) y verifique que la URL no cambia
  (sin navegación a `misTicketsInterno`).
- [x] 3.2 En el mismo spec, agregar un caso que lea el color de relleno (`backgroundColor`) de al
  menos un segmento del gráfico `#grafico-prioridades` vía la instancia de Chart.js expuesta en el
  DOM/consola y lo compare contra el valor esperado de `getEstiloPrioridad` para esa prioridad (o,
  si no es practicable inspeccionar el canvas por Playwright, documentar la limitación y dejar ese
  caso como verificación manual en su lugar).

## 4. Verificación manual

- [x] 4.1 Confirmar con captura (o descripción explícita si no es posible) que ninguna stat-card del
  dashboard reacciona al click y que los colores del gráfico de prioridades coinciden con la paleta
  vigente — requiere confirmación explícita del desarrollador antes de dar la tarea por terminada.
