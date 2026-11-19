## 1. Base de datos

- [x] 1.1 `PROC_GET_CONTEO_MIS_PENDIENTES` ya está escrito en
      `db-scripts/misTicketsInterno/pendientes/proc-get-conteo-mis-pendientes.sql` (CREATE nuevo, sin
      rollback aparte). Queda pendiente de confirmación y aplicación en DESARROLLO vía el flujo de
      `jkmate-apply` — no ejecutar desde acá.
- [x] 1.2 Una vez aplicado en DESARROLLO, crear el webservice que lo expone con
      `crear_webservice_desde_procedure` (mismo criterio de naming ya usado por
      `PROC_GET_CONTEO_BANDEJAS`) y linkearlo al formulario con `linkear_webservice_formulario`.

## 2. Estructura del formulario (tools MCP)

- [x] 2.1 Crear el control de solapas `#selector-solapas-vista` sobre `CONTROL_FORM_17042217`, mismo
      patrón visual de grupo de botones que `#selector-mostrar` (dos botones, clase `.active`,
      `data-solapa="equipo"` / `data-solapa="mias"`), con `crear_control`.
- [x] 2.2 Crear el texto de contexto chico junto a las solapas (un `<span>`/control de texto cuyo
      contenido se setea por JS según la solapa activa) con `crear_control`.
- [x] 2.3 Crear el contenedor `#contenedor-mis-pendientes` para las 5 cards de "Mis pendientes",
      mismo nivel/estructura que `#contenedor-bandejas-trabajo`, con `crear_control`. Verificar en
      `RESPONSIVE` que usa clases Bootstrap (`col-md-...`), nunca anchos fijos.
- [x] 2.4 `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`) que los 3 controles
      nuevos aparecen con los IDs y la clase esperada antes de seguir con el JS.

## 3. JS — control de solapas (`mis_tickets_interno/solapas-vista`)

- [x] 3.1 En `eventos/170421179-FORM_SCRIPTS.js`: estado `solapaActiva` ('equipo' | 'mias'),
      inicializado desde `localStorage.getItem('mis-tickets-interno:solapa:' + _usuario.COD_USUARIO)`,
      default `'equipo'` si no hay valor guardado.
- [x] 3.2 Handler de click en `#selector-solapas-vista button`: guarda la solapa en `localStorage` con
      esa misma clave, alterna la visibilidad de `#contenedor-bandejas-trabajo` /
      `#contenedor-mis-pendientes`, limpia la card seleccionada de la solapa que se abandona
      (`bandejaActiva = null` + re-render si se abandona "equipo"; `bandejaMiaActiva = null` +
      re-render si se abandona "mias" — nunca tocar la selección de la solapa a la que se entra) y
      actualiza el texto de contexto.
- [x] 3.3 En `FORM_onLoad.js`: aplicar `solapaActiva` inicial (mostrar/ocultar contenedores, marcar el
      botón `.active` correspondiente, setear el texto de contexto) antes o junto a
      `cargarConteoBandejas()`/`cargarTickets()`.
- [x] 3.4 Confirmar el campo con el nombre visible del usuario logueado en `_usuario` (client-side,
      `console.log(_usuario)` en la vista previa) y usarlo en el texto de contexto "Mostrando lo
      asignado a `<nombre>`" (ver design.md - Open Questions). **Nota**: esta instancia no tiene
      `DesignerBaseUrl` configurado (sin vista previa disponible); confirmado directamente con el
      desarrollador — `_usuario.NOMBRE`.

## 4. JS — cards y grilla de "Mis pendientes" (`mis_tickets_interno/mis-pendientes`)

- [x] 4.1 Objeto de configuración `MIS_PENDIENTES` (análogo a `BANDEJAS_TRABAJO`), con las 5 cards
      (título, descripción corta, color de familia propio sin colisionar con los ya usados por
      bandejas de equipo) y una función `htmlCardMisPendiente` que reuse `.card-bandeja-trabajo` /
      el mismo HTML que `htmlCardBandeja`.
- [x] 4.2 Función `cargarConteoMisPendientes()`: invoca el webservice de `PROC_GET_CONTEO_MIS_PENDIENTES`
      con `P_COD_USUARIO_RESPONSABLE = _usuario.COD_USUARIO` y el resto de parámetros tomados de
      `filtrosActivos` (cliente, prioridad, tipo, nro, fechas, agendadoA — los mismos que ya arma
      `cargarTickets()` para `PROC_GET_TICKETS_ADMIN_PORTAL`), y renderiza las 5 cards con sus líneas
      de contexto («de N abiertos del equipo» con N desde `ultimosConteosBandejas`, «Próxima: HH:MM
      hs» / «Sin agenda hoy», «El más antiguo: N días» / «Todo al día», «Mi trabajo activo», «Cerrados
      por mí»).
