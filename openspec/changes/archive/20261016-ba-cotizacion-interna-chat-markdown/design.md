## Context

Ver `proposal.md` - Why. Resumen técnico del estado actual, todo en
`JK3-ADA/Forms/170421176-detalleTicketInterno/`:

- `enviarCotizacionInterna()` (evento `FORM_SCRIPTS`) invoca `PROC_INS_MEN_TICKET_PORTAL` con
  `P_ES_INTERNO: 1`, `P_COD_USUARIO_DESTINO`, `P_PEDIDO_NORMALIZADO` y `P_MENSAJE` (el texto
  autogenerado de horas/valor hora/usuario destino). Este mismo SP es invocado también para
  mensajes internos comunes (sin cotización) desde `abm/detalleTicket` y `abm/detalleTicketInterno`
  (confirmado con `JKMT_DONDE_SE_USA`).
- El server-side de `PROC_INS_MEN_TICKET_PORTAL` es hoy el que arma, a partir de esos parámetros,
  los dos hitos (`TIPO_HITO = 'ASIGNACION'` con `ES_HITO_SISTEMA = 1` para la descripción libre +
  `TIPO_HITO = 'MENSAJE'` para el texto autogenerado) — el código fuente de ese SP no está
  disponible en este checkout (BD, no archivo), así que su cambio se especifica funcionalmente
  acá y se implementa directo en la BD.
- `construirElementosHito(hito)` (evento `FORM_SCRIPTS`) arma 1 o 2 elementos de UI por fila de
  `PROC_GET_HITOS_TICKET_PORTAL` según `TIPO_HITO`. `construirMensaje(hito)` decide la paleta de
  color vía `esMensajePropio`/`esMensajeInterno`.
- El proyecto prohíbe cargar librerías externas vía CDN (`jk3-javascript-conventions`), así que
  el render de Markdown no puede resolverse con una lib de terceros cargada por `<script src=
  cdn...>`.

## Goals / Non-Goals

**Goals:**
- Unificar el insert de cotización interna en un único hito, marcado y pintado distinto, sin
  romper el flujo de mensaje interno común que comparte el mismo SP.
- Soportar un subconjunto chico y predecible de Markdown (negrita, listas, encabezados,
  separador) sin dependencias externas.

**Non-Goals:**
- Soportar la especificación completa de CommonMark (tablas, links, imágenes, código) - solo lo
  que necesita el texto de cotización interna (encabezado, texto libre, separador, pares
  clave/valor).
- Tocar el flujo de carga de la cotización en sí (campos del modal, cálculo de horas) - ver
  "Fuera de alcance" en `proposal.md`.

## Decisions

### Decisión 1: cómo distingue el SP "cotización interna" de "mensaje interno común"
`PROC_INS_MEN_TICKET_PORTAL` ya recibe `P_ES_INTERNO` y `P_COD_USUARIO_DESTINO`/
`P_PEDIDO_NORMALIZADO`. Un mensaje interno común enviado desde el chat general nunca completa
`P_COD_USUARIO_DESTINO` (no hay a quién reasignar). Se usa `P_COD_USUARIO_DESTINO IS NOT NULL`
como condición para activar la rama "cotización interna" dentro del SP (misma firma, solo lógica
interna) — **riesgo MEDIO** según la tabla de `jkmate-propose` (cambia lógica interna, misma
firma), evita agregar un parámetro nuevo (que sería riesgo ALTO) y no rompe a los consumidores
existentes de `PROC_INS_MEN_TICKET_PORTAL` que nunca mandan `P_COD_USUARIO_DESTINO` para mensajes
comunes.
- Alternativa descartada: agregar un parámetro `P_ES_COTIZACION` explícito — más claro de leer,
  pero riesgo ALTO (agregar parámetro de entrada) y obliga a tocar los 3 call-sites que ya invocan
  este SP (`abm/detalleTicket` x2, `abm/detalleTicketInterno` x2) aunque sea con valor por
  defecto.

### Decisión 2: dónde se arma el texto Markdown final
El texto Markdown (`## Descripción` + descripción del usuario + datos de la cotización) se arma
dentro del SP (server-side), no en el JS cliente, porque el SP es el único lugar que hoy decide
unificar los 2 inserts en 1 — mantener la lógica de armado de texto en el mismo lugar que decide
la unificación evita duplicar la plantilla en dos capas (JS y SQL) que puedan desincronizarse.
`enviarCotizacionInterna()` sigue mandando `P_MENSAJE` solo como la descripción libre del usuario
(sin el texto autogenerado embebido) y el SP arma el resto.

### Decisión 3: campo distintivo en PROC_GET_HITOS_TICKET_PORTAL
Se agrega una columna de salida `ES_COTIZACION_INTERNA SMALLINT` (0/1, tipo flag booleano según
`firebird-conventions`) al resultado de `PROC_GET_HITOS_TICKET_PORTAL`, poblada a partir de un
nuevo campo persistido en la tabla de hitos (ver tasks.md) que el `PRV_*` de inserción setea en 1
solo para el hito unificado de cotización interna. Es un campo de salida nuevo (no se renombra ni
quita ninguno existente) — riesgo BAJO para los 3 consumidores detectados
(`abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/pruebaAdjuntos`).

