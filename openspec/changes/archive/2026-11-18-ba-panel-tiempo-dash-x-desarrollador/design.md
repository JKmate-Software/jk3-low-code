## Context

Ver proposal.md - Why. El patrón de referencia es `PROC_GET_RESUMEN_DASH_X_DES`
(`dependencias/webservices/PROC_GET_RESUMEN_DASH_X_DES.md`): recibe `P_COD_USUARIO`, resuelve
`COD_DESARROLLADOR` vía `USUARIOS.COD_DESARROLLADOR`, y devuelve filas con el contrato
`RESULTADO`/`MENSAJE_ERROR`. El combo `COMBO_DESARROLLADOR` ya entrega `COD_USUARIO` como
`CAMPO_CLAVE_DATASET`, así que el nuevo procedure debe aceptar el mismo parámetro, no
`COD_DESARROLLADOR` directo.

## Goals / Non-Goals

**Goals:**
- Definir el nombre y contrato exacto del nuevo stored procedure/webservice.
- Definir cómo se arma el `LEFT JOIN` para que todo tipo de tarea de `TIPO_ASIGNACION_JK3` aparezca
  siempre, con 0 horas cuando no tiene registros.
- Definir dónde y cómo se invoca la nueva función JS y cómo se asigna color a cada categoría.

**Non-Goals:**
- No se diseña el resto del dashboard (stat cards, horas por semana, etc.) — ya implementado.
- No se define aquí la paleta de colores completa; se reutiliza el criterio visual existente,
  asignando un color nuevo solo si aparece una categoría sin color previamente definido en el HTML
  hardcodeado actual.

## Decisions

- **Nombre del procedure/webservice**: `PROC_GET_TIPOS_TAREA_DASH_X_DES`. Sigue la convención
  `PROC_GET_<algo>_DASH_X_DES` ya usada por `PROC_GET_RESUMEN_DASH_X_DES` en este mismo formulario.
- **Parámetro**: `P_COD_USUARIO` (INTEGER), igual que `PROC_GET_RESUMEN_DASH_X_DES`. El procedure
  resuelve `V_COD_DESARROLLADOR` desde `USUARIOS.COD_DESARROLLADOR` antes de calcular horas; si no
  se encuentra el usuario, sigue el mismo manejo de error (`RESULTADO`/`MENSAJE_ERROR`) que el
  procedure de referencia, en vez de inventar un código de error nuevo.
- **Universo de categorías**: el SELECT parte de `TIPO_ASIGNACION_JK3` (todas las filas) con
  `LEFT JOIN` hacia la suma de horas de `HORARIOS_DESARROLLADORES` (vía `ASIGNACION_JK3` en
  `COD_ASIGNACION_JK3`) filtrando por `V_COD_DESARROLLADOR` y por los últimos 30 días, de forma que
  un tipo sin registros en esa ventana devuelve horas = 0 en vez de quedar ausente.
- **Cálculo de porcentaje en el cliente, no en el procedure**: el procedure solo devuelve horas por
  categoría; la función JS nueva suma el total de horas devueltas y calcula el % de cada categoría
  dividiendo sobre ese total (0% si el total es 0, para evitar división por cero), igual que ya
  calcula el frontend hoy a partir de los valores hardcodeados — mantiene la lógica de presentación
  fuera de la base, consistente con el resto del formulario.
- **Función JS separada**: nueva función (ej. `cargarPanelEnQueSeFueElTiempo(cod_usuario)`) en
  `eventos/170771187-FORM_SCRIPTS.js`, nunca inlineada dentro de `cargarStatCardsResumen` ni de
  `iniciarGraficoHorasPorSemana` — cada panel mantiene su propia función, igual patrón que el resto
  del formulario. Se llama con el mismo `value`/`_usuario.COD_USUARIO` que ya reciben esas otras dos
  funciones en `FORM_onLoad` y en el `onSelectItem` del combo.
- **Asignación de color por categoría**: se mantiene el mapa de colores ya usado en el HTML
  hardcodeado actual (uno por categoría de ejemplo); para categorías reales de
  `TIPO_ASIGNACION_JK3` que no tengan un color ya definido en ese mapa (ej. "Sql", "Implementacion",
  "DEFECTO"), se les asigna un color de la paleta del sistema no usado todavía en este panel, para
  no repetir colores entre categorías visibles simultáneamente.

## Risks / Trade-offs

- [Un tipo de tarea nuevo se agrega a `TIPO_ASIGNACION_JK3` en el futuro sin color asignado en el
  mapa JS] → el JS debe tener un color de fallback (ej. gris neutro) para cualquier categoría sin
  color explícito, evitando que falte un segmento en la barra.
- [El combo `COMBO_DESARROLLADOR` no resuelve a un `COD_DESARROLLADOR` válido] → mismo manejo de
  error que `PROC_GET_RESUMEN_DASH_X_DES`; el frontend ya maneja ese caso para los otros paneles, se
  reutiliza el mismo patrón de chequeo de `RESULTADO`.
