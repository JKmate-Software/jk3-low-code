## 1. Scripts de BD (marcado grupal + ampliación de PROC_LIST_NOTIF_MSJ_TICKET)

- [x] 1.1 Escribir y aplicar el script del stored procedure nuevo `PROC_MARCAR_GRUPO_NOTIF_TICKET`
      (parámetro `P_COD_NOTIF_MENSAJE_TICKET BLOB SUB_TYPE 1`, contrato
      `RESULTADO`/`MENSAJE_ERROR`, valida cada token del CSV como entero existente antes de marcar,
      ver `design.md` -- Decisions) en `db-scripts/notificaciones-mensaje-ticket/`.
- [x] 1.2 Escribir y aplicar el script que modifica `PROC_LIST_NOTIF_MSJ_TICKET` de forma
      retrocompatible: parámetro `P_INCLUIR_VISTAS SMALLINT DEFAULT 0` (tope `FIRST 100` solo en la
      rama `P_INCLUIR_VISTAS = 1`); columnas de salida `VISTA`, `TITULO_TICKET` (join contra
      `RECLAMOS`), `COLOR_REMITENTE` (`USUARIOS.COLOR_PERFIL_JK`); `NOMBRE_REMITENTE`/
      `COLOR_REMITENTE` resueltos según `USUARIOS.DE_CREAR` (nombre completo + color de perfil para
      usuario interno, nombre del cliente del mensaje -- `MENSAJES_CLIENTES.COD_CLIENTE ->
      CLIENTES.NOMBRE` -- para cuentas de portal), ver `design.md` -- Decisions.

## 2. Alta y linkeo de webservices

- [x] 2.1 Dar de alta el webservice `PROC_MARCAR_GRUPO_NOTIF_TICKET` con
      `crear_webservice_desde_procedure`, linkeado al formulario `abm/notificaciones`. Actualizar la
      cabecera y parámetros del webservice `PROC_LIST_NOTIF_MSJ_TICKET` para que su SSQL incluya
      `@P_INCLUIR_VISTAS`.
- [x] 2.2 Linkear al formulario los dos webservices ya existentes con `linkear_webservice_formulario`:
      `PROC_LIST_NOTIF_MSJ_TICKET` y `PROC_MARCAR_VISTA_NOTIF_TICKET`, y verificar con
      `listar_webservices_del_formulario` que los tres aparecen linkeados.
- [x] 2.3 Declarar los tres webservices en
      `JK3-ADA/Forms/170771189-notificaciones/dependencias/dependencias.json` (confirmado con el
      desarrollador).
- [x] 2.4 Actualizar los consumidores existentes de `PROC_LIST_NOTIF_MSJ_TICKET` para que sigan
      mandando los 3 parámetros que el webservice requiere (`P_INCLUIR_VISTAS: 0`,
      `P_COD_CLIENTE: ... || 0` en vez de `null` u omitida): `plantilla.js` de "Portal de Tickets"
      (`armarParametrosDestinoNotifCampana()`) y
      `170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js`
      (`notifArmarParametrosDestino()`), ambos recompilados/verificados.

## 3. Estructura de la grilla (`abm/notificaciones`)

- [x] 3.1 Crear la grilla `SELGRID` `GRID_NOTIFICACIONES` (clase `tabla-reducida`, col-md-12) con 5
      columnas: flechita (sin título, `_HTML_FLECHA`), Notificacion (`_HTML_TEXTO_NOTIF`), Ticket
      (`_HTML_TICKET`), Fecha (`FECHA_HORA_TEXTO`), Visto (`_HTML_MARCAR_GRUPO`). Verificado con
      `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html`.
- [x] 3.2 Armar el detalle expandible de cada fila agrupada como HTML inyectado dentro de la celda
      de "Notificacion" (patrón `[MARCADOR]` + `.replace()`), togglado por la flechita de la columna
      1 -- expande el alto real de la fila sin ventana flotante ni Child Row API de DataTables (ver
      `design.md`).
- [x] 3.3 Aplicar `RESPONSIVE` (`col-md-12` en la grilla) sin estilos en línea ni anchos fijos.

## 4. Eventos del formulario

- [x] 4.1 Con `crear_evento_formulario` (`FORM_onLoad`), invocar `PROC_LIST_NOTIF_MSJ_TICKET` con
      `P_COD_USUARIO`/`P_COD_CLIENTE` de `_usuario` y `P_INCLUIR_VISTAS = 1`, agrupar por
      `COD_RECLAMO` + `TIPO_NOTIF`, armar el texto compuesto por tipo (con link al ticket), el
      detalle expandible y volcar el resultado a la grilla con `FuncionesGrillas.llenarGrilla`.
      Verificado con datos reales (grupos de 3/4/45 notificaciones, tipos 1/2/3/4).
