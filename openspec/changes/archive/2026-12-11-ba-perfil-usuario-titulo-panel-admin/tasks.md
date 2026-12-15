## 1. Investigación previa (menú "Perfil")

- [x] 1.1 Localizar dónde vive la entrada de menú "Perfil" (plantilla/layout general, tabla de
  menú en BD u otro objeto) usando `search_objects`/`get_dependencies` del MCP `jk3-*`; si no se
  encuentra con 1-2 búsquedas puntuales, confirmar con el desarrollador antes de seguir. Verificar
  completado: queda identificado el archivo/control/objeto exacto a modificar en la tarea 5.
  **Resultado:** `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` — dos lugares con el link `<a href="/abm/perfil_usuario_tickets">`
  con texto "Perfil": el sidebar reducido de `propioLimitado` (~línea 614) y el sidebar completo
  (~línea 646). Ningún otro template/formulario checkouteado referencia "Perfil" en el menú. Nota:
  el `esAdmin` ya existente en ese archivo es `_usuario.DE_CREAR === 1` (distingue portal
  interno/cliente), NO es el `_usuario.ES_ADMIN === 1` que pide la spec — no reutilizar esa
  variable para esta condición, hay que leer `_usuario.ES_ADMIN` directamente.

## 2. Control de título

- [x] 2.1 Crear el control de título "Perfil" en `abm/perfil_usuario_tickets` con
  `crear_control` (mismo tipo que `TITULO_PERFIL` de `pruebaAdjuntos`, COD_TIPO_CONTROL=39),
  ubicado antes del panel de foto de perfil. Verificar completado: `compilar_y_previsualizar`
  exitoso y el control aparece en `form.html` al buscar su ID.
  **Resultado:** `TITULO_PERFIL` creado (controlId 170772786, ORDEN=1, antes de `PERFIL_FOTO`
  ORDEN=2). Compilado y verificado en `form.html`.
- [x] 2.2 **Agregada a pedido del desarrollador:** breadcrumb "Inicio > Perfil" vía `setBreadcrumb()`
  (función compartida de `plantilla.js`) en `FORM_onLoad.js`, igual que `abm/pruebaAdjuntos`
  (`setBreadcrumb([{ label: 'Inicio', url: '/' }, { label: 'Perfil' }])`). Compilado exitoso.

## 3. Panel de datos del usuario (UI)

- [x] 3.1 Crear el panel "Datos del usuario" con `crear_control`, ubicado debajo de `PERFIL_FOTO`
  (170772778), replicando el layout de `DATOS_PERSONALES_PANEL` de `pruebaAdjuntos` (`RESPONSIVE`
  con clases Bootstrap, sin anchos fijos).
  **Resultado:** `DATOS_PERSONALES_PANEL` creado (controlId 170772787, tipo PANEL/11, ORDEN=3).
- [x] 3.2 Crear dentro del panel los 4 controles de campo (Nombre, Alias, Email, Teléfono) con
  `crear_control`, replicando tipo/layout de `DATOS_PERSONALES_NOMBRE`/`_ALIAS`/`_EMAIL`/
  `_TELEFONO` de `pruebaAdjuntos`.
  **Resultado:** `DATOS_PERSONALES_NOMBRE` (170772788, TEXT), `DATOS_PERSONALES_ALIAS` (170772789,
  TEXT), `DATOS_PERSONALES_EMAIL` (170772790, TEXT), `DATOS_PERSONALES_TELEFONO` (170772791, tipo
  24 igual que el prototipo), todos `col-md-6` dentro de 170772787.
- [x] 3.3 `compilar_y_previsualizar` tras 3.1/3.2 y verificar en frío (releer `form.html` buscando
  los IDs nuevos) que el panel y sus 4 campos quedaron en la posición esperada.
  **Resultado:** compilado exitoso; `form.html` confirma el orden visual: título → `PERFIL_FOTO`
  → `DATOS_PERSONALES_PANEL` con sus 4 campos (se corrigió un `ORDEN` duplicado que había dejado
  el panel antes de `PERFIL_FOTO`).

## 4. Datos reales del usuario (backend)

