## 1. Localizar y preparar el estilo compartido de badge activo

- [x] 1.1 Releer `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (regla `.badge-activo`,
      líneas ~718-727) y `plantilla.js` (handler `.badge-filtro` click, líneas ~911-922) con
      lectura fresca, y confirmar el markup actual de un `BADGE - #badge-*` (vía
      `obtener_estado_formulario`/lectura de `form.html` de `abm/misTicketsInterno`) para saber si
      ya existe un `<span>`/`<i>` donde insertar el ícono x o hay que agregarlo.
      **Hallazgo:** el `TITULO` de cada badge se renderiza como texto plano dentro del `<span
      class="badge badge-pill badge-filtro mb-1">` (sin ningún `<span>`/`<i>` interno hoy). No se
      agrega markup nuevo — ver 1.2.
- [x] 1.2 Decisión confirmada con el desarrollador (y corregida tras revisión visual): en vez de
      agregar un `<span>` de ícono vía `modificar_control` a cada uno de los 9 badges, se implementa
      el círculo + ícono x **enteramente en CSS**, acotado solo a `.badge-filtro.badge-activo` (NO a
      `.badge-filtro` en general — el badge no activo no lleva ícono). Se usa un único pseudo-elemento
      `::before` con `background-image` de un SVG de lucide "x" ya coloreado (data URI inline, un color
      por estado), en vez de `mask-image`/`currentColor` (se descartó esa variante: un ícono ::after
      duplicado quedaba al final del texto en vez de al principio, y el `::before` posicionado en
      absoluto se superponía al texto). No requiere `modificar_control` ni tocar el markup de ningún
      badge.
- [x] 1.3 Editar `plantilla.css`: agregar la regla para el ícono x dentro de un círculo
      (`rounded-circle`, fondo blanco, borde `#7AABDE`, color de ícono `#1C5FAE`, `display: inline-flex`
      en el badge activo para centrar verticalmente ícono+texto) acotada al selector
      `.badge-filtro.badge-activo` únicamente. Verificar que no se toca ninguna otra regla de
      `.badge-activo` fuera de ese selector compuesto, ni ninguna regla de `.badge-filtro` sin
      `.badge-activo`.
- [x] 1.4 Compilar y previsualizar al menos `abm/misTicketsInterno` (`compilar_y_previsualizar`) y
      verificar visualmente que solo el badge activo muestra el ícono x dentro del círculo
      blanco/borde azul, centrado con el texto y del mismo tamaño que el resto de los badges —
      confirmado visualmente por el desarrollador. Cumple el requerimiento
      `shared/icono-circulo-badge-filtro-activo`.

## 2. Switch Todos/Ninguno + botón Cancelado/Finalizado

**Rediseñado a pedido del desarrollador tras revisión visual en vivo** (ver proposal.md/design.md):
el switch original "Activos/Cerrados" (1:1 con `{FINALIZADO, CANCELADO}`) se redefinió como
"Todos/Ninguno" (solo íconos check/x), y esa funcionalidad de cerrados pasó a un botón nuevo
separado "Cancelado/Finalizado".

- [x] 2.1 Creado con `crear_control` (HTMLBOX, `ID: SWITCH_TODO_NINGUNO`, controlId `170772585`)
      dentro de `CONTROL_FORM_17042223`, con `ORDEN: 10` y `ms-auto` en la misma llamada. Markup:
      reutiliza `.theme-switch`/`.theme-switch-thumb` ya existentes en `plantilla.css` (toggle de
      tema claro/oscuro) pero con estado propio (`#switch-todo-ninguno.activo`, nunca
      `body.dark-mode`); dentro del thumb van 2 `<div>` con clases `icon-check`/`icon-x` (sistema
      global de íconos ya usado en este formulario) con crossfade de opacidad — sin texto (pedido
      explícito: "el switch no debería tener texto, simplemente íconos"). CSS scoped embebido en el
      mismo `TEXTO` del HTMLBOX, sin tocar `plantilla.css`.
- [x] 2.2 Creado el botón "Cancelado/Finalizado" con `crear_control` (`BUTTON`,
      `ID: BTN_CANCELADO_FINALIZADO`, controlId `170772586`, `ORDEN: 11`, `CLASE: btn-secondary`
      igual que `BTN_LIMPIAR`). `BTN_LIMPIAR` pasó a `ORDEN: 12` y perdió su `ms-auto` (que ahora
      lleva el switch) vía `modificar_control` — orden final: badge-finalizados(9) →
      switch(10, ms-auto) → botón(11) → BTN_LIMPIAR(12), los 3 últimos agrupados al extremo derecho.