### Decisión 4 (revisada durante la implementación): el render Markdown general ya existe
**Hallazgo durante `jkmate-apply`**: `construirMensaje(hito)` ya invoca `marked.parse(hito.TEXTO_HITO)`
(`eventos/170421176-FORM_SCRIPTS.js`, dentro del bloque que arma `bloqueMensaje`) para absolutamente
todos los hitos, y `cargarInformacionTicket` ya invoca `marked.parse(pedido)` para el preview de
`PEDIDO_NORMALIZADO`. `marked` es una librería ya disponible a nivel de la instancia (no la carga
este formulario vía `<script src=cdn...>`, por eso no viola `jk3-javascript-conventions` -- es
análoga a jQuery/Bootstrap, ya presentes globalmente). La premisa original de esta decisión ("no se
puede resolver sin librería externa porque está prohibido el CDN") era incorrecta: no hay que
escribir ningún parser propio (`renderizarMarkdownBasico` queda descartado) -- el soporte general de
negrita/listas/encabezados/separadores para el chat de hitos (capability
`detalle_ticket_interno/markdown-en-chat-hitos`) ya está resuelto por el `marked.parse` existente,
sin tocar código nuevo. Se mantiene como Non-Goal no ampliar el subconjunto soportado más allá de lo
que ya cubre `marked` (CommonMark completo, superset de lo que pedía el proposal original).
- Alternativa descartada (plan original de esta decisión, antes del hallazgo): escribir
  `renderizarMarkdownBasico(texto)` con reemplazos regex acotados - innecesario una vez confirmado
  que `marked` ya cubre el caso general.

### Decisión 5: paleta morada reutiliza el criterio existente de tono propio/ajeno
Se extiende `construirMensaje(hito)`: cuando `hito.ES_COTIZACION_INTERNA === 1`, la rama de
`estilosChat` usa la paleta morada (dos tonos, propio/ajeno) en vez de la paleta celeste/gris
existente, reutilizando la misma condición `esMensajePropio` ya calculada - no se introduce un
criterio de "propio/ajeno" distinto para cotización interna.

### Decisión 6: panel nuevo vs. filtrar el chat existente
El panel "Cotizaciones internas" se arma con un `crear_control` de contenedor nuevo debajo del
panel existente de "Presupuesto asociado", reutilizando `construirMensaje`/
`renderizarMarkdownBasico` para pintar cada hito filtrado por `ES_COTIZACION_INTERNA === 1` sobre
el mismo array ya devuelto por `PROC_GET_HITOS_TICKET_PORTAL` (sin una segunda consulta al
webservice) - evita una llamada de red adicional y mantiene una única fuente de datos para ambos
lugares (chat general + panel).

## Risks / Trade-offs

- [Cambiar la lógica interna de `PROC_INS_MEN_TICKET_PORTAL` sin agregar parámetro, usando
  `P_COD_USUARIO_DESTINO IS NOT NULL` como discriminador] → Mitigación: cubrir en `tasks.md` una
  verificación manual de que el flujo de mensaje interno común (sin cotización) sigue insertando
  igual que antes, antes de aplicar el script en producción.
- [El render de Markdown propio (regex) es más frágil que una librería madura ante texto con
  sintaxis ambigua o anidada] → Mitigación: el subconjunto soportado es chico y el texto de
  cotización interna lo genera el propio SP con una plantilla fija, no el usuario final libre -
  el único texto libre del usuario es la "descripción", que se trata como texto plano dentro del
  bloque (no se le exige sintaxis Markdown).
- [Falso positivo de `JKMT_DONDE_SE_USA` sobre `abm/pruebaAdjuntos`] → Mitigación: confirmar en
  `tasks.md` si ese proceso es un formulario de prueba real o un remanente, antes de asumir que
  necesita el mismo tratamiento.

## Migration Plan

1. Script SQL en `db-scripts/detalleTicketInterno/pendientes/` (columna nueva en tabla de hitos +
   modificación de `PRV_*`/`PROC_INS_MEN_TICKET_PORTAL` + modificación de
   `PROC_GET_HITOS_TICKET_PORTAL`), con confirmación explícita del desarrollador antes de
   aplicarlo (ver `tasks.md` y `CLAUDE.md` - Seguridad de datos).
2. Cambios de formulario (nuevo panel + reubicación del botón + JS de render) vía tools MCP +
   edición directa de `eventos/170421176-FORM_SCRIPTS.js`, seguido de `compilar_y_previsualizar`.
3. Sin rollback automático: si el script de BD ya se aplicó y se detecta un problema, se escribe
   un script de reversión nuevo en `pendientes/` (no se edita el ya aplicado) siguiendo el mismo
   protocolo de confirmación.

## Open Questions

- Nombre exacto de la columna nueva en la tabla de hitos y del campo de salida en
  `PROC_GET_HITOS_TICKET_PORTAL` (`ES_COTIZACION_INTERNA` es la propuesta, a confirmar contra el
  nombre real de la tabla al redactar el script SQL).
- Si `abm/pruebaAdjuntos` (detectado por `JKMT_DONDE_SE_USA`) es un formulario de prueba sin
  impacto real o necesita el mismo tratamiento - no cambia el enfoque ni las specs, solo si hace
  falta tocarlo también.