- [x] 4.1 Escribir el script de creación del stored procedure `PROC_GET_DATOS_PERFIL_USUARIO` en
  `db-scripts/perfil_usuario_tickets/pendientes/crear_proc_get_datos_perfil_usuario.sql`
  (parámetro `P_COD_USUARIO INTEGER`, devuelve `NOMBRE`, `ALIAS`, `EMAIL`, `TELEFONO`,
  `RESULTADO`, `MENSAJE_ERROR`, siguiendo `firebird-conventions`) — **no ejecutar** hasta
  confirmación explícita del desarrollador; una vez aplicado, mover el archivo a
  `db-scripts/perfil_usuario_tickets/aplicados/` con prefijo `AAAAMMDD-`.
  **Resultado:** desarrollador confirmó aplicado ("ya esta hecho"); verificado con `extract_ddl`
  que el procedure existe en base tal cual el script; movido a
  `aplicados/20261211-crear_proc_get_datos_perfil_usuario.sql`.
  **Fix post-verificación manual (mismo día):** el desarrollador detectó que `NOMBRE` salía mal —
  usuarios sin `COD_CLIENTE` mostraban el `ALIAS` (ej. "bautistar") en vez del nombre real
  ("Bautista Rodriguez"), y usuarios con `COD_CLIENTE` mostraban `CLIENTES.NOMBRE` (razón social,
  ej. "FUTURO S.A." para el `COD_CLIENTE` 501870) en vez del nombre de la persona. Corregido en
  `db-scripts/perfil_usuario_tickets/aplicados/20261211-fix_proc_get_datos_perfil_usuario_nombre.sql`:
  `NOMBRE` sale siempre de `USUARIOS.NOMBRE` directo, sin fallback a `ALIAS` ni a `CLIENTES.NOMBRE`.
  Confirmado por el desarrollador ("ya lo corri") y verificado con `extract_ddl` que el procedure en
  base coincide con el fix.
  **Ajuste adicional** (a pedido del desarrollador): se agrega `P_COD_CLIENTE INTEGER` opcional
  (sentinel `0`, nunca `NULL`) — si se pasa `> 0`, `NOMBRE`/`EMAIL`/`TELEFONO` salen de `CLIENTES`
  para ese cliente puntual; si es `0`/no se pasa, sigue igual que el fix anterior (`USUARIOS`
  directo, `TELEFONO` de `EMPLEADOS` si `COD_EMPLEADO > 0` — de paso corrige que
  `COD_EMPLEADO = 0` entraba igual a esa rama). Script escrito en
  `db-scripts/perfil_usuario_tickets/pendientes/add_param_cod_cliente_proc_get_datos_perfil_usuario.sql`.
  El desarrollador lo corrió manualmente y confirmó; verificado con `extract_ddl` que coincide y
  movido a `aplicados/20261211-add_param_cod_cliente_proc_get_datos_perfil_usuario.sql`.
  `FORM_onLoad.js` ya manda `P_COD_CLIENTE: _usuario.COD_CLIENTE || 0` en la llamada.
  **Bug real detectado por el desarrollador en vivo** ("invalid request BLR... Input parameter
  mismatch"): el webservice `PROC_GET_DATOS_PERFIL_USUARIO` (código 17077117) había quedado
  registrado con el SSQL/parámetro viejo de 1 solo argumento (`P_COD_USUARIO`), de cuando se creó
  con `crear_webservice_desde_procedure` antes de este ajuste — esa tool no re-sincroniza
  automáticamente al alterar el procedure después. Corregido con `modificar_webservice` (SSQL →
  `SELECT * FROM PROC_GET_DATOS_PERFIL_USUARIO(@P_COD_USUARIO, @P_COD_CLIENTE)`) +
  `agregar_parametro_webservice` (`P_COD_CLIENTE`, Integer); verificado con
  `consultar_parametros_webservice` que quedaron los 2 parámetros.
- [x] 4.2 Tras confirmación y aplicación del script, crear el webservice con
  `crear_webservice_desde_procedure(nombreProcedure: "PROC_GET_DATOS_PERFIL_USUARIO")` y
  verificar en la respuesta que quedó linkeado a `perfil_usuario_tickets`.
  **Resultado:** webservice creado (código 17077117) y linkeado a 170771190; confirmado en
  `listar_webservices_del_formulario`.
- [x] 4.3 Declarar `PROC_GET_DATOS_PERFIL_USUARIO` en
  `JK3-ADA/Forms/170771190-perfil_usuario_tickets/dependencias/dependencias.json` (mostrando antes
  la tabla de la dependencia nueva y pidiendo confirmación, según el protocolo del repo).
  **Resultado:** `crear_webservice_desde_procedure` ya la agregó automáticamente a
  `dependencias.json` (con su `webservices/PROC_GET_DATOS_PERFIL_USUARIO.md`) en la misma llamada
  de la tarea 4.2 — no hizo falta ninguna edición manual.
- [x] 4.4 Modificar `FORM_onLoad.js` (evento ya existente, se edita directo el `.js`) para invocar
  `PROC_GET_DATOS_PERFIL_USUARIO` vía `WebserviceJKMT.Ejecutar()` con el `COD_USUARIO` del usuario
  logueado, y pintar los 4 campos del panel con la respuesta.
  **Resultado:** agregada `cargarDatosPerfilUsuario()` (función local, no `window.*`, solo se usa
  desde este mismo archivo) en `170771190-FORM_onLoad.js`, invocada junto a
  `cargarPerfilUsuarioActual()` ya existente. Pinta `DATOS_PERSONALES_NOMBRE/_ALIAS/_EMAIL/
  _TELEFONO` vía `$("#ID").val(...)`, con manejo de `RESULTADO`/`MENSAJE_ERROR` y error de red con
  `BSAlert`.
- [x] 4.5 `compilar_y_previsualizar` tras editar el evento (obligatorio aunque sea un evento ya
  existente) y verificar en frío que `form.html`/`form.json` reflejan el panel cargado.
  **Resultado:** compilado exitoso; `form.html` confirma los 4 inputs del panel con sus IDs
  correctos (`DATOS_PERSONALES_NOMBRE/_ALIAS/_EMAIL/_TELEFONO`).

## 5. Restricción de la sección "Foto de perfil" a admin

- [x] 5.1 **Corregido mid-implementación** (el desarrollador aclaró que la restricción original
  estaba mal entendida): NO se restringe la opción "Perfil" del menú ni el acceso al formulario —
  todo usuario puede entrar a ver/editar sus datos. Se revirtió el cambio en
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (`crearListadoTiposReclamosMenu()`, ambos
  lugares) a su estado original sin condición `ES_ADMIN`. En su lugar, se oculta la sección "Foto
  de perfil" (`#PERFIL_FOTO`) con el criterio `_usuario.ES_ADMIN === 1` (mismo patrón que
  `misTareas/icono-perfil-condicional-admin`), en `FORM_onLoad.js`: para no-admin se agrega la
  clase `d-none` a `#PERFIL_FOTO` y no se invoca `cargarPerfilUsuarioActual()` ni se bindean los
  listeners de recorte/zoom/elegir imagen; para admin el comportamiento es el mismo que antes.
  Ver capability renombrada `foto-perfil-solo-admin` (antes `menu-perfil-solo-admin`) y
  `design.md` actualizado. Verificado completado: `compilar_y_previsualizar` exitoso.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear/actualizar `playwright/specs/perfil_usuario_tickets.spec.js` cubriendo: título
  "Perfil" y breadcrumb "Inicio > Perfil" visibles al abrir el formulario; panel "Datos del
  usuario" visible con los 4 campos cargados con datos reales (no vacíos/hardcodeados) del
  usuario logueado de prueba; sección "Foto de perfil" visible para un usuario admin y ausente
  para uno no-admin (ambos ven igual el título, breadcrumb y panel de datos).
  **Resultado:** agregados 3 `describe` nuevos (título+breadcrumb, panel de datos, foto-perfil-
  solo-admin) a `playwright/specs/perfil_usuario_tickets.spec.js`, mockeando
  `PROC_GET_DATOS_PERFIL_USUARIO` igual que el resto de la suite. Corridos solo los tests
  nuevos/modificados (`-g`, no la suite completa, confirmado por el desarrollador): 6/6 pasando.
  En el camino se corrigieron 2 issues reales detectados por la corrida:
  1) el control "Titulo JK3" (COD_TIPO_CONTROL=39) no renderiza `id="TITULO_PERFIL"` en el DOM —
     el spec usa el selector `[data-nombre_control="Titulo JK3 - #TITULO_PERFIL"]`.
  2) `credenciales.default` (BAUTISTAR) pasó a tener `ES_ADMIN=1` en la base real — el caso
     no-admin del spec usa `PRUEBASTICKET` (`ES_ADMIN=0`, confirmado con `query_database`)
     explícitamente en vez de las credenciales default.

## 7. Verificación manual

- [x] 7.1 Revisión visual del layout final (posición de título y panel) contra el mockup de
  `proposal.md`/`design.md`, con confirmación del desarrollador (captura o descripción explícita).
  **Resultado:** desarrollador confirmó explícitamente ("no es nada ya esta todo... funciona
  todo") tras probar en vivo el error transitorio de `PROC_GET_DATOS_PERFIL_USUARIO` (cache
  stale del lado del cliente antes de que surtiera efecto el fix del webservice) — título,
  breadcrumb, panel de datos y restricción de "Foto de perfil" por admin, todo funcionando.
