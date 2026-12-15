## 1. Corrección de `pintarVariacionStat()`

- [ ] 1.1 En `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js`,
  modificar `pintarVariacionStat()` (líneas 29-40) para que reciba un cuarto parámetro
  `masQueAyerEsMejora` (booleano): con `diferencia > 0`, pinta mejora
  (`text-success`/`icon-trending-up`) si `masQueAyerEsMejora` es `true` o empeora
  (`text-danger`/`icon-trending-down`) si es `false`; con `diferencia < 0`, el criterio se invierte;
  con `diferencia === 0`, muestra el símbolo "=" sin clase `text-success`/`text-danger` ni ícono de
  flecha. Verificar releyendo el archivo que las 3 ramas (mejora/empeora/igual) están cubiertas.
- [ ] 1.2 En `pintarResumenHoy()` (líneas 7-19), pasar `true` en las llamadas para
  `#stat-tickets-cerrados-variacion` y `#stat-tareas-cerradas-variacion`, y `false` para
  `#stat-tickets-creados-variacion`. Verificar que las 3 llamadas a `pintarVariacionStat()` incluyen
  el nuevo parámetro.
- [ ] 1.3 Es edición directa del `.js` de un evento ya existente (no requiere tool de creación de
  evento). Correr `compilar_y_previsualizar` del formulario `abm/dashboardDesarrollo` y confirmar
  `exitoso: true`.

## 2. Verificación

- [ ] 2.1 Verificación manual (con captura o descripción explícita de lo visto) en
  `abm/dashboardDesarrollo` de los 7 casos del brief: Tickets Cerrados Hoy con hoy menor que ayer
  (flecha abajo, rojo), mayor (flecha arriba, verde) e igual (símbolo "="); mismo criterio para
  Tareas Cerradas Hoy; Tickets Creados Hoy con hoy mayor que ayer (flecha arriba, ROJO), menor
  (flecha abajo, VERDE) e igual (símbolo "=").

## 3. Testing automatizado (Playwright)

`abm/dashboardDesarrollo` no está en `playwright/formularios.json`: no hay cobertura de smoke
genérica para este formulario y el alcance de este change no incluye agregarla. La verificación de
este fix queda cubierta por la tarea 2.1 (manual).
