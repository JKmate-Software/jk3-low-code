**Tarea JKmate:** #6916 -- Fix border-radius invertido y formato de fechas en gráfico Horas por semana

## Why

El gráfico "Horas por semana" de `abm/dashboardDetallexDesarrollador` aplica el mismo
`borderRadius`/`borderSkipped` a los dos segmentos del stack sin tener en cuenta cuál queda
visualmente arriba, y abrevia el label de la semana a "DD-DD/MM" cuando ambas fechas caen en el
mismo mes, lo que lo hace ilegible cuando el rango cruza de mes (ej. "9-15/11" no deja claro a qué
mes corresponde cada número).

## What Changes

- Calcular el `borderRadius` de cada dataset del stack en base a qué segmento queda visualmente
  arriba en cada columna (el de "Tareas del backlog" cuando ambos tienen valor, o el único segmento
  con valor > 0 si solo hay uno), en vez de un valor fijo `borderRadius: 4` igual para ambos
  datasets.
- Cambiar `formatearRangoSemana()` para que devuelva siempre `"DD/MM - DD/MM"` con ambos extremos
  completos, incluso cuando el inicio y el fin de la semana caen en el mismo mes (elimina la rama
  abreviada `"DD-DD/MM"`).

## Capabilities

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requirement "Panel 'Horas por
  semana'" incorpora dos reglas nuevas sobre su gráfico: el redondeo de esquinas del stack se
  calcula según la posición visual del segmento (no fijo por dataset), y el label de cada columna
  siempre muestra ambos extremos de fecha completos (`DD/MM - DD/MM`).

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/eventos/170771187-FORM_SCRIPTS.js`
  (funciones `renderizarGraficoHorasPorSemana()` y `formatearRangoSemana()`) — este es el único
  archivo que define el gráfico "Horas por semana"; no hay otro control, webservice ni formulario
  que reutilice esta lógica.
- Tools MCP: ninguna — el cambio es edición directa del `.js` de un evento ya existente
  (`170771187-FORM_SCRIPTS.js`), según la regla de este repo para eventos existentes. Igual requiere
  `compilar_y_previsualizar` después de editar.
- Cambios de BD: sin cambios de esquema — el cambio es puramente de presentación en el cliente
  (JS), no toca `PROC_LIST_HORAS_AGENDA_SEM` ni ningún otro procedure.
- Dependencias nuevas: ninguna.
