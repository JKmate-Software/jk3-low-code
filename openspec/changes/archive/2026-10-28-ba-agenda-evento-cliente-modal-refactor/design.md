## Context

Ver `proposal.md` - Why. El dato de cliente que necesita `#txtClienteTicket` no existe hoy en el
`RETURNS` de `PROC_GET_EVTOS_X_USUARIO` ni `PROC_GET_EVTOS_X_CLIENTE` -- solo viajan `COD_RECLAMO`.
`FORM_SCRIPTS.js` (`eventos/170421186-FORM_SCRIPTS.js`) concentra todo en el closure de
`iniciarAgendaEventoTickets()`; antes de tocarlo para el fix conviene separar responsabilidades para
no introducir una regresión en `pintar-eventos-cliente-ticket` o `jerarquia-visual-contenido-evento`
(specs ya archivadas, sin cambios de requisitos en este change).

## Goals / Non-Goals

**Goals:**
- Resolver el nombre/razón social del cliente en los SPs que alimentan el calendario, sin duplicar
  lógica de join entre varios SPs.
- Reorganizar `FORM_SCRIPTS.js` en secciones/funciones con responsabilidad única, manteniendo todo
  en el mismo archivo (el evento de formulario es un único JS, no hay mecanismo de módulos en JK3).
- Eliminar la duplicación de payload entre `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` y unificar el
  patrón de sincronización por contador en una utilidad reusable.

**Non-Goals:**
- No se cambia la UI del modal ni del calendario (layout, colores, textos) más allá de poblar
  `#txtClienteTicket`.
- No se tocan otros formularios que puedan compartir `PROC_GET_EVTOS_X_USUARIO`/
  `PROC_GET_EVTOS_X_CLIENTE` -- ver paso de impacto con `JKMT_DONDE_SE_USA` en tasks.md.
- No se migra el archivo a módulos ES/build step -- JK3 sirve el evento como un único archivo JS.

## Decisions

### Dónde resolver el nombre de cliente: en los SPs, no en el JS

Agregar la columna de cliente al `RETURNS` de `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE`
y `PROC_GET_EVTOS_X_USU_CLIENTE` (si aplica), vía join a `RECLAMOS`/`CLIENTES` por `COD_RECLAMO`, en
vez de resolver el nombre del cliente con una llamada adicional desde `FORM_SCRIPTS.js` por cada
evento pintado.

- **Alternativa descartada**: resolver el cliente en el JS con un webservice adicional por evento
  (p. ej. reusar el mismo mecanismo de `cargarContactoTicket()`). Se descarta porque el calendario
  puede pintar decenas de eventos por vista y dispararía N llamadas adicionales; además viola la
  convención de "llamadas en bloque" (`jk3-javascript-conventions`) si se intentara in-loop.
- El join va en los SPs existentes (prefijo `PROC_GET_` ya correcto, sin necesidad de SPs nuevos) --
  el script de `ALTER PROCEDURE` se deja en `db-scripts/agendaEventoTickets/pendientes/` por la regla
  de seguridad de datos del repo.
- Nombre de columna nueva: `NOMBRE_CLIENTE` (o el nombre real de la columna ya usada en
  `RECLAMOS`/`CLIENTES` para razón social, a confirmar contra el DDL real de esas tablas antes de
  escribir el script -- ver tasks.md). Mantener consistencia con el nombre que ya usa `mapearEventos()`
  para los demás campos (`CLIENTE_RECLAMO` en `extendedProps`, visible en la spec nueva).

### Alcance de la refactorización de `FORM_SCRIPTS.js`

Separar por responsabilidad dentro del mismo archivo (no hay soporte de módulos/import en el JS de
eventos JK3), usando funciones camelCase ya declaradas en `SCRIPT` como lo exige la convención:
- Inicialización de FullCalendar (opciones, `eventRender`, fuentes de eventos).
- Lógica del modal de evento: abrir/cerrar, `mostrarOrigenEvento()`, guardar (`#btnGuardarEvento`).
- Capa de acceso a webservices: una función por operación (`obtenerEventos()`,
  `grabarEvento()`/`modificarEvento()` unificadas donde el payload sea casi idéntico).
- Manejo de agendas/asistentes (`#panelAgendas` y relacionados).
- Utilidad única para el patrón de sincronización por contador (reemplaza las dos implementaciones de
  `_origenesPendientes`/`marcarOrigenResuelto`/`combinarYEnviar`).

- **Alternativa descartada**: dejar el refactor para un change separado posterior al fix. Se descarta
  porque el bug ya requiere tocar `mapearEventos()` y `mostrarOrigenEvento()`, que son parte directa
  de lo que hay que reorganizar; hacerlo en el mismo change evita tocar el archivo dos veces y reduce
  el riesgo de reintroducir el mismo acoplamiento.

## Risks / Trade-offs

- [Riesgo] Agregar una columna a `PROC_GET_EVTOS_X_USUARIO`/`PROC_GET_EVTOS_X_CLIENTE` es un cambio
  de contrato de salida (columna nueva) → riesgo BAJO según la matriz de `JKMT_DONDE_SE_USA`
  (agregar campo de resultado), pero igual hay que correr `JKMT_DONDE_SE_USA` contra ambos
  procedures para confirmar consumidores existentes antes de aplicar el script (ver tasks.md).
- [Riesgo] El refactor de `FORM_SCRIPTS.js` toca funciones que ya tienen comportamiento
  visual/documentado en comentarios (`pintar-eventos-cliente-ticket`,
  `jerarquia-visual-contenido-evento`) → Mitigación: preservar el comportamiento exacto (no el
  comentario si el refactor lo mueve de lugar) y validar manualmente contra los escenarios de esas
  specs antes de dar el change por terminado, como exige el criterio de aceptación de la tarea.
- [Riesgo] Unificar `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` en un único payload puede ocultar una
  diferencia real entre alta y edición que hoy esté implícita en la duplicación → Mitigación:
  diffear los dos payloads actuales campo por campo antes de unificarlos; si hay una diferencia real
  (no solo accidental), mantenerla explícita en la función unificada en vez de forzar un único path.

## Open Questions

- Nombre exacto de la columna de razón social/nombre en `RECLAMOS`/`CLIENTES` (para nombrar la
  columna nueva de forma consistente) -- se resuelve en tasks.md consultando el DDL real antes de
  escribir el script SQL, no cambia el alcance ni los requisitos de la spec.
