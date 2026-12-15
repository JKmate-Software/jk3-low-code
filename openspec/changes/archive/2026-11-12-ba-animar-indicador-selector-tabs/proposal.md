**Tarea JKmate:** #6778 — Animar deslizamiento del indicador activo en .selector-mostrar-grupo (tabs compartidos)

## Why

El selector de vistas tipo tabs (`.selector-mostrar-grupo` / `.selector-mostrar-btn`) marca el tab
activo con una caja blanca que aparece de golpe al hacer click en otro tab, en vez de deslizarse
desde la posición anterior. El bloque de CSS que define este comportamiento no está centralizado:
está copiado y pegado dentro del `<style>` inyectado por el JS de `onLoad`/`FORM_SCRIPTS` de cada
formulario que lo usa, así que el ajuste visual debe replicarse en cada copia encontrada.

## What Changes

- En `misTicketsInterno`, agregar una transición de deslizamiento al indicador de tab activo dentro
  de `.selector-mostrar-grupo` (CSS en `eventos/170421179-FORM_SCRIPTS.js`).
- En `dashboardDocumentacionProcesos`, replicar el mismo ajuste en sus dos instancias del selector
  (`selector-vistas-dashd`, `selector-periodo-motivo-tickets`; CSS en
  `eventos/170771186-FORM_onLoad.js`).
- Mantener el aspecto visual existente (fondo gris del contenedor, tipografía, colores); el cambio
  es puntual sobre la transición de posición del indicador activo, no un rediseño.
- No se centraliza el CSS en un archivo compartido (fuera de alcance, ver `tasks.md`).

## Capabilities

### New Capabilities

- `misTicketsInterno/animacion-indicador-selector-vistas`: el indicador de tab activo del selector
  de vistas se desplaza con una animación de deslizamiento desde la posición del tab anterior hasta
  la del tab recién seleccionado, en lugar de aparecer de golpe.

### Modified Capabilities

- `dashboardDocumentacionProcesos/toggle-vistas-dashboard`: el selector de vistas replica además el
  comportamiento de animación de deslizamiento del indicador activo (no solo el marcado/clases de
  botón activo/inactivo que ya documentaba esta capability).

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` (líneas ~167-169,
    bloque CSS de `.selector-mostrar-btn.active`).
  - `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/eventos/170771186-FORM_onLoad.js` (línea
    ~14, bloque CSS equivalente, usado por `selector-vistas-dashd` y `selector-periodo-motivo-tickets`).
- **Tools MCP para el cambio estructural**: ninguna — el CSS se inyecta por `<style>` desde JS de
  evento ya existente, no desde `form.json`/`form.html`. Se edita directamente el `.js` de evento y
  se corre `compilar_y_previsualizar` en cada formulario tocado (regla de "Eventos ya existentes" de
  `CLAUDE.md`).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna a declarar en `dependencias.json` (no se agrega webservice/
  browser/reporte nuevo).
- **Otros formularios**: la tarea pide identificar y actualizar cualquier otro formulario montado en
  esta instancia que use `.selector-mostrar-grupo` / `.selector-mostrar-btn` además de los dos ya
  confirmados — ver `tasks.md` para la búsqueda puntual antes de implementar.
