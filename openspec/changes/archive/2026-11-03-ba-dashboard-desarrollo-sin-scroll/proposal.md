**Tarea JKmate:** #6414 — Dashboard Desarrollo: layout sin scroll + rehacer panel Tiempo de resolucion

## Why

El dashboard de desarrollo (`abm/dashboardDesarrollo`) no entra completo en una pantalla de
desktop/tablet grande y hoy requiere scroll vertical para ver todos los bloques. Además, el panel
"Tiempo de resolución" tiene un switch 7D/30D que no filtra nada (es puramente decorativo), lo que
genera una expectativa falsa en quien lo usa.

## What Changes

- Ajustar altura/espaciado de "Tickets - Cerrados vs. Creados - últimos 7 días" para que ocupe
  menos espacio vertical, sin cambiar su contenido.
- "Salud del backlog": mover el texto descriptivo que hoy está fijo debajo del gráfico a un
  tooltip (icono de info o hover sobre título/gráfico), liberando espacio vertical.
- "Calidad": simplificar la visualización de las dos barras de progreso (% dentro de SLA, %
  Reabiertos) a un formato más compacto, sin cambiar la lógica de negocio ni el procedure
  (`PROC_GET_DASH_DES_CALIDAD`).
- "Tiempo de resolución": **BREAKING** (cambio de comportamiento visible) — eliminar el switch
  7D/30D (no se implementa el filtrado real que prometía). En su lugar queda un espacio vacío del
  mismo ancho que ocupaban los 3 botones del switch, para que el header de este panel quede
  alineado con el header de "Tickets - Cerrados vs. Creados - últimos 7 días" (que sí conserva sus
  3 botones). `PROC_GET_DASH_DES_TIEMPO_RES` no se modifica.
  Además, agregar una aclaración explícita (tooltip o texto breve bajo el título, mismo patrón que
  el tooltip de "Salud del backlog") de qué mide el gráfico: promedio de días que tardaron en
  resolverse los tickets cerrados en cada una de las últimas semanas (S-3, S-2, S-1, Esta semana),
  para que se entienda de un vistazo sin tener que inferirlo.
- Resultado conjunto: con los 4 ajustes anteriores, el dashboard completo entra sin scroll vertical
  en desktop estándar y tablets grandes (ej. iPad landscape). Ningún otro bloque del dashboard
  (Reconocimiento de la semana, Tendencia, Resumen, etc.) cambia de contenido o comportamiento.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_desarrollo/dashboard-estadisticas-equipo`: el requirement "Layout del dashboard
  reutilizado tal cual del mockup" deja de aplicar sin cambios al bloque `PANEL_TIEMPO_RESOLUCION`
  (su `HTMLBOX_TIEMPO_RESOLUCION` ya no muestra el switch 7D/30D) y se agrega el requisito de que
  los 4 bloques ajustados (Tendencia 7D, Salud del backlog, Calidad, Tiempo de resolución) quepan
  sin scroll vertical en desktop/tablets grandes.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_ONLOAD.js`
  - `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js`
  - `JK3-ADA/Forms/170421184-dashboardDesarrollo/form.html` (solo lectura — se regenera; los
    controles afectados son `HTMLBOX_TIEMPO_RESOLUCION`, `HTMLBOX_CALIDAD`, `HTMLBOX_SALUD_BACKLOG`
    y `HTMLBOX_TENDENCIA_7D`/`PANEL_TENDENCIA_7D`)
- **Tools MCP para el cambio estructural**: `modificar_control` sobre los `HTMLBOX`/`PANEL`
  mencionados (ajuste de tamaño/propiedades) seguido de `compilar_y_previsualizar`; si hace falta
  agregar un control nuevo para el tooltip de "Salud del backlog" (ej. icono con `title`/popover),
  `crear_control`. Sin alta de controles para "Tiempo de resolución" (se retira markup existente
  del switch dentro del mismo `HTMLBOX`, no un control nuevo).
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_DASH_DES_TIEMPO_RES` y
  `PROC_GET_DASH_DES_CALIDAD` no se modifican.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna (no se agrega ningún
  webservice/browser/reporte nuevo).
