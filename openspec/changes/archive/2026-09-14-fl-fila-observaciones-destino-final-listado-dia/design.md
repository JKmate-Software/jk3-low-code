## Context

`.sf-fila-grid.sf-fila` (contenedor de cada servicio en `#sfFilas`) es un CSS Grid de 5 columnas
(`grid-template-columns: var(--sf-grid-cols)`, definido distinto en landscape/portrait — ver
`form.html`). Hoy cada fila tiene exactamente 5 hijos (`.sf-hora`, `.sf-extinto`, `.sf-vehiculos`,
`.sf-trayecto`, badge), uno por columna. Ver proposal.md - Why/What Changes.

## Goals / Non-Goals

**Goals:**
- Agregar la fila de observaciones sin romper el grid de 5 columnas existente en ningún breakpoint
  (`listado-salidas-dia-agrupado-responsive` ya especifica landscape y portrait).
- Mantener `sfPintarFilas` como única función que arma el HTML de cada servicio (no crear una
  función paralela).

**Non-Goals:**
- No se rediseña el grid de columnas existente ni sus anchos (`--sf-grid-cols`).
- No se agrega interacción (edición, tooltip, expandir/colapsar) sobre la fila de observaciones —
  es texto plano de solo lectura.

## Decisions

- **Fila de observaciones como 6to hijo con `grid-column: 1 / -1`, dentro del mismo contenedor
  `.sf-fila-grid.sf-fila`.** Con `grid-template-columns` de 5 columnas, un 6to hijo sin
  posicionamiento explícito arrancaría una fila implícita ocupando solo la primera columna. Se le
  asigna `grid-column: 1 / -1` (nueva clase, ej. `.sf-observaciones`) para que ocupe el ancho
  completo del grid, spanning las 5 columnas, en la fila implícita de abajo — igual en landscape y
  portrait, sin tocar `--sf-grid-cols`.
  Alternativa descartada: sacar la fila de observaciones fuera de `.sf-fila-grid` como un `<div>`
  hermano suelto — se descarta porque perdería el `border-bottom`/padding compartido de `.sf-fila` y
  complicaría el resaltado de "próxima a partir" (que hoy selecciona `.sf-fila` completo).
- **Construcción condicional en el mismo template string de `sfPintarFilas`**, con un fragmento
  vacío (`""`) cuando `OBSERVACIONES_DEST_FINAL` es nulo/vacío, en vez de post-procesar el DOM
  después de insertar la fila. Evita un segundo recorrido por fila y mantiene el patrón ya usado
  por `sfArmarFilaVehiculos` (función auxiliar que devuelve el fragmento HTML a concatenar).
- **Nombre de columna**: `OBSERVACIONES_DEST_FINAL`, igual al nombre real de la columna en
  `SERVICIO_SEPELIO` (ya usado como alias en `Insertar_Dest_Final`/`Get_Ser_Calle_Ser_Sep` del
  change `fl-panel-observaciones-destino-final`) — sin alias adicional, para no introducir un
  segundo nombre para el mismo dato.

## Risks / Trade-offs

- [`OBSERVACIONES_DEST_FINAL` es `BLOB SUB_TYPE TEXT` sin límite de longitud — un texto muy largo
  podría extender demasiado la fila] → Mitigación: es la misma resolución que ya usan `NOMBRE_EXTINTO`/
  `VEHICULO_EMPLEADO` (wrap normal de texto); no se trunca porque los criterios de aceptación piden
  mostrar el texto completo. Si en la práctica aparecen observaciones desproporcionadamente largas,
  es un ajuste de estilo (`max-height`/`line-clamp`) a futuro, no bloqueante para este change.
- [Agregar `grid-column: 1 / -1` a un 6to hijo dentro de `.sf-fila-grid` es un patrón nuevo en este
  contenedor] → Mitigación: es CSS Grid estándar (auto-placement + span explícito), no requiere
  cambiar `--sf-grid-cols` ni los breakpoints ya definidos en `listado-salidas-dia-agrupado-responsive`.
