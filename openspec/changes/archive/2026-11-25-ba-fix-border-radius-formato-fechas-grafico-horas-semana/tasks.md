## 1. Corrección de border-radius del stack

- [x] 1.1 En `renderizarGraficoHorasPorSemana()` (`JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/eventos/170771187-FORM_SCRIPTS.js`),
  calcular por columna cuál segmento queda visualmente arriba (dataset "Tareas del backlog" si
  `tareasBacklog[i] > 0`, o el único dataset con valor > 0 si solo hay uno) y reemplazar el
  `borderRadius: 4` fijo de ambos datasets por un `borderRadius` calculado por índice de columna
  (función `(context) => ...` de Chart.js, usando `context.dataIndex`), de forma que solo el
  segmento de arriba de cada columna tenga el radius en su borde superior. Verificar editando el
  archivo y revisando que la función de `borderRadius` cubra los 3 casos: solo "Atención de
  tickets", solo "Tareas del backlog", y ambos con valor.
- [x] 1.2 Recordar: es edición directa de un evento ya existente (no hay `crear_evento_*` de por
  medio), pero igual requiere `compilar_y_previsualizar` después del cambio — ver tarea 3.1.

## 2. Corrección de formato de fecha

- [x] 2.1 En `formatearRangoSemana()` (mismo archivo), eliminar la rama que abrevia a
  `"DD-DD/MM"` cuando `inicioMoment.month() === finMoment.month()` y dejar una única rama que
  devuelva siempre `inicioMoment.date() + "/" + (inicioMoment.month() + 1) + " - " +
  finMoment.date() + "/" + (finMoment.month() + 1)`. Verificar leyendo la función resultante: debe
  quedar sin condicional de mismo mes, con un único `return`.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDetallexDesarrollador` y esperar
  `exitoso: true`.
- [x] 3.2 Releer en frío (buscando el ID puntual del control del gráfico, no todo el árbol) el
  `form.html`/`form.json` para confirmar que el JS compilado refleja los cambios de las tareas 1.1
  y 2.1.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear el spec `playwright/specs/dashboardDetallexDesarrollador.spec.js`
  (si ya existe uno para este formulario, extenderlo; si no, crearlo) con casos que verifiquen,
  leyendo la instancia real de `horasPorSemanaChart` expuesta en `window` (o sus `data.datasets[].borderRadius`
  resueltos) tras cargar el formulario:
  - una columna con ambos datasets > 0 tiene `borderRadius` resuelto en el dataset "Tareas del
    backlog" y sin radius en el borde superior del dataset "Atención de tickets" para ese índice;
  - una columna con un solo dataset > 0 mantiene el radius en el borde superior de ese dataset;
  - las etiquetas del eje X (`horasPorSemanaChart.data.labels`) tienen siempre el formato
    `"DD/MM - DD/MM"`, incluyendo al menos una semana que cruce de mes y una que no.

## 5. Verificación manual

- [x] 5.1 Abrir `abm/dashboardDetallexDesarrollador` en la instancia real y confirmar visualmente
  que el redondeo de esquinas del gráfico "Horas por semana" quedó en el borde superior visual del
  stack (no invertido) y que todas las etiquetas de semana muestran día y mes completos en ambos
  extremos — con confirmación del desarrollador (captura o descripción explícita de lo visto).