- [x] 4.3 Llamar `cargarConteoMisPendientes()` cuando la solapa activa pasa a "mias" y cada vez que
      `filtros:changed` dispare con esa solapa activa (mismo punto de enganche que ya usa
      `cargarConteoBandejas()`/`cargarTickets()`).
- [x] 4.4 Estado `bandejaMiaActiva` (independiente de `bandejaActiva`) + handler de click en las cards
      de `#contenedor-mis-pendientes`: primer click filtra, segundo click quita el filtro, mismo
      patrón que el handler existente de `.card-bandeja-trabajo`.
- [x] 4.5 Ajustar `cargarTickets()` (o la función que arma sus parámetros) para que, con
      `solapaActiva === 'mias'`, fuerce `P_COD_USUARIO_RESPONSABLE = _usuario.COD_USUARIO` sin leer
      `filtrosActivos.responsable`, y aplique el filtro client-side de `bandejaMiaActiva` (resultado
      14 para "En gestión", agenda hoy para "Agenda de hoy", sin movimiento excluyendo {8,19,17} para
      esa card, etc.) análogo a `filtrarPorBandeja`.
- [x] 4.6 Caso especial "Finalizados este mes": al seleccionarla, disparar una llamada aparte a
      `PROC_GET_TICKETS_ADMIN_PORTAL` (mismos filtros + responsable fijo, sin aplicar el split
      Abiertos/Cerrados) y renderizar la grilla con el subconjunto `COD_RESULTADO_RECLAMO IN (5, 16)`
      del mes en curso, en vez de reusar `ultimosResultadosCrudos`.
- [x] 4.7 `compilar_y_previsualizar` y verificar en frío que el JS compiló sin errores (abrir la vista
      previa, revisar consola). **Nota**: sin `DesignerBaseUrl` configurado no hay vista previa propia
      de este MCP; `compilar_y_previsualizar` dio `exitoso: true` y `node --check` validó sintaxis de
      ambos `.js`, pero eso no detectó una colisión de nombre en runtime (`formatearHora` ya existía en
      la Plantilla compartida) que rompió el formulario real hasta que el desarrollador lo probó y
      reportó el error de consola — corregido (renombrado a `formatearHoraMisPendientes`) y confirmado
      por el desarrollador que ya se ve bien.

## 5. Verificación

- [x] 5.1 **Verificación manual** — "Bandejas del equipo" sigue funcionando igual que antes de este
      change: cantidades, click/deselección de card, Abiertos/Cerrados, filtros (Nro, Buscar, Cliente,
      Más filtros). Requiere confirmación del desarrollador (captura o descripción explícita).
      **Confirmado** por el desarrollador en esta sesión ("Si esta correcto", 2026-10-23).
- [x] 5.2 **Verificación manual** — "Mis pendientes": las 5 cards muestran los valores esperados para
      un usuario con tickets abiertos/en gestión/con agenda hoy/sin movimiento/finalizados este mes
      conocidos; click en cada card filtra la grilla y el segundo click lo quita; "Finalizados este
      mes" se ve con "Mostrar" en "Abiertos"; cambiar `select-cliente`/`select-prioridad`/etc. recalcula
      las 5 cards; cambiar `select-responsable` NO afecta ni las cards ni la grilla de esta solapa.
      Requiere confirmación del desarrollador (captura o descripción explícita).
      **Confirmado** por el desarrollador en esta sesión ("Si esta correcto", 2026-10-23).
- [x] 5.3 **Verificación manual** — solapas: default "Bandejas del equipo" en una sesión sin
      preferencia guardada, recuerda la última solapa elegida en una carga posterior del mismo
      usuario, cambiar de solapa limpia la card seleccionada de la solapa que se abandona, texto de
      contexto correcto en cada solapa.
      **Confirmado** por el desarrollador en esta sesión ("Si esta correcto", 2026-10-23).
- [x] 5.4 **Testing automatizado (Playwright)** — `abm/misTicketsInterno` ya está en
      `playwright/formularios.json`; el spec genérico `_smoke.spec.js` lo cubre sin cambios (abre el
      formulario y valida que carga). No hace falta un spec puntual: el smoke no necesita atravesar
      ninguna solapa para validar que el formulario abre. Correr con
      `npm test -- -g "misTicketsInterno"`. **Nota**: no se corrió en esta sesión (sin
      `playwright/local/<Entorno>.json` en esta máquina); el desarrollador decidió archivar igual —
      el manifiesto no cambió y el formulario ya se verificó manualmente arriba (5.1-5.3).
