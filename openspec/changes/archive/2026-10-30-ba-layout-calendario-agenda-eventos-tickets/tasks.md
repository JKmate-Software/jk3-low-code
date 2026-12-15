## 1. Confirmar selector real contra el HTML compilado

- [x] 1.1 Leer `form.html` (o `obtener_estado_formulario` puntual sobre `panelAgendas`/
      `panelCalendarioAgenda`) del formulario `JK3-ADA/Forms/170421186-agendaEventoTickets` y
      confirmar el selector jQuery exacto que corresponde a `data-nombre_control="PANEL -
      #panelAgendas"` y a `data-nombre_control="PANEL - #panelCalendarioAgenda"` -- verificar que
      no son los mismos ids que sus contenedores internos (`#panelAgendas`/
      `#panelCalendarioAgenda`/`#CONTROL_CALENDARIO_MODAL`)

## 2. Implementar la función compartida de layout

- [x] 2.1 En `eventos/170421186-FORM_SCRIPTS.js`, dentro de `SCRIPT`, declarar la función
      `aplicarLayoutSinPanelAgendas()` que oculte el panel real de `#panelAgendas` (confirmado en
      1.1) y le quite `col-md-8`/agregue `col-12` al panel real de `#panelCalendarioAgenda`
      (confirmado en 1.1) -- verificar que la función no referencia `#CONTROL_CALENDARIO_MODAL`
- [x] 2.2 En el bloque `_es_cliente` de `iniciarAgendaEventoTickets`, reemplazar las dos líneas que
      hoy aplican el ancho sobre `#CONTROL_CALENDARIO_MODAL` por una llamada a
      `aplicarLayoutSinPanelAgendas()`, manteniendo sin cambios el resto del bloque (`.hide()` de
      `#panelAgendas` y `cargarEventos()`) -- verificar con lectura del diff que `_es_cliente` sigue
      llamando `cargarEventos()` después del cambio de layout

## 3. Agregar el caso operador no-propio

- [x] 3.1 En `iniciarAgendaEventoTickets`, agregar la condición `_usuario.DE_CREAR == 1 &&
      _usuario.PROPIO == 0` (rama nueva, distinta de `_es_cliente` y del `else` existente) que
      llame a `aplicarLayoutSinPanelAgendas()` y luego preseleccione `GRIDAGENDAS` con
      `agendaPorCodUsuario(_usuario.COD_USUARIO)` +
      `seleccionarFilaPorCampo("GRIDAGENDAS", "COD_AGENDA_EVENTO", ...)`, reutilizando el mismo
      mecanismo que ya usa `intentarAplicarAgendaInicial` -- verificar que el caso
      `_usuario.PROPIO == 1` sigue entrando a la rama `else` existente (`cargarAgendasDeCrear` +
      `intentarAplicarAgendaInicial`) sin pasar por la rama nueva

## 4. Compilar y verificar en frío

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `JK3-ADA/Forms/170421186-agendaEventoTickets` y
      esperar `exitoso: true`
- [x] 4.2 Releer `form.html`/`form.json` en frío (búsqueda puntual de `panelAgendas` y
      `panelCalendarioAgenda`, no listado completo del árbol) y confirmar que las clases
      `col-12`/`col-md-8` quedaron aplicadas como se definió en 2.1

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/agendaEventoTickets.spec.js` (crear si no existe), agregar un caso
      que loguee como un usuario con `DE_CREAR=1`/`PROPIO=1` y verifique que `PANEL - #panelAgendas`
      sigue visible (comportamiento sin cambios)
- [x] 5.2 En el mismo archivo, agregar un caso que loguee como un usuario con `DE_CREAR=1`/
      `PROPIO=0` y verifique que `PANEL - #panelAgendas` no es visible y que `PANEL -
      #panelCalendarioAgenda` tiene la clase `col-12`
- [x] 5.3 En el mismo archivo, agregar o actualizar un caso que loguee como cliente
      (`DE_CREAR=0`) y verifique que `PANEL - #panelCalendarioAgenda` tiene la clase `col-12` (antes
      quedaba angosto por el bug de `#CONTROL_CALENDARIO_MODAL`)

## 6. Verificación manual

- [x] 6.1 Con un usuario `DE_CREAR=1`/`PROPIO=0` real, confirmar visualmente (captura o
      descripción explícita) que el calendario ocupa el ancho completo sin hueco vacío donde estaba
      `#panelAgendas`, y que al revisar la red/estado interno la agenda preseleccionada corresponde
      al usuario logueado -- requiere confirmación explícita del desarrollador antes de dar la
      tarea por terminada

      Confirmado por el desarrollador (2026-10-30): probado en vivo, funciona como se esperaba.
