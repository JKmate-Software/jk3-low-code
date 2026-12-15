**Tarea JKmate:** #6812 — Mejorar contraste del color de texto auto-derivado en etiquetas de misTareas

## Why

En `abm/misTareas`, el color de texto de las etiquetas se deriva automáticamente del color de fondo
elegido por el usuario (`derivarColorTextoEtiqueta`), pero el desplazamiento fijo de luminosidad
(±35 puntos porcentuales, clamp [10,90]) no alcanza a dar contraste suficiente en los extremos de la
escala (ej. fondo negro produce un gris oscuro poco legible). El propio diseño original que introdujo
la función ya señalaba este riesgo como abierto.

## What Changes

- Ajustar el algoritmo interno de `derivarColorTextoEtiqueta(hexFondo)` para que el texto derivado
  tenga contraste perceptible incluso con fondos muy oscuros o muy claros, manteniendo el mismo H/S
  del fondo (sin cambiar a blanco/negro fijo).
- Revisar el desplazamiento fijo de L (±35pp, clamp [10,90]) y/o el umbral de decisión claro/oscuro
  (luminancia relativa > 0.5) para lograr el contraste requerido.
- Sin cambios en la firma de la función, en los puntos que la invocan, ni en el popover/selector de
  color.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/etiquetas-personales-usuario`: el requirement que define la función compartida de
  derivación de color de texto (`derivarColorTextoEtiqueta`) cambia su criterio de desplazamiento de
  luminosidad para asegurar contraste suficiente en los extremos de la escala.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/abm-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  función `derivarColorTextoEtiqueta(hexFondo)` (edición directa del `.js` de un evento ya existente).
- **Tools MCP**: ninguna — no hay cambio estructural de controles/columnas, solo lógica JS dentro de
  una función ya existente. Corresponde igual correr `compilar_y_previsualizar` tras el cambio.
- **Cambios de BD**: sin cambios de esquema (la función opera solo en cliente, el color de texto
  derivado nunca se persiste).
- **Dependencias nuevas**: ninguna.