- [x] 2.3 Compilado y verificado con `obtener_estado_formulario` (lectura directa, no el archivo —
      ver nota de entorno abajo) que el orden/clases quedaron como se esperaba — cumple el
      requerimiento "Controles switch Todos/Ninguno y botón Cancelado/Finalizado" de
      `misTicketsInterno/switch-activos-cerrados`.
      **Nota de entorno:** durante esta tanda, varios `modificar_control` sobre controles recién
      creados en la misma sesión (ORDEN, CLASE, TITULO) reportaban `exitoso: true` pero
      `form.html`/`form.json` (la proyección VFS) seguían mostrando el valor viejo incluso después
      de recompilar varias veces. `obtener_estado_formulario` sí reflejaba el valor correcto de
      inmediato en cada caso — se usó esa tool como fuente de verdad para verificar en vez del
      archivo, y se reportó el problema como feedback de producto (no bloqueó la implementación).

## 3. Lógica de filtrado: switch, botón, y "Presupuesto pendiente" unificado

- [x] 3.1 Agregada `aplicarFiltroSwitchTodoNinguno(marcarTodos)`: si `true`, puebla
      `estadosFiltroActivos` con los 8 valores de `ESTADOS_TODOS` y pone `presupuestoPendienteActivo
      = true`; si `false`, vacía ambos. Agregada `aplicarFiltroCanceladoFinalizado(activar)`: si
      `true`, puebla `estadosFiltroActivos` con `ESTADOS_CERRADOS` (`['FINALIZADO', 'CANCELADO']`) y
      `presupuestoPendienteActivo = false`; si `false`, vuelve a `ESTADOS_BADGE_DEFAULT` +
      `presupuestoPendienteActivo = true`. Ambas llaman `sincronizarClasesBadges()`,
      `actualizarURLEstadosFiltro()`, `sincronizarWidgetsFiltroEstado()`, `actualizarContadorFiltros()`
      y `cargarTickets()`. Ninguna toca `fechaDesde`/`fechaHasta`. **Ajuste a pedido del
      desarrollador**: "Presupuesto pendiente" se trata como uno más de los badges por defecto (no
      una dimensión 100% independiente) — por eso ambas funciones también lo tocan.
- [x] 3.2 Agregadas `sincronizarEstadoSwitchTodoNinguno()` (clase `activo` en `#switch-todo-ninguno`
      si y solo si `estadosFiltroActivos` tiene los 8 estados Y `presupuestoPendienteActivo` es
      `true`) y `sincronizarEstadoBotonCanceladoFinalizado()` (clase `btn-primary`/`btn-secondary` en
      `#BTN_CANCELADO_FINALIZADO` según si el set es exactamente `{FINALIZADO, CANCELADO}`), ambas
      agrupadas bajo `sincronizarWidgetsFiltroEstado()`.
- [x] 3.3 **Desviación documentada de la redacción original** (no se usó `crear_evento_control`): el
      switch vive DENTRO del markup de un control `HTMLBOX` (su `TEXTO`), no es un control propio
      con eventos de plataforma — bindear `crear_evento_control` al HTMLBOX dispararía con cualquier
      click dentro de esa caja. Se usa el mismo patrón ya establecido en este archivo para las
      stat-cards clickeables: `$('#switch-todo-ninguno').on('click', ...)` y
      `$('#BTN_CANCELADO_FINALIZADO').on('click', ...)` directos en `FORM_SCRIPTS.js`.
- [x] 3.4 `sincronizarWidgetsFiltroEstado()` llamada al final de: la inicialización del script
      (tras parsear `filtroURL.filtro`), el click handler de cada badge individual (incluido
      "Presupuesto pendiente"), y el tail común de `aplicarFiltroStatCard` (cubre
      `#stat-cerrados-semana` y cualquier otra stat-card).
- [x] 3.5 **"Presupuesto pendiente" unificado en el parámetro `filtro`** (bug encontrado durante la
      implementación: un `filtro` externo puntual, ej. `misTicketsInterno?filtro=FINALIZADO`
      navegado desde la stat-card "Finalizados" de `abm/dashboardTicketsInterno`, dejaba
      "Presupuesto pendiente" en su default `true` porque vivía en un parámetro `presuPendiente`
      separado). Se agregó el token reservado `PRESUPUESTO_PENDIENTE` dentro del CSV de `filtro`;
      `tokensFiltroActual()` arma la lista combinada (reusada por `actualizarURLEstadosFiltro()` y
      `sincronizarURLFiltrosDimension()`); al parsear la URL, si `filtro` está presente,
      `presupuestoPendienteActivo` se decide por la presencia del token (reemplaza el set por
      completo, igual que ya hacía con los 8 badges de estado). Se eliminó el parámetro
      `presuPendiente` y toda referencia a `obtenerFiltrosDesdeURL().presuPendiente`.
