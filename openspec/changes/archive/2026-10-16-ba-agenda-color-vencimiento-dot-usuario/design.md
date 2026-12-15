## Context

Todo el renderizado de la columna AGENDA ocurre client-side en `armarFilasGrilla`
(`eventos/170421179-FORM_SCRIPTS.js`), a partir de los campos ya presentes en la respuesta de
`PROC_GET_TICKETS_ADMIN_PORTAL` por fila: `AGENDA_FECHA`, `AGENDA_EVENTO`, `AGENDA_COD_USUARIO`. Hoy
existe `esFechaHoy(fecha)` como helper para "vence hoy"; no existe ningún helper de "vencida" ni
ningún dot en el HTML armado. Ver proposal.md - Why/What Changes para el detalle funcional.

## Goals / Non-Goals

**Goals:**
- Reemplazar el color actual del texto (por dueño/vence-hoy) por el nuevo criterio (vencida/a
  fecha), en modo normal.
- Agregar el dot sobre `icon-calendar` en modo normal, y como elemento standalone en modo reducido.
- Mantener intacto todo lo demás del layout de la columna (2 líneas, truncado, tooltip de modo
  reducido, "SIN ASIGNAR").

**Non-Goals:**
- No se cambia el cálculo de "pertenece al usuario actual" (`AGENDA_COD_USUARIO ===
  _usuario.COD_USUARIO`) ni el de "vence hoy" (`esFechaHoy`), solo se reusan.
- No se agrega ninguna columna/filtro/control nuevo ni se toca `form.json`/`form.html` vía tools MCP
  — es JS puro dentro de un evento ya existente.
- No se persiste "vencida" en BD ni se expone en la respuesta del webservice.

## Decisions

- **"Vencida" se calcula client-side, igual que "vence hoy".** Se agrega un helper nuevo
  `esFechaVencida(fecha)` (camelCase, declarado junto a `esFechaHoy` en el bloque de helpers de
  `FORM_SCRIPTS.js`) que compara `moment(fecha)` contra `moment()` y devuelve `true` si ya pasó.
  Alternativa descartada: pedirle al SP un campo `VENCIDA` ya calculado — se descarta porque
  agregaría un cambio de contrato al webservice (riesgo ALTO según `JKMT_DONDE_SE_USA`, ver Impact
  de proposal.md) para un cálculo trivial de fecha que ya se resuelve igual en el cliente para
  "vence hoy".
- **El dot es un `<span>` absolutamente posicionado dentro de un contenedor `position-relative`**
  que envuelve `icon-calendar` en modo normal (`<div class="position-relative">
  <div class="icon-calendar"></div><span class="dot-agenda-usuario ...">...</span></div>`), con
  CSS inline (`top`/`right`, círculo chico) igual de acotado que el resto de estilos inline ya
  presentes en este archivo (ej. `estiloTextoAgenda`). No se crea ninguna clase CSS nueva en una
  hoja de estilos compartida — se mantiene el mismo patrón 100% inline que ya usa este bloque, para
  no introducir una dependencia de estilos global que otros formularios no esperan.
- **En modo reducido, el dot se arma como el primer elemento del `<div class="d-flex">` que ya
  envuelve las 2 líneas de texto**, con `align-items-center` (ya presente) para quedar centrado
  verticalmente sin cálculos de posición absoluta — más simple que reproducir el positioning
  absoluto de modo normal, ya que ahí no hay ningún ícono de referencia sobre el cual superponerse.
- **Tooltip del dot reusa el mismo mecanismo Bootstrap `data-bs-toggle="tooltip"` + `$('[data-bs-toggle="tooltip"]').tooltip()`**
  que ya se re-inicializa en `renderizarGrillaTickets` tras cada `llenarGrillaConPost` — no hace
  falta ningún cambio en ese re-init, el selector ya es genérico.
- **Colores**: se usan los mismos tokens Bootstrap/CSS que ya aparecen en este archivo en vez de
  inventar hex nuevos salvo donde no hay clase utilitaria Bootstrap equivalente (igual que
  `estiloTextoAgenda` ya usa `#7B4DCC` para el violeta de "vence hoy" porque Bootstrap no tiene una
  clase de texto morada): verde `text-success`, rojo `text-danger`; dot azul con la misma clase/color
  que ya usa el resto del formulario para "elemento propio" (confirmar contra `claseTituloAgenda`
  actual, que usa `text-primary` — se reusa ese azul para el dot), dot morado con el mismo
  `#7B4DCC` que ya usa `estiloTextoAgenda` hoy para "vence hoy".

## Risks / Trade-offs

- [Riesgo] Calcular "vencida" comparando contra la hora del navegador del usuario puede desalinearse
  levemente con la hora del servidor si el cliente tiene el reloj mal configurado → Mitigación:
  mismo riesgo ya aceptado hoy por `esFechaHoy` para "vence hoy"; no se introduce un mecanismo nuevo,
  se mantiene consistencia con el comportamiento ya existente.
- [Riesgo] Quitar el coloreado por dueño del texto es un cambio visual que un usuario frecuente
  podría notar como "regresión" si no sabe que ahora esa información se comunica por el dot →
  Mitigación: ninguna acción de código adicional: está explícitamente pedido y documentado como
  **BREAKING** (visual) en proposal.md - Impact.
