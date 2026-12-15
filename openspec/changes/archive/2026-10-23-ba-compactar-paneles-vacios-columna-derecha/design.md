## Context

Ambos formularios (`170421176-detalleTicketInterno` y `170421168-detalleTicket`) renderizan toda la
columna derecha dentro de un único control `HTMLBOX` (`CONTROL_FORM_1704235` en cada formulario),
con el markup fijo de cada panel (header + body) ya escrito en el `TEXTO` del control y el contenido
dinámico inyectado por jQuery en runtime (`#contenedor-presupuesto`, `#contenedor-cotizaciones-internas`,
`#agenda-lista`). No hay un control de header/body por panel: hoy header y borde superior
(`border-bottom` en el header) son parte del HTML estático de `CONTROL_FORM_1704235`, siempre
presentes.

Ver `proposal.md` para la motivación. Ver `specs/detalle_ticket_interno/compactacion-paneles-columna-derecha/spec.md`
y `specs/detalle_ticket/compactacion-paneles-columna-derecha/spec.md` para el comportamiento
esperado por panel.

## Goals / Non-Goals

**Goals:**
- Un único criterio JS reutilizable (función `aplicarEstadoPanelColumnaDerecha` o equivalente) que
  cada función de renderizado de panel invoca después de poblar su contenedor, en vez de repetir la
  lógica de header/borde en cada `renderizarX()`.
- Minimizar el HTML estático que hay que tocar en `CONTROL_FORM_1704235` de cada formulario: solo
  agregar el icono fijo de cada header y, si falta, un `<span>` de mensaje "sin información" en el
  header (oculto por defecto).

**Non-Goals:**
- No se toca la lógica de qué datos trae cada panel (`PROC_GET_HITOS_TICKET_PORTAL`, selects de
  presupuesto/agenda) — solo el criterio visual aplicado después de que los datos ya están
  disponibles en el cliente.
- No se unifica el HTML de `CONTROL_FORM_1704235` entre ambos formularios en un control compartido
  — siguen siendo dos `HTMLBOX` independientes, cada uno en su propio formulario.

## Decisions

- **Helper JS compartido por formulario, no control nuevo**: se agrega una función `SCRIPT`
  camelCase (ej. `aplicarEstadoPanelColumnaDerecha(idCard, hayContenidoReal, hayBotonVisible,
  textoSinInformacion)`) en el `SCRIPT` de cada formulario (no hay mecanismo de JS compartido entre
  formularios en JK3, cada uno tiene su propio `SCRIPT`). La función:
  - agrega/quita una clase CSS (ej. `.panel-sin-borde`) en el header del panel según corresponda,
  - muestra/oculta el `<span>` de "sin información" en el header,
  - muestra/oculta el contenedor de body cuando no hay contenido real ni botón.
  Alternativa descartada: resolver todo con CSS puro (`:has()`/selectores de vacío) — se descarta
  porque "hay botón visible" depende de un permiso resuelto en JS (`permiso-presupuestar-usuario`),
  no de un selector de DOM determinable solo por CSS.
- **El borde se maneja con una clase CSS, no removiendo el `border-bottom` inline**: se define
  `.panel-sin-borde .card-header-columna-derecha { border-bottom: none; }` (o equivalente) en el
  `<style>` ya existente en `CONTROL_FORM_1704235`, y el JS solo agrega/quita esa clase. Evita tener
  que reescribir el HTML del header en cada render.
- **Mensaje "sin información" por panel se pasa como parámetro**, no hardcodeado en el helper — cada
  panel tiene su propio texto ("Sin presupuesto", "Sin eventos agendados", etc.), ya definido en las
  specs de cada capability.

## Risks / Trade-offs

- [Duplicar el helper en ambos formularios, ya que JK3 no comparte `SCRIPT` entre formularios] →
  Mitigación: mantener el helper lo más chico posible (una función pura de 10-15 líneas) para que la
  duplicación entre `detalleTicketInterno` y `detalleTicket` sea barata de mantener en paralelo si
  cambia el criterio a futuro.
- [Agregar una clase/span nuevo al HTML estático de `CONTROL_FORM_1704235` puede chocar con estilos
  ya presentes de la Plantilla Portal de Tickets] → Mitigación: usar `compilar_y_previsualizar` y
  revisar visualmente cada caso (2, 3 y 4) en ambos formularios antes de dar la tarea por cerrada.