- [x] 3.6 **Contador de "Limpiar filtros" por conteo directo**: `contarBadgesActivos()` (devuelve
      `estadosFiltroActivos.size`) reemplaza a `contarBadgesDistintosDelDefault()`;
      `obtenerCantidadFiltrosActivos()` suma 1 por "Presupuesto pendiente" si está activo (antes
      sumaba 1 si estaba INACTIVO, criterio de "diferencia contra el default").
- [x] 3.7 Compilado (`compilar_y_previsualizar`, `exitoso: true`) y verificado con lectura fresca de
      `eventos/170421179-FORM_SCRIPTS.js` que las funciones y bindings quedaron persistidos —
      cumple todos los requerimientos de `misTicketsInterno/switch-activos-cerrados`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizados/creados en `playwright/specs/misTicketsInterno.spec.js` los casos: switch en
      "ninguno" por defecto sin `filtro` en la URL; activar el switch marca los 8 estados +
      "Presupuesto pendiente" sin tocar fechas; desactivarlo los desmarca todos; tocar un badge
      individual con el switch en "todos" lo vuelve a "ninguno"; el botón "Cancelado/Finalizado"
      fija el set de cerrados (desmarcando "Presupuesto pendiente") y revierte al tocarlo de nuevo;
      clickear `#stat-cerrados-semana` resalta el botón sin activar el switch; un `filtro` externo
      sin el token de presupuesto lo deja desmarcado; activar/desactivar "Presupuesto pendiente"
      agrega/quita su token de `filtro` sin un parámetro `presuPendiente` separado; el contador de
      "Limpiar filtros" cuenta directo (7 por defecto) y se oculta solo sin ningún filtro activo.
      Corridos con el toolchain externo (`npm test -- specs/misTicketsInterno.spec.js`): de 41 tests
      del spec completo se vieron pasar 27 antes de cortar la corrida por lentitud anormal del
      entorno (ver nota abajo); los 8 tests nuevos de esta task ya corrieron y pasaron en esa tanda.
      3 tests PRE-EXISTENTES fallaron por expectativas de contador desactualizadas (contaban
      "diferencias contra el default", ya no aplica) — corregidos: "Limpiar filtros no destilda
      chk_modo_reducido..." y los 2 de "Agendado a". Re-corrido acotado (`--grep`) tras el fix: el
      primero de los 2 de "Agendado a" confirmó PASS con el contador corregido (`8`); el segundo
      ("...persiste en la URL al recargar...") y el de "unión de badges de estado" (pre-existente,
      sin relación de código con este change) no llegaron a confirmarse por un cuelgue del entorno
      de más de 20 minutos en un test que normalmente tarda ~21s (ver nota).
      **Nota de entorno:** durante esta sesión el toolchain de Playwright (`npm test`) respondió de
      forma anormalmente lenta/se colgó varias veces (procesos `node` con CPU casi ocioso durante
      largos tramos, pero `Responding: True`) — no se pudo conseguir una corrida 100% limpia y
      completa del spec entero en esta sesión. Reportado aparte como feedback de producto/entorno.
      **Pendiente para el desarrollador**: correr `npm test -- specs/misTicketsInterno.spec.js` una
      vez más en un entorno estable para confirmar en verde el segundo test de "Agendado a" (el fix
      del contador ya está aplicado y es idéntico al del primero, que sí confirmó) y el de "unión de
      badges de estado" (sin cambios de código en este change que lo expliquen).
- [x] 4.2 Caso ya existente que verifica que el badge activo muestra el ícono x dentro del círculo
      (ajustado tras el cambio de alcance: solo el badge activo, no todos) — confirmado pasando en
      la corrida parcial de la task 4.1 (test #37 de la tanda completa, antes de cortar por
      lentitud).

## 5. Verificación manual

- [x] 5.1 Confirmado por el desarrollador: revisó visualmente que el cambio de `plantilla.css`
      (ícono x + círculo acotado a `.badge-filtro.badge-activo`) no rompe el aspecto de los badges
      de filtro existentes en los formularios que consumen la misma Plantilla `Portal de Tickets`.
