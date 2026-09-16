## Context

Ver `proposal.md` - Why. El circuito de datos ya existe (`Insertar_Dest_Final` y
`Get_Ser_Calle_Ser_Sep` ya usan `OBSERVACIONES_DF`); solo falta el control visual y su cableado en
`eventos/100384967-FORM_SCRIPTS.js`. En ese mismo archivo hay líneas comentadas que reutilizan el ID
genérico `#txtObs` para varios campos sin terminar (`NRO_PADRON_LUGAR_INHUM`, `COD_CORTEJO`,
`COD_AGENDA_CORTEJO`, `OBSERVACIONES_DF`, línea 240-248) — son scaffolding sin relación entre sí, no
un control real ya creado.

## Goals / Non-Goals

**Goals:**
- Agregar el panel y control mínimos necesarios para cerrar el circuito ya existente.
- Elegir un ID de control que no colisione ni se confunda con el placeholder genérico `#txtObs`
  usado en otras líneas comentadas de `guardarF`.

**Non-Goals:**
- No se resuelven ni completan los otros campos comentados con `#txtObs` (`NRO_PADRON_LUGAR_INHUM`,
  `COD_CORTEJO`, `COD_AGENDA_CORTEJO`) — quedan fuera de alcance (ver proposal.md).
- No se modifica ningún webservice ni procedure.

## Decisions

- **ID del nuevo control: `txtObsDestFin`** (en vez de reusar el literal `#txtObs` de la línea 248).
  Alternativa considerada: usar `txtObs` tal cual aparece comentado — se descarta porque ese mismo
  literal ya aparece comentado para tres campos distintos en la misma función (líneas 240, 243, 244),
  y reutilizarlo como ID real generaría ambigüedad el día que se complete alguno de esos otros
  campos.
- **Ubicación**: panel nuevo "Observaciones", después del último panel de datos existente del
  formulario y **antes** de los botones fijos de acción (guardar, etc.) — no debajo de ellos. Se
  crea con `crear_control` (tipo panel + control blob/textarea dentro, `RESPONSIVE` con clase
  Bootstrap `col-md-12` para que ocupe todo el ancho disponible, sin estilos inline).
- **Cableado en `guardarF(URL)`**: reemplazar directamente la línea comentada 248 por
  `OBSERVACIONES_DF: $("#txtObsDestFin").val(),` dentro del objeto `parametros` — incluirlo siempre
  (no condicionado como los demás campos opcionales de la función), ya que el parámetro acepta vacío
  sin error (ver spec, escenario "guarda sin cargar observación").
- **Cableado en `cargarDatos()`**: agregar, junto a las otras asignaciones de `resultados[0]` (bloque
  de la función, antes de `cargarGrillaFuncionesOperadores`), un `if (resultados[0].OBSERVACIONES_DF
  !== null) { $("#txtObsDestFin").val(resultados[0].OBSERVACIONES_DF); }` siguiendo el mismo patrón
  ya usado para los demás campos de esa función (líneas 183-188).

## Risks / Trade-offs

- [El literal `#txtObs` queda comentado y sin usar en el mismo archivo, lo que podría tentar a un
  futuro desarrollador a reutilizarlo para otro campo asumiendo que ya representa un control real] →
  Mitigación: no se toca esa línea comentada (fuera de alcance); el nuevo control usa un ID distinto
  y sin ambigüedad (`txtObsDestFin`).
