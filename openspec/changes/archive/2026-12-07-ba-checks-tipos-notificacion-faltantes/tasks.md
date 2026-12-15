## 1. Controles nuevos en el panel de filtros

- [x] 1.1 Confirmar en la base real que `TIPO_NOTIF_TICKET` tiene exactamente 6 filas vigentes
      (1..6, con `TITULO` "Ticket asignado" para 5 y "Evento de ticket agendado" para 6) antes de
      crear los controles, vía `query_database`.
- [x] 1.2 Crear `CHK_TIPO_NOTIF_5` y `CHK_TIPO_NOTIF_6` en `PANEL_FILTROS_NOTIF` con la tool MCP
      `crear_control` (mismo `COD_TIPO_CONTROL` 2 y `RESPONSIVE` "col-md-3" que
      `CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_4`, `TITULO` según el paso 1.1), y verificar con
      `compilar_y_previsualizar` + lectura en frío de `form.json`/`form.html` (buscar los IDs de
      los dos controles nuevos) que quedaron creados como se esperaba.
      — Los controles se crearon al final de los hermanos (quedaban separados del grupo de checks
      1-4 por los campos de fecha/ticket); se reacomodó `ORDEN` de los 6 checks + fecha/ticket con
      `modificar_control` para que quedaran agrupados, y luego (a pedido del desarrollador) se creó
      un `DIV` contenedor (`CONTENEDOR_CHECKS_TIPO_NOTIF`, ID 170772761) dentro de
      `PANEL_FILTROS_NOTIF` y se movieron los 6 checks adentro con `mover_control`, con `ORDEN`
      1..6 (CHK_TIPO_NOTIF_1..6). Recompilado y reverificado en frío (`form.json`/`form.html`).
      El `div` generaba scroll por el `row` anidado dentro del `col-12` -- se le agregó `CLASE: "g-0"`
      al contenedor (cancela los márgenes negativos del `row`), confirmado por el desarrollador que
      quedó resuelto. Por pedido del desarrollador, el `RESPONSIVE` de los 6 checks pasó de
      `col-md-3` a `col-md-4` (3 por fila en vez de 4).

## 2. Evento de formulario

- [x] 2.1 Editar directamente `eventos/170771189-FORM_SCRIPTS.js`: agregar las claves `5` y `6` al
      diccionario `IDS_CHECK_TIPO_NOTIF` apuntando a los IDs de `CHK_TIPO_NOTIF_5`/
      `CHK_TIPO_NOTIF_6`, sin tocar el resto de `aplicarFiltrosNotif` (el recorrido del diccionario
      ya es genérico). Verificar releyendo el archivo tras guardar.
- [x] 2.2 Compilar el formulario (`compilar_y_previsualizar`) y confirmar `exitoso: true`.

## 3. Verificación end-to-end del filtrado

- [x] 3.1 Confirmar, probando contra la base real (no solo lectura de código), que
      `PROC_LIST_NOTIF_MSJ_TICKET` filtra correctamente pasando `P_TIPOS_NOTIF` con el tipo 5 solo,
      el tipo 6 solo, y una combinación de tipos 1/5/6 — comparando contra los criterios de
      aceptación de la tarea 7116.
- [x] 3.2 Si el paso 3.1 revela que el procedure o el webservice necesitan ajuste (por ejemplo
      lógica que asuma `TIPO_NOTIF` entre 1 y 4), escribir el script de ajuste en
      `db-scripts/notificaciones/pendientes/<nombre-descriptivo>.sql` (ver `db-scripts/README.md`)
      y esperar confirmación explícita del desarrollador antes de ejecutarlo — no modificar el
      procedure directo contra la base.
      — No aplica: 3.1 confirmó que el procedure ya filtra correctamente por 5, 6 y 1/5/6 sin
      ningún ajuste (usa CSV genérico con delimitador `;`, sin asumir rango 1-4).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/notificaciones.spec.js` con casos que cubran: el
      panel de filtros muestra 6 checks de tipo; filtrar solo por `CHK_TIPO_NOTIF_5` devuelve solo
      notificaciones `TIPO_NOTIF = 5`; filtrar solo por `CHK_TIPO_NOTIF_6` devuelve solo
      `TIPO_NOTIF = 6`; combinar varios tipos (incluyendo los nuevos) devuelve la unión correcta;
      "Limpiar filtros" destilda los 6 checks y resetea el contador a 0.
      — Los tests se agregaron en `playwright/specs/notificaciones-filtros.spec.js` (no
      `notificaciones.spec.js`): es el spec que ya cubre la capability `notificaciones/panel-filtros`
      según su propio header. 5 tests nuevos, corridos acotados con `-g` contra la instancia CREAR:
      los 5 pasaron.

## 5. Verificación manual

- [x] 5.1 Pedir al desarrollador confirmación visual (captura o descripción explícita) de que el
      panel de filtros muestra los 2 checks nuevos con el mismo estilo/layout que los existentes,
      antes de dar la tarea por terminada.
      — Confirmado explícitamente por el desarrollador: revisó manualmente y todo funciona
      correctamente.
