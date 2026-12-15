## Context

`abm/detalleTicketInterno` (170421176) ya tiene su propia `cargarPresupuesto(datos)` en
`170421176-FORM_SCRIPTS.js` (línea ~428), independiente de la de `abm/detalleTicket` (170421168,
línea ~127): hoy solo renderiza la tarjeta en modo lectura (estado, importe, descarga de
comprobante), sin botones de acción. El permiso `estadoActual.puedePresupuestar` ya se resuelve en
`FORM_ONLOAD`/`FORM_SCRIPTS` vía `PROC_GET_USUARIOS_PRESUPUESTAN` (capability
`permiso-presupuestar-usuario`) y hoy solo gatea el botón "Asociar presupuesto"
(`actualizarEstadoPanelPresupuesto`). El modal `#modal-confirmar-presu` y su control de confirmación
(`CONTROL_FORM_17042343` + evento `170421168-17042343-CONTROL_FORM_17042343_CLICK.js`) solo existen
hoy en `detalleTicket`; `detalleTicketInterno` no tiene ningún modal ni control de confirmación de
presupuesto. Ver `proposal.md` - Why / Impact.

## Goals / Non-Goals

**Goals:**
- Replicar en `detalleTicketInterno` el mismo markup/estilos/modal que ya usa `detalleTicket` para
  aprobar/rechazar presupuesto, reutilizando sus mismos webservices.
- Reusar `estadoActual.puedePresupuestar` (ya resuelto) como gate adicional, sin tocar cómo se
  calcula.

**Non-Goals:**
- No se unifica `cargarPresupuesto` entre ambos formularios en una función compartida — cada
  formulario mantiene su propia copia (ya es así hoy), solo se amplía la de `detalleTicketInterno`.
- No se cambia el criterio de negocio de quién puede aprobar/rechazar (`PUEDE_APROBAR`/
  `PUEDE_RECHAZAR` siguen viniendo tal cual de `PROC_GET_PRES_TICKET_PORTAL`).
- No se linkea ningún webservice de forma automática — ver Decisión sobre dependencias faltantes.

## Decisions

### Replicar el modal como control nuevo en detalleTicketInterno, no reutilizar el de detalleTicket
Cada formulario Low-Code es una instancia independiente (`form.json`/`form.html` propios); un
control definido en 170421168 no es accesible desde 170421176. Se crea un control modal nuevo en
170421176 (vía `crear_control`, tipo MODAL, mismo markup/clases que `#modal-confirmar-presu` de
170421168) y un control de confirmación análogo a `CONTROL_FORM_17042343` con su propio evento de
click (vía `crear_evento_control`). Alternativa descartada: intentar que ambos formularios
compartan un control — no es técnicamente posible en este IDE (cada control pertenece a un
`COD_PROCESO_SISTEMA` puntual).

### Extender `cargarPresupuesto` existente de detalleTicketInterno, no copiar la de detalleTicket entera
`detalleTicketInterno` ya tiene su propia `cargarPresupuesto` con un layout de tarjeta ligeramente
distinto al de `detalleTicket` (sin el `colorClass` en el título superior igual, con texto de ayuda
distinto). Se extiende esa función agregando el bloque `btnAprobar`/`btnRechazar` (idéntico al de
`detalleTicket`) condicionado también por `estadoActual.puedePresupuestar`, en vez de pisar la
función con la versión de `detalleTicket` — así no se pierde el layout ya vigente del formulario
interno. Se agregan `abrirConfirmacionPresupuesto`, `aprobarPresupuesto`, `rechazarPresupuesto` como
funciones nuevas (réplica 1:1 de las de `detalleTicket`, mismos nombres y mismos webservices,
cambiando solo lo necesario para referenciar los IDs de los controles nuevos de este formulario).

### Gate por permiso en el momento del render, reusando `estadoActual.puedePresupuestar`
El condicional de permiso se evalúa dentro de `cargarPresupuesto` al armar `btnAprobar`/
`btnRechazar` (`pres.PUEDE_APROBAR === 1 && estadoActual.puedePresupuestar === true`), igual patrón
que ya usa `actualizarEstadoPanelPresupuesto` para "Asociar presupuesto". Alternativa descartada:
ocultar los botones por CSS después de renderizarlos — se descarta porque `actualizarEstadoPanelPresupuesto`
ya dejó documentado (comentario `ba-compactar-paneles-vacios`) que el toggle por clases Bootstrap de
este formulario es frágil; es más simple no renderizar el botón si no corresponde.