- [x] 4.2 Con `crear_evento_control` (`onPintarCelda` sobre el control de la grilla -- no
      `crear_evento_columna_grilla`, ver `design.md`), pintar gris las filas no vistas y dejar blanco
      el resto, vía `FuncionesGrillas.pintarFila`. Verificado visualmente.
- [x] 4.3 Implementar el botón de marcado individual dentro del detalle expandible
      (`WebserviceJKMT.Ejecutar` sobre `PROC_MARCAR_VISTA_NOTIF_TICKET`, un solo
      `COD_NOTIF_MENSAJE_TICKET` por click, delegado por jQuery ya que el contenido es HTML inyectado
      y no un control de plataforma) y verificar que marcar una notificación del grupo no afecta a
      las demás del mismo grupo.
- [x] 4.4 Implementar el evento de la columna "Visto" (`WebserviceJKMT.Ejecutar` sobre
      `PROC_MARCAR_GRUPO_NOTIF_TICKET`, enviando todos los `COD_NOTIF_MENSAJE_TICKET` del grupo en
      una sola llamada BLOB -- nunca en loop) y verificar que las notificaciones del grupo quedan
      marcadas como vistas en una sola invocación de webservice.
- [x] 4.5 Compilar con `compilar_y_previsualizar`, confirmar `exitoso: true`, y releer
      `form.json`/`form.html`/`eventos.json` en frío para confirmar que todos los cambios de esta
      sección quedaron persistidos.

## 5. Botón "Ver todas las notificaciones" (plantilla Portal de Tickets)

- [x] 5.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html`, reemplazar el botón placeholder
      "Ver todas las notificaciones" por un link (`<a href="/abm/notificaciones">`) -- sin JS, ruta
      fija. Verificado manualmente con el desarrollador que el click navega al formulario nuevo.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/notificaciones.spec.js` cubriendo: la grilla trae notificaciones
      vistas y no vistas (Requirement "La grilla trae todas las notificaciones del usuario/cliente
      actual, vistas y no vistas, con tope de 100"), el agrupamiento por ticket+tipo con y sin
      combinar tipos distintos, el texto compuesto por tipo con link al ticket, la columna "Ticket"
      con el título, la flechita/detalle expandible solo en filas agrupadas (con scroll de 5 ítems a
      partir de 6), y el pintado gris/blanco según estado visto. Corrido con confirmación explícita
      del desarrollador (`npm test -- specs/notificaciones.spec.js`, acotado a este spec) --
      **14/14 passed**.
- [x] 6.2 Sumar al mismo spec los casos de marcado individual y grupal
      (`notificaciones/marcado-visto-individual-y-grupal`): marcar una notificación del detalle no
      afecta al resto del grupo, marcar la columna "Visto" marca todas las del grupo en una sola
      llamada, y el tilde no se muestra para filas/ítems ya vistos. Incluido en los 14/14 de 6.1.
      **Bug encontrado y corregido en el spec** (no en el código del formulario): varios tests
      registraban `capturarLlamadas` (captura de parámetros vía `page.route`) ANTES del
      `mockearWebservice` del mismo método -- Playwright invoca los handlers de `page.route` en
      orden inverso al de registro, así que el mock (registrado después) corría primero, hacía
      `fulfill()` y la captura (registrada antes) nunca llegaba a ejecutarse. Fix: `capturarLlamadas`
      usa `route.fallback()` (no `route.continue()`) y se registra siempre DESPUÉS del
      `mockearWebservice` del mismo método.
- [x] 6.3 Actualizar el spec de Playwright de la plantilla "Portal de Tickets"
      (`playwright/specs/portal-de-tickets-campana-dropdown.spec.js`) para cubrir que "Ver todas las
      notificaciones" es un link directo a `abm/notificaciones` (reemplaza el test del placeholder)
      (`portal_de_tickets/campana-notificaciones` -- Requirement modificado). Corrido con
      confirmación explícita del desarrollador (`npm test -- specs/portal-de-tickets-campana-dropdown.spec.js`,
      acotado a este spec) -- **6/6 passed**.

## 7. Verificación manual

- [x] 7.1 Confirmado visualmente por el desarrollador (sesión real, capturas y pruebas en vivo): el
      contraste de gris entre filas vistas/no vistas, el texto compuesto por tipo, el link al
      ticket, el detalle expandible con scroll de 5 ítems, el avatar con color de perfil + iniciales,
      y el nombre del remitente (usuario interno vs. cliente real) en `abm/notificaciones`.
