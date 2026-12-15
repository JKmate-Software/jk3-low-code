## Context

`abm/detalleTicket` (170421168) y `abm/detalleTicketInterno` (170421176) comparten exactamente la
misma función `cargarInformacionTicket(datos)` en su respectivo `FORM_SCRIPTS.js`, alimentada por
`PROC_GET_INFO_TICKET_PORTAL(P_COD_RECLAMO)`. Ese procedure hoy retorna `TITULO_TICKET` (asunto) y
`COD_CLIENTE_TICKET` (de `RECLAMOS.COD_CLIENTE`), pero no el nombre de la empresa/cliente.

`RECLAMOS.COD_CLIENTE` referencia `CLIENTES.COD_CLIENTE`, y en este sistema de tickets cruzado a
instancias, `CLIENTES.NOMBRE` para esos registros ya contiene el nombre de la empresa/cliente (ej.
`COD_CLIENTE 502188` → `NOMBRE "CREAR SPA"`). No existe relación directa entre `RECLAMOS` y la tabla
`EMPRESAS` que usa `ASIGNACION_JK3`/la grilla de `misTareas` (esa es para tareas de desarrollador, un
dominio distinto) — por eso la tarea pide "reusar la misma fuente de dato" en el sentido de
"mostrar el nombre de empresa con el mismo criterio visual/funcional", no literalmente el mismo JOIN.

## Goals / Non-Goals

**Goals:**
- Mismo cambio de JS en ambos formularios para el título (comparten estructura idéntica).
- Un único campo nuevo de salida en `PROC_GET_INFO_TICKET_PORTAL` (nombre de empresa/cliente),
  consumido condicionalmente según el formulario.

**Non-Goals:**
- No se unifica `CLIENTES` con `EMPRESAS` ni se cambia el modelo de datos de tareas (`ASIGNACION_JK3`).
- No se toca el badge de texto no-badge (`#estado-ticket`, `#prioridad-ticket`, el panel de
  información), solo los controles de badge debajo del título.

## Decisions

- **Fuente del nombre de empresa**: agregar `NOMBRE_EMPRESA_CLIENTE` (o nombre equivalente, ver
  `firebird-conventions`) a `PROC_GET_INFO_TICKET_PORTAL`, vía `LEFT JOIN CLIENTES C ON
  C.COD_CLIENTE = R.COD_CLIENTE`, seleccionando `C.NOMBRE`. Alternativa descartada: crear un segundo
  webservice solo para esto — innecesario, ya se llama a este procedure en `recargarInfoTicket()` en
  ambos formularios, agregar un campo evita un round-trip extra.
- **Dónde formatear el título**: en `cargarInformacionTicket(datos)`, línea que hoy hace
  `$('[data-nombre_control="Titulo JK3 - #titulo-detalle-ticket"] > div').text(datos.TITULO_TICKET ||
  "Ticket #T-" + codReclamo)` — cambia a construir siempre `"#T-" + codReclamo + " - " +
  (datos.TITULO_TICKET || "")` (con guion separador, confirmado por el desarrollador al revisar el
  resultado sobre un ticket real — se lee mejor que solo un espacio).
- **Línea de empresa solo en la vista interna**: se agrega un control `HTMLBOX` (no `STATIC` — ese
  tipo renderiza como label+input, no como texto simple, y no es lo que se pidió) únicamente en
  `170421176-detalleTicketInterno`, debajo de `titulo-detalle-ticket`, con
  `TEXTO: '<p class="text-secondary ml-1 d-flex align-items-center gap-2 mb-0"><span
  id="empresa-ticket-desc"></span><span id="contacto-ticket-desc" class="d-flex align-items-center
  gap-1"></span></p>'`. El JS de `cargarInformacionTicket` hace `.text(datos.NOMBRE_CLIENTE_TICKET)`
  sobre `#empresa-ticket-desc` y muestra/oculta el `<p>` contenedor completo según haya o no cliente
  asociado — no debe mostrarse vacío. Al lado del nombre de empresa (pedido explícito del
  desarrollador tras ver `PROC_GET_INFO_TICKET_PORTAL` devolver también `CONTACTO`) se agrega un
  ícono `icon-circle-user-round fs-5` (sin background, solo un poco más grande que el tamaño base,
  pedido explícito) + el texto de `datos.CONTACTO` en `#contacto-ticket-desc`, solo si `CONTACTO` no
  es vacío. Entre el nombre de empresa y el contacto hay un separador `-` (`#separador-empresa-
  contacto`) que solo se muestra (`removeClass("d-none")`) cuando ambos datos están presentes; si
  falta cualquiera de los dos, el separador queda oculto (`d-none`). En `170421168-detalleTicket` no
  se crea ningún control equivalente.
- **Eliminación de badges**: se eliminan los controles `nro-ticket-badge`, `estado-ticket-badge`,
  `prioridad-ticket-badge` en ambos formularios vía `eliminar_control`, y se limpian las líneas
  correspondientes en `cargarInformacionTicket` (`aplicarBadgeEstado("#estado-ticket-badge", ...)`,
  `aplicarBadgePrioridad("#prioridad-ticket-badge", ...)`, `$("#nro-ticket-badge").text(...)`) ya que
  quedarían apuntando a controles inexistentes.

## Risks / Trade-offs

- [Modificar un SP ya usado en dos formularios] → Antes de tocar `PROC_GET_INFO_TICKET_PORTAL`,
  correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_INFO_TICKET_PORTAL')` para listar otros
  consumidores — agregar una columna de salida es riesgo BAJO (no se quita ni renombra nada), pero
  igual hay que confirmar que ningún otro consumidor use `SELECT *` de forma frágil.
- [Naming del nuevo campo] → Consultar `firebird-conventions` antes de nombrar la columna de salida
  del procedure, para seguir la convención de naming de SPs del proyecto.
