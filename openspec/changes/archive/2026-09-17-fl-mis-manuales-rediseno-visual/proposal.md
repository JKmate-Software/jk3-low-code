**Tarea JKmate:** #6045 — Mejorar diseño visual del formulario Mis Manuales

## Why

El formulario "Mis Manuales" (`1125813953-misManuales`) cumple su función pero se ve como una
lista plana de cards Bootstrap sin jerarquía visual: no hay forma rápida de saber cuánto falta
en general, cuál es el próximo manual a leer, ni de distinguir de un vistazo lo pendiente de lo
completado. La tarea de desarrollo #6045 pide aplicar un rediseño visual ya definido en un mockup
(Claude Design), sin tocar la lógica de negocio existente.

## What Changes

- Reescribir el HTML/CSS que arma `eventos/1125813953-FORM_SCRIPTS.js` dentro del HTMLBOX
  `htmlMisManuales`, reemplazando las cards Bootstrap simples actuales por:
  - Una tarjeta de progreso general con anillo circular (conic-gradient) y contadores de
    manuales completados/pendientes y módulos asignados.
  - Una tarjeta "Seguí por acá" que destaca el primer manual pendiente (nombre, módulo,
    cantidad de ayudas) — visual únicamente, sin acción real.
  - Una fila de filtros visuales ("Todos" / "Pendientes (n)" / "Completados (n)") — visual
    únicamente, sin lógica de filtrado real.
  - Un listado agrupado por manual → módulo → ayuda con avatar de iniciales, barra de progreso
    por manual y por módulo, y badges de estado por ayuda (Pendiente/Completada) — visual
    únicamente, sin navegación real ("Abrir"/"Repasar" son solo texto, no disparan ninguna
    acción).
- Todos los datos ya los devuelve `PROC_GET_MANUALES_USUARIO` (porcentajes por manual y por
  módulo, estado `COMPLETADO` por ayuda); no se necesita ningún cambio de stored procedure.
- No se agrega click real, navegación, filtrado funcional ni marcado de progreso desde esta
  pantalla — eso queda explícitamente fuera de alcance (decisión ya confirmada).

## Capabilities

### New Capabilities
- `mis_manuales/panel-visual-progreso`: layout visual del panel "Mis Manuales" — anillo de
  progreso general, tarjeta de continuación, filtros visuales y listado agrupado con
  indicadores de estado por manual/módulo/ayuda.

### Modified Capabilities
(ninguna — `mis_manuales/recorrido-manual-con-progreso` ya cubre el comportamiento de datos:
listado, estado por ayuda, cálculo de porcentaje y semántica de alcance; este change no
modifica esos requisitos, solo cómo se presentan visualmente.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813953-misManuales/` (código completo, ruta
  `Z:\PLENITEST\JK3-ADA\Forms\1125813953-misManuales\`).
  - `eventos/1125813953-FORM_SCRIPTS.js`: se reescriben las funciones de armado de HTML
    (`armarHtmlManual`, `armarHtmlModulo`, `armarHtmlAyuda` y las que se agreguen para el
    ring/tally/continue-card/filtros) — se edita directamente el `.js` porque los eventos
    `FORM_onLoad`/`FORM_SCRIPTS` ya existen.
  - `form.json` / control `htmlMisManuales`: sin cambios de tipo o cantidad de controles
    previstos (sigue siendo un único HTMLBOX); si el diseño final requiere ajustar
    `RESPONSIVE` o agregar algún control auxiliar, se hace con `modificar_control`/
    `crear_control` (tools MCP), nunca editando `form.json`/`form.html` a mano.
- **Tools MCP para el cambio estructural**: ninguna obligatoria (no hay controles/columnas de
  grilla nuevos previstos); `modificar_control`/`crear_control` solo si design.md concluye que
  hace falta separar el HTMLBOX o ajustar su `RESPONSIVE`. Protocolo de compilación
  (`compilar_y_previsualizar`) obligatorio después de cualquier cambio de estructura.
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_MANUALES_USUARIO` ya devuelve todos los
  campos necesarios (`PORC_MANUAL`, `PORC_MODULO`, `COMPLETADO`, etc.); no se toca ningún SP ni
  se agrega ningún script en `db-scripts/`.
- **Dependencias nuevas**: ninguna. Se sigue usando exclusivamente
  `PROC_GET_MANUALES_USUARIO`, ya declarado en `dependencias/dependencias.json`.
