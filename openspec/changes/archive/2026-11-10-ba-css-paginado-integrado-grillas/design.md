## Context

Ver `proposal.md` -- Why. `plantilla.css` de "Portal de Tickets" es compartida por todas las
grillas que usan `tabla-sin-bordes` en cualquier formulario montado sobre esa plantilla, no solo
`dashboardDocumentacionProcesos`. Cualquier cambio sobre el selector existente
`.tabla-sin-bordes .dataTables_scrollBody` tiene blast radius sobre ese universo completo de
grillas, aunque el requisito puntual de esta tarea solo pida aplicar la clase nueva a dos grillas.

## Goals / Non-Goals

**Goals:**
- Que el nuevo estilo de paginado integrado sea opt-in (una clase nueva), sin alterar el
  comportamiento por defecto de `tabla-sin-bordes` sola.
- Que el único lugar que cambia comportamiento para grillas ya existentes con `tabla-sin-bordes` sin
  la clase nueva sea cero -- su CSS resultante debe ser bit-a-bit igual al actual.

**Non-Goals:**
- No se rediseña el sistema de paginado de DataTables ni se toca su JS/configuración.
- No se audita ni migra ninguna otra grilla del sistema a la clase nueva en este change.

## Decisions

- **Nombre de la clase nueva**: `grilla-paginado-integrado`, siguiendo la convención de nombres
  descriptivos en kebab-case ya usada por `.tabla-sin-bordes`.
- **Neutralizar el redondeo duplicado con selector combinado, no modificando la regla original**:
  en vez de editar `.tabla-sin-bordes .dataTables_scrollBody` para quitarle el `border-radius`, se
  agrega una regla nueva y más específica `.tabla-sin-bordes.grilla-paginado-integrado
  .dataTables_scrollBody { border-radius: 0 !important; }` justo después del bloque existente. Esto
  evita tocar una regla que afecta a todas las demás grillas de la plataforma (riesgo alto) y
  concentra el cambio de comportamiento exclusivamente en controles que explícitamente sumen la
  clase nueva.
  - Alternativa descartada: modificar el `border-radius` de la regla original condicionándolo con
    `:not()` -- más frágil de leer y con el mismo resultado final; se prefiere la regla aditiva por
    claridad y porque es directamente reversible (borrar el bloque nuevo basta).
- **División de estilos del row de paginado en 3 selectores** (row + 2 divs hijos), en vez de un
  selector único con `:nth-child`, porque cada div necesita un `border-radius` distinto (esquina
  izquierda vs. derecha) y un selector combinado sería menos legible que tres reglas cortas.

## Risks / Trade-offs

- [Selector `:nth-child(3)` es posicional, no semántico -- si DataTables cambia el orden de sus rows
  internos en una actualización de versión, el selector deja de apuntar al row de paginado] →
  Mitigación: no hay cambios de versión de DataTables en alcance de este change; si ocurre a futuro,
  es un problema general de la plantilla (ya usado así en `tabla-sin-bordes` hoy) y no algo que este
  change deba resolver.
- [Nombre de clase nueva podría colisionar con una clase ya usada en algún formulario] → Mitigación:
  al aplicar este change, verificar con `search_objects`/grep sobre el VFS que
  `grilla-paginado-integrado` no aparece ya en ningún `form.json`/`plantilla.css` antes de usarla.
