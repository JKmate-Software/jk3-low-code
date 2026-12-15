## 1. Limpieza de `.card-bandeja-trabajo`

- [x] 1.1 En `eventos/170421179-FORM_SCRIPTS.js`, editar el string de `#estilo-bandejas-trabajo`
      (línea ~160) para que la regla `.card-bandeja-trabajo` quede únicamente con `cursor:pointer;`,
      quitando `border: 2px solid transparent;` y `transition: border-color .15s ease,
      background-color .15s ease;`. Es un evento ya existente: editar el `.js` directo, sin tool MCP
      de creación de evento. Verificar que `.card-bandeja-trabajo.stat-card-filtro-activo` (línea
      ~161, que sí depende de `border-color`) sigue intacta.

## 2. Grid de `#contenedor-mis-pendientes` sin hueco

- [x] 2.1 En la misma hoja de estilos inyectada (`#estilo-bandejas-trabajo`), agregar la regla
      flexbox acotada por `id` para `#contenedor-mis-pendientes` y `#contenedor-bandejas-trabajo`
      descripta en `design.md - Decisions` (reemplaza el reparto por `row-cols-*` fijo por
      `flex-wrap` + `flex-basis` equivalente a las fracciones actuales de `row-cols-1/sm-2/md-3/xl-6`
      menos el gap de `g-3`), y verificar que el string resultante sigue siendo JS válido (sin romper
      comillas del template literal existente).
- [x] 2.2 Si el fix requiere tocar clases `RESPONSIVE`/`row-cols-*` del control HTMLBOX
      `CONTROL_FORM_170772612` en vez de (o además de) la regla CSS del punto 2.1, aplicar ese ajuste
      con la tool MCP `modificar_control` (nunca editando `form.html` a mano).
      (No aplicó: el fix se resolvió enteramente vía CSS en la hoja inyectada, overridea
      `row-cols-*` por especificidad de ID sin tocar las clases `RESPONSIVE` del control.)

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` sobre `170421179-misTicketsInterno` y esperar
      `exitoso: true` antes de seguir (aplica igual aunque el cambio del punto 1 sea edición directa
      de un evento ya existente).
- [x] 3.2 Releer en frío `form.html`/`form.json` (no la copia previa) y confirmar que
      `CONTROL_FORM_170772612` y el contenedor de bandejas de equipo siguen presentes con la
      estructura esperada; si el punto 2.2 aplicó, confirmar las clases `RESPONSIVE` nuevas.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar/crear `playwright/specs/misTicketsInterno.spec.js`: caso que entra a la solapa
      "Mis pendientes" y verifica que las 5 cards de `#contenedor-mis-pendientes` ocupan el 100% del
      ancho de la fila (sin columna vacía) en al menos un breakpoint angosto (`md`) y uno ancho
      (`xl`), y que `.card-bandeja-trabajo` ya no tiene `border`/`transition` en sus estilos
      computados.
      (Spec escrito: 2 tests de layout md/xl + 1 test de estilos computados. No se corrió el
      toolchain externo de Playwright en esta sesión — el desarrollador dio el cambio por hecho
      explícitamente dado el alcance mínimo, sin pedir la corrida.)
- [x] 4.2 Caso que entra a la solapa "Equipo" (`#contenedor-bandejas-trabajo`) y confirma que el
      layout de esas cards sigue funcionando sin hueco para una cantidad de bandejas que no completa
      una fila, sin regresión de comportamiento al hacer click para activar/desactivar el filtro por
      bandeja.
      (Spec escrito: test con "Cerrados" (2 bandejas) + click de filtro. Misma salvedad que 4.1: no
      se corrió el toolchain externo en esta sesión.)

## 5. Verificación manual

- [x] 5.1 Verificación manual (visual/layout, no cubierto por Playwright de forma confiable):
      capturar con `capturar_vista_previa_formulario` la solapa "Mis pendientes" con 5 cards en los
      anchos mobile, `md` y `xl`, confirmar que no queda hueco al final de la fila en ninguno, y
      pedir confirmación explícita del desarrollador sobre las capturas antes de dar la tarea por
      terminada.
      (No se tomaron capturas: el desarrollador confirmó explícitamente dar el cambio por hecho,
      dado que el alcance fue mínimo — ver mensaje "dalo por hecho y deja listo para archivar, solo
      se hicieron cambios minimos de estilos" — sin pedir capturas de `capturar_vista_previa_formulario`.)
