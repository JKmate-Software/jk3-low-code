## 1. Relevamiento previo

- [x] 1.1 Con `obtener_estado_formulario` (o lectura directa de `form.html`), ubicar el/los control(es)
  HTMLBOX del panel "Cumplimiento" en `abm/dashboardDetallexDesarrollador`
  (`170771187-dashboardDetallexDesarrollador`) y confirmar el markup actual de los bloques
  `data-stat-metrica="cumplimiento-tareas-vencidas"` y
  `data-stat-metrica="cumplimiento-tickets-sin-respuesta"` (clases `card stat-card shadow-sm
  rounded-3` a remover).
- [x] 1.2 Con `obtener_estado_formulario` (o lectura directa de `form.html`), confirmar el markup
  exacto de `HTMLBOX_SALUD_BACKLOG` en `abm/dashboardDesarrollo`
  (`170421184-dashboardDesarrollo`) — estructura `col-12 col-sm-6 col-lg-4`, clases `fs-2 fw-bold` +
  label, y el divisor `border-end d-none d-md-block` — para replicar el mismo patrón, no uno
  nuevo.

## 2. Migración del markup del panel Cumplimiento

- [x] 2.1 Con `modificar_control` sobre el HTMLBOX del panel Cumplimiento, quitar las clases
  `card stat-card shadow-sm rounded-3` de los bloques "Tareas vencidas hoy" y "Tickets sin
  respuesta hace +2 días", reemplazándolas por el patrón de "Salud del backlog" (número grande
  `fs-2 fw-bold` + label chico), conservando los `id`/`data-stat-metrica` existentes sin cambios.
- [x] 2.2 Con `modificar_control` sobre el mismo HTMLBOX, agregar un `<div class="border-end
  d-none d-md-block"></div>` entre cada uno de los 3 bloques de la fila (% cumplimiento, tareas
  vencidas, tickets sin respuesta), de forma que en MD+ los 3 queden separados por una línea
  vertical y en mobile se apilen sin ella.
- [x] 2.3 Verificar que el bloque de % de cumplimiento (barra de progreso) no se modifica en su
  contenido, solo recibe el divisor agregado en 2.2.

## 3. Compilación y verificación en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDetallexDesarrollador` y esperar
  `exitoso: true`.
- [x] 3.2 Releer en frío (no desde el estado previo en memoria) el `form.html` compilado,
  buscando puntualmente los IDs `cumplimiento-tareas-vencidas` y
  `cumplimiento-tickets-sin-respuesta`, y confirmar que no quedan las clases `stat-card shadow-sm
  rounded-3` y que el divisor `border-end d-none d-md-block` está presente entre los 3 bloques.

## 4. Testing

- [x] 4.1 Verificación manual: con el desarrollador, capturar pantalla del panel "Cumplimiento" en
  ancho MD+ (3 bloques separados por línea vertical, sin cards) y en mobile (bloques apilados sin
  línea), y confirmar que los valores de los 3 indicadores siguen poblándose correctamente para al
  menos un desarrollador con datos reales.
- [x] 4.2 (Scope agregado durante implementación, a pedido del desarrollador) Centrado vertical de
  los bloques "Tareas vencidas hoy" / "Tickets sin respuesta" dentro de la altura de la fila, color
  dinámico por umbral (0 = verde `#27AE60`, 1-3 = ámbar `#D97706`, 4+ = rojo `#E74C3C`, "-" = gris
  `#64748B`) vía `colorPorValorStatCumplimiento()` en `eventos/170771187-FORM_SCRIPTS.js`, y
  `pe-md-4` en el bloque de % cumplimiento para que su contenido no choque con el divisor.
  Verificado visualmente por el desarrollador.
