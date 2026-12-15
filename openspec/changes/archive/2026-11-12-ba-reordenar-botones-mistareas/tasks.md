## 1. Reordenar los botones de la barra superior

- [x] 1.1 Con `mover_control` (o `modificar_control` si expone el campo `ORDEN` directamente),
  reordenar en `abm/misTareas` los controles `BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`,
  `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA` para que su `ORDEN` quede en ese orden relativo
  (Filtros, Etiquetas, Archivados, Refrescar, Nueva Tarea). Verificar releyendo `form.json` tras
  `compilar_y_previsualizar` (tarea 3.1) que el `ORDEN` de cada uno respeta esa secuencia.

## 2. Ajustar estilos y textos de los botones

- [x] 2.1 Con `modificar_control`, agregar la clase `btn-secondary` a `BTN_FILTROS` (hoy tiene
  `CLASE: "gap-1 text-white"`) y verificar en el `form.json` recompilado que `BTN_FILTROS.CLASE`
  incluye `btn-secondary`.
- [x] 2.2 Con `modificar_control`, quitar la clase `btn-secondary` de `BTN_AGREGAR_TAREA` (hoy tiene
  `CLASE: "btn-secondary gap-1 text-white"`) y verificar en el `form.json` recompilado que
  `BTN_AGREGAR_TAREA.CLASE` ya no la incluye.
- [x] 2.3 Con `modificar_control`, cambiar el `TITULO` de `BTN_REFRESCAR_TAREAS` para quitar el
  texto "Refrescar" y dejar solo el `<div class="icon-refresh-cw"></div>`, sin tocar su evento
  `BTN_REFRESCAR_TAREAS_CLICK`. Verificar en el `form.json` recompilado que el `TITULO` ya no
  contiene el texto "Refrescar" y que el evento sigue declarado igual.
- [x] 2.4 Con `modificar_control`, cambiar el `TITULO` de `BTN_AGREGAR_TAREA` de "Agregar Tarea" a
  "Nueva Tarea" (conservando el `<div class="icon-plus"></div>`), sin tocar su evento
  `CONTROL_FORM_170422483_CLICK`. Verificar en el `form.json` recompilado el nuevo texto y que el
  evento sigue declarado igual.
- [x] 2.5 Agregar espacio visible (`ms-5` en `RESPONSIVE`, vía `modificar_control`) entre
  `BTN_ARCHIVADOS` y `BTN_REFRESCAR_TAREAS` (nunca estilos en línea ni anchos fijos), dejando
  `BTN_FILTROS`, `BTN_ETIQUETAS` y `BTN_ARCHIVADOS` solo con el espaciado por defecto entre sí.
  Verificar en el `form.json` recompilado que la clase de espaciado quedó aplicada únicamente entre
  Archivados y Refrescar.
- [x] 2.6 Agregar `px-1` en `RESPONSIVE` (vía `modificar_control`) a los 5 botones de la barra
  superior (`BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`, `BTN_REFRESCAR_TAREAS`,
  `BTN_AGREGAR_TAREA`). En `BTN_ARCHIVADOS` no había lugar en el límite de 50 caracteres de
  `RESPONSIVE`/`CLASE`; con confirmación explícita del desarrollador se quitó `position-relati` de
  su `RESPONSIVE` para hacer espacio. Verificar en el `form.json` recompilado que los 5 controles
  tienen `px-1`.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` tras las tareas 1.1 y 2.1-2.5, esperar
  `exitoso: true`, y releer en frío (no desde el estado previo) `form.json`/`form.html` buscando
  puntualmente cada uno de los IDs `BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`,
  `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA` para confirmar que orden, clases y textos quedaron
  como se espera.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear o actualizar `playwright/specs/misTareas.spec.js` con un caso que, tras loguear y
  abrir `abm/misTareas`, verifique: (a) el orden de los botones de la barra superior (Filtros,
  Etiquetas, Archivados, Refrescar, Nueva Tarea), (b) que `BTN_REFRESCAR_TAREAS` no muestra texto
  "Refrescar", (c) que `BTN_AGREGAR_TAREA` muestra el texto "Nueva Tarea", (d) que `BTN_FILTROS`
  tiene la clase `btn-secondary` y `BTN_AGREGAR_TAREA` no la tiene.

## 5. Verificación manual

- [x] 5.1 Pedirle al desarrollador que confirme visualmente (idealmente con una captura) que hay
  espacio visible entre `BTN_ARCHIVADOS` y `BTN_REFRESCAR_TAREAS` en escritorio y en una resolución
  angosta (mobile/tablet), ya que el espaciado es un aspecto visual/layout que el test de
  Playwright del punto 4.1 no puede validar con precisión por sí solo. Confirmado por el
  desarrollador: verificó manualmente el resultado final (orden, textos, clases y espaciado) y no
  hizo falta captura adicional.