### Hallazgo durante implementación: PROC_APR/RECH_PRES_TICKET_PORTAL sí necesitaron un cambio de BD
El supuesto original ("Base de datos: sin cambios de esquema... reutilizados tal cual de
detalleTicket, sin modificar su firma ni su lógica") resultó falso: ambos procedures validan con un
`SELECT FIRST 1 1 FROM CLIENTES_USUARIOS ...` que `P_COD_USUARIO_APROBO`/`P_COD_USUARIO_RECHAZO` esté
asociado como usuario del cliente del ticket — lógica pensada para el portal de clientes. Un usuario
interno (`USUARIOS.PUEDE_PRESUPUESTAR = 1`) nunca figura en `CLIENTES_USUARIOS`, así que el flujo
fallaba siempre con `ERROR_MSG = 'El usuario no esta asociado al cliente del ticket.'` al probarlo
manualmente contra la instancia real. Se agregó un fallback a ambos procedures (sin tocar su firma):
si el usuario no está asociado como cliente, se lo acepta igual si es un usuario interno habilitado
(`USUARIOS.PUEDE_PRESUPUESTAR = 1` y sin `FECHA_BAJA` vigente) — mismo criterio que ya usa
`PROC_GET_USUARIOS_PRESUPUESTAN`. Script aplicado (confirmación explícita del desarrollador) en
`db-scripts/detalleTicketInterno/aplicados/20261102-permitir-usuario-interno-aprobar-rechazar-presupuesto.sql`.

### Dependencias faltantes: no linkear automáticamente
`PROC_APR_PRES_TICKET_PORTAL` (`COD_METODO_WEBSERVICE` 1704211) y `PROC_RECH_PRES_TICKET_PORTAL`
(`COD_METODO_WEBSERVICE` 1704210) ya existen en el catálogo del IDE JK3 (reutilizados de
`detalleTicket`) pero no están en `dependencias/dependencias.json` de `detalleTicketInterno`. Por
regla del repo (`CLAUDE.md` — "Dependencias faltantes"), el linkeo (`linkear_webservice_formulario`)
se hace recién en la fase de apply, mostrando antes una tabla con ambos webservices y pidiendo
confirmación explícita al desarrollador — no se asume en esta propuesta.

### Hallazgo durante implementación: condición de carrera entre recargarPresupuesto() y el chequeo de permiso
`FORM_ONLOAD` dispara `recargarPresupuesto()` en paralelo a `recargarInfoTicket()`, pero el chequeo
de `estadoActual.puedePresupuestar` (`PROC_GET_USUARIOS_PRESUPUESTAN`) solo se dispara DESPUÉS de que
`recargarInfoTicket()` resuelve y llama a `cargarInformacionTicket()` -- es decir, depende de un
webservice previo, mientras que `recargarPresupuesto()` es un solo round-trip directo. En la práctica
esto significa que `cargarPresupuesto()` casi siempre renderiza la tarjeta ANTES de que el permiso
real esté resuelto, usando el valor por defecto `estadoActual.puedePresupuestar = true` -- y como los
botones `btnAprobar`/`btnRechazar` quedan "horneados" en el HTML generado una sola vez, nunca se
volvían a ocultar para un usuario sin permiso (a diferencia de "Asociar presupuesto", que se
re-evalúa en cada llamada a `actualizarEstadoPanelPresupuesto()` porque solo alterna una clase CSS
sobre un botón ya existente en el HTML estático). Confirmado de forma reproducible con el test
Playwright de la tarea 4.4 antes del fix (fallaba de forma intermitente/consistente según el orden
real de resolución de los dos webservices).

Fix: `cargarPresupuesto(datos)` cachea el array crudo en `estadoActual.ultimoPresupuestoRaw`: cuando
el callback de `PROC_GET_USUARIOS_PRESUPUESTAN` resuelve el permiso real, si ya hay datos cacheados
vuelve a llamar a `cargarPresupuesto(estadoActual.ultimoPresupuestoRaw)` para re-renderizar la
tarjeta con el valor correcto (si todavía no llegaron datos de presupuesto, no hace falta
re-renderizar nada -- `cargarPresupuesto` va a usar el valor ya resuelto cuando llegue).

## Risks / Trade-offs

- **[Riesgo] Desincronización futura entre las dos copias de `cargarPresupuesto`/
  `aprobarPresupuesto`/`rechazarPresupuesto`** (una en cada formulario) si mañana cambia la lógica de
  negocio en un formulario y no en el otro → Mitigación: ambas funciones citan explícitamente a su
  par en el comentario de cabecera (ver tarea de tasks.md), para que un cambio futuro en una salte a
  la vista de revisar la otra.
- **[Riesgo] Confundir el ID de control nuevo con uno ya usado en detalleTicket** (ambos formularios
  tienen numeración de control independiente, pero visualmente similar) → Mitigación: tasks.md pide
  confirmar el `COD_PROCESO_SISTEMA_CONTROL` real que asigna `crear_control` en 170421176 antes de
  escribir el evento de click, en vez de asumir que coincide con el de 170421168.
