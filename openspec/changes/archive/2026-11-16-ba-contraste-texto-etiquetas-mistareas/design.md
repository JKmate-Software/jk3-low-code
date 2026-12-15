## Context

Ver `proposal.md` - Why. La función `derivarColorTextoEtiqueta(hexFondo)` vive en
`eventos/170421183-FORM_SCRIPTS.js` de `abm/misTareas` y hoy aplica, sobre el HSL del fondo, un
desplazamiento fijo de L de ±35 puntos porcentuales (clamp [10,90]), eligiendo la dirección según si
la luminancia relativa del fondo es mayor o menor a 0.5. El límite conocido: con fondos en los
extremos de la escala (muy oscuros o muy claros), ese desplazamiento fijo no acerca lo suficiente la
L resultante al extremo opuesto, dando un contraste insuficiente (ej. fondo `#000000` → L final ~35,
un gris oscuro).

## Goals / Non-Goals

**Goals:**
- Reemplazar el desplazamiento fijo de L por un cálculo que garantice una L final cercana a los
  extremos (claro/oscuro) sin importar la L de partida del fondo.
- Mantener el mismo H/S del fondo en el texto derivado (sin pasar a blanco/negro puro ni a otra
  gama de color).

**Non-Goals:**
- Cumplir el estándar WCAG de contraste (ratio 4.5:1, etc.) — ya descartado en el diseño original
  (`openspec/changes/archive/2026-11-13-ba-etiquetas-color-hex-picker/design.md`).
- Tocar el popover/selector de color, los 8 colores predeterminados, o cualquiera de los puntos de
  render que invocan la función (solo cambia el cuerpo de `derivarColorTextoEtiqueta`).

## Decisions

**Reemplazar el desplazamiento fijo (±35pp) por un objetivo de L fijo según dirección, en vez de un
delta sobre la L de origen.**

- Si el fondo es oscuro (luminancia relativa ≤ 0.5): el texto toma `L = max(L_fondo + 35, 85)` —
  o directamente una L objetivo fija alta (ej. 88-90), en vez de sumar 35pp sobre la L real del
  fondo. Esto asegura que un fondo muy oscuro (L cercana a 0) termine con un texto muy claro (L
  cercana a 90), no en un punto medio insuficiente.
- Si el fondo es claro (luminancia relativa > 0.5): simétricamente, el texto toma una L objetivo
  fija baja (ej. 10-12).
- Se descarta mantener el delta fijo de 35pp con clamp [10,90] tal cual, porque en los extremos
  (L de fondo cercana a 0 o 100) el clamp termina acercando el resultado al mismo extremo que el
  fondo en vez de alejarlo (ej. fondo con L=5 y delta +35 da L=40, lejos del clamp a 90 que sí
  mejoraría el contraste - el bug reportado en la tarea).
- Alternativa considerada y descartada: usar una curva no lineal (ej. interpolación hacia 0/100
  proporcional a cuán cerca está el fondo del extremo opuesto). Se descarta por mayor complejidad
  sin necesidad clara, dado que una L objetivo fija ya cubre los casos reportados (extremos) y el
  caso medio (`L≈50%`) que el diseño original dejaba como riesgo abierto, sin cambiar el contrato
  observable (mismo H/S, mismo criterio de dirección por luminancia relativa).
- El umbral de decisión claro/oscuro (luminancia relativa > 0.5) se mantiene sin cambios — no hay
  evidencia de que el problema esté ahí, solo en la magnitud del desplazamiento de L.

## Risks / Trade-offs

- [Un valor de L objetivo fijo (ej. 88 o 90) puede verse ligeramente distinto al 35pp actual para
  fondos de luminosidad media] → Mitigación: validar manualmente con los hex de prueba del criterio
  de aceptación (incluyendo `#808080`/`#6b6b6b`) antes de dar el cambio por terminado.
- [Cambiar la función compartida afecta todos los puntos de render simultáneamente] → Ya es el
  comportamiento esperado (requirement vigente: la función SHALL reutilizarse desde todos los
  puntos de render); no se requiere tocarlos individualmente.
