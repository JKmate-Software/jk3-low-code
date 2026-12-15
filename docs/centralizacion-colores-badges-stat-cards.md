# Colores centralizados de badges y stat-cards (`abm/*`)

Mecanismo único del que los badges (estado/prioridad) y las stat-cards de los formularios `abm/`
obtienen su color — reemplaza los mapeos de color que antes estaban hardcodeados por plantilla.
Ver `openspec/changes/archive/*-ba-centralizar-colores-badges-stat-cards/` (proposal, design,
relevamiento) para el historial completo de la decisión.

**Dónde vive:** Plantilla JK3 `Portal de Tickets` (`COD_PLANTILLA_JK3 = 170424`), carpeta
`JK3-ADA/Plantillas/Portal de Tickets/` — `plantilla.js` (lógica) y `plantilla.css` (clases
`.badge-*`). La toman los 8 formularios `abm/` que usan esta Plantilla (dashboards, detalle de
ticket, mis tickets, mis tareas, etc.).

Para editar `plantilla.js`/`plantilla.css` hace falta tener la Plantilla tomada en el checkout de
esta instancia (mismo esquema de checkout por desarrollador que `Forms/`). Si el archivo muestra
`[ADA] La plantilla 'Portal de Tickets' no está tomada o no existe`, hay que tomarla antes de poder
editarla.

## Agregar o modificar un color de **estado o prioridad** (afecta badge y stat-card a la vez)

1. En `plantilla.js`, ubicar la entrada en `ESTILOS_ESTADO` (para estados) o `ESTILOS_PRIORIDAD`
   (para prioridades). La clave es el valor exacto tal como viene de BD (ej. `"FINALIZADO"`,
   `"PRESUPUESTO APROBADO"`).
   - Para **modificar** un color existente: cambiar el campo `badge` (nombre de clase CSS, ej.
     `badge-verde`) a la clase que corresponda. El campo `color` sigue la misma fuente de verdad
     que la clase `badge-*` de CSS (ver "Nota sobre `color`" abajo) — no hace falta tocarlo aparte
     si solo cambia la clase.
   - Para **agregar** un estado/prioridad nuevo: agregar una entrada nueva con esa misma forma.
   - Si la clase `badge-*` necesaria no existe todavía, definirla en `plantilla.css` (fondo, texto,
     hover) siguiendo el patrón de las existentes (`.badge-azul`, `.badge-verde`, `.badge-rojo`,
     `.badge-amarillo`, `.badge-morado`, `.badge-ambar`, `.badge-critica`).
2. Los badges que usan `aplicarBadgeEstado(selector, estado)` / `aplicarBadgePrioridad(selector,
   prioridad, tipo)` y las stat-cards que usan `colorStatCardEstado()`/`colorStatCardPrioridad()`
   leen del mismo mapa — **no hace falta tocar nada más** para que el cambio se refleje en ambos.
3. Si un valor no está mapeado, ambas funciones devuelven la entrada `_default` del mapa
   correspondiente en vez de romper — no depender de ese fallback a propósito, es para errores de
   datos, no para evitar mapear un estado nuevo.
4. Verificar el cambio contra los formularios que lo muestran. Si no se refleja al instante,
   recompilar ese formulario puntual con `compilar_y_previsualizar`.

## Agregar un color para una **métrica de stat-card sin estado/prioridad asociado**

Para stat-cards que no representan un estado/prioridad de negocio (ej. "Total del mes", conteos
agregados):

1. En `plantilla.js`, agregar una entrada en `COLORES_METRICA_STATCARD` — clave en kebab-case que
   identifique la métrica (ej. `tickets-total`), valor el color.
2. En el control de la stat-card (`form.html`, vía `modificar_control`/`crear_control`), usar el
   atributo `data-stat-metrica="tickets-total"` en vez de un color fijo. No hace falta tocar JS del
   formulario — `aplicarColoresStatCardsDesdeDataAttrs()` (corre en `$(document).ready` desde la
   Plantilla) resuelve `colorStatCardMetrica()` y fija `--card-accent` solo.
3. Si la métrica no está en `COLORES_METRICA_STATCARD`, cae en su propia entrada `_default`.

## Cómo consumir el mecanismo desde un formulario nuevo

- **Badge de estado/prioridad:** llamar `aplicarBadgeEstado("#selector", estado)` /
  `aplicarBadgePrioridad("#selector", prioridad, tipo)` desde el evento del formulario — igual que
  ya hacen `detalleTicket`, `detalleTicketInterno`, `misTickets`, `misTicketsInterno`, `misTareas`.
  Nunca definir un mapa de color propio en el formulario.
- **Stat-card de estado/prioridad:** en el control de la card, agregar el atributo
  `data-stat-estado="ESTADO"` o `data-stat-prioridad="PRIORIDAD"` (valor exacto de BD). No requiere
  JS propio del formulario.
- **Stat-card de métrica sin estado:** agregar `data-stat-metrica="nombre-metrica"` (ver sección
  anterior).

## Nota sobre `color` vs. clase `badge-*` (Hallazgo B del relevamiento)

Antes de este change, el campo `color` (hex) de `ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD` no coincidía
con el color real definido por la clase CSS `badge-*` — eran dos fuentes de verdad visual
independientes para el mismo estado. Se unificó tomando el color real del CSS como fuente de
verdad única antes de propagarlo a las stat-cards. Si en el futuro se vuelve a tocar este mapa,
mantener esa regla: el color de una stat-card para un estado/prioridad dado debe coincidir con el
de su badge, no definirse por separado.

## Verificación

No hay suite automática de "todos los estados posibles" — los specs de Playwright en
`playwright/specs/` (uno por formulario migrado) cubren los estados/prioridades y métricas
efectivamente usadas hoy por cada formulario. Al agregar un estado/prioridad/métrica nueva,
considerar si corresponde sumar un caso al spec del formulario que la va a mostrar.
