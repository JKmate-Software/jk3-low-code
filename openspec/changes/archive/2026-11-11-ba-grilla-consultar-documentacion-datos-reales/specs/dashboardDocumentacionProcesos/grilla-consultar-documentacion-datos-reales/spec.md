## Purpose

Muestra, con datos reales traídos por webservice, el estado de documentación (guía de usuario, guía
técnica, video, última actualización) y la carga de tickets de TODOS los procesos del sistema, para
que el equipo consulte la documentación existente sin estar limitado a los procesos que generaron
tickets recientemente.

## ADDED Requirements

### Requirement: Origen de datos real de la grilla
La grilla de la vista "Consultar documentación" (`GRID_CONSULTAR_DOC_PROC`) SHALL obtener sus filas
invocando `WebserviceJKMT.Ejecutar('PROC_GET_DOC_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` desde
`eventos/170771186-FORM_onLoad.js`, sin usar ningún array de data ficticia ni
`fetch`/`XMLHttpRequest`/`$.ajax` directos. A diferencia de `PROC_GET_PROCESOS_DASHD` (que usada por
`GRID_PRIORIDAD_DOC_PROC` y solo lista procesos con tickets en los últimos 30 días), este procedure
SHALL devolver una fila por cada proceso de `PROCESOS_SISTEMAS`, tenga o no tickets recientes.

#### Scenario: Carga de la grilla al entrar por primera vez a la vista
- **WHEN** el usuario cambia a la vista "Consultar documentación" por primera vez en la sesión del
  formulario
- **THEN** la grilla se puebla con el resultado de `PROC_GET_DOC_PROCESOS_DASHD`, sin rastros
  del array `mockGridConsultarDocProc`

#### Scenario: Proceso sin tickets en los últimos 30 días
- **WHEN** un proceso de `PROCESOS_SISTEMAS` no tiene ningún `RECLAMOS` asociado en los últimos 30
  días
- **THEN** igual aparece como fila en la grilla, con `TICKETS_30D` en 0

### Requirement: Tendencia de tickets, igual estilo que la grilla hermana
La columna "Tickets 30 d" SHALL mostrar, además del total, el mismo ícono de tendencia y delta
numérico que ya muestra `GRID_PRIORIDAD_DOC_PROC` (mismo criterio de `PROC_GET_PROCESOS_DASHD`:
comparar `TICKETS_30D` contra el conteo de `RECLAMOS` de los 30 días inmediatamente anteriores),
con los mismos colores (`#C42820` sube, `#27AE60` baja, `#6c757d` igual).

#### Scenario: Proceso con más tickets que en el período anterior
- **WHEN** el procedure calcula `TENDENCIA = 'SUBE'` para un proceso
- **THEN** la celda muestra el total, un ícono de tendencia ascendente y el `DELTA_TICKETS_30D`, todo
  en color `#C42820`

#### Scenario: Error al consultar el procedure
- **WHEN** `WebserviceJKMT.Ejecutar('PROC_GET_DOC_PROCESOS_DASHD', ...)` devuelve error
- **THEN** se oculta el spinner de carga de la grilla y se muestra un `BSAlert` indicando el error,
  sin dejar la grilla en estado de carga infinita

### Requirement: Columnas y orden de la grilla de consulta
La grilla SHALL mostrar exactamente estas columnas, en este orden: número de fila (#, campo
`COD_PROCESO_SISTEMA`), Proceso (id + nombre, con el módulo en texto muted/small debajo, igual formato
que `GRID_PRIORIDAD_DOC_PROC`), Módulos (campo `MODULO`, mismo criterio de cálculo que la columna
"Módulo" de `GRID_PRIORIDAD_DOC_PROC`), Tickets 30 d, Guía usuario, Guía técnica, Video, Última
actualización. Es el mismo orden de `GRID_PRIORIDAD_DOC_PROC`, cambiando únicamente la última columna
(Prioridad -> Última actualización, ya que esta vista no tiene el concepto de prioridad).

#### Scenario: Fila de la grilla con todos los datos
- **WHEN** el procedure devuelve una fila para un proceso con artículos de documentación y tickets
- **THEN** la grilla muestra, en ese orden, el número de fila, el id y nombre del proceso con el
  módulo debajo en estilo muted/small, la columna "Módulos" con el mismo módulo, los tickets de 30
  días, las 3 columnas de documentación y la fecha de última actualización

### Requirement: Columna Módulos
La columna de grilla que expone el campo `MODULO` (análoga a `CONTROL_GRID_PRIORIDAD_4` en
`GRID_PRIORIDAD_DOC_PROC`) SHALL tener el título "Módulos" y mostrar el mismo módulo real del proceso
que ya calcula `PROC_GET_PROCESOS_DASHD` para la vista "Prioridad por tickets" (mapeo de columnas
booleanas `MODULO_*` de `PROCESOS_SISTEMAS`), no un parseo de texto de la columna Proceso.

#### Scenario: Título y valor de la columna Módulos
- **WHEN** el usuario ve la grilla "Consultar documentación"
- **THEN** la columna "Módulos" muestra el módulo real del proceso (p. ej. "Ventas", "Compras"),
  consistente con el que se ve en la columna "Módulo" de "Prioridad por tickets" para el mismo
  proceso

### Requirement: Última actualización real
La columna "Última actualización" SHALL mostrar la fecha de la versión publicada más reciente
(`MAX(ARTICULOS_HELPDESK_VERSIONES.FECHA_PUBLICACION)` con `ESTADO = 'Publicado'`) entre todos los
artículos de `ARTICULOS_HELPDESK` asociados al proceso de la fila, sin importar la audiencia. Si el
proceso no tiene ninguna versión publicada, SHALL mostrar un placeholder ("-"), nunca una fecha
hardcodeada ni un valor vacío sin formato.

#### Scenario: Proceso con documentación publicada
- **WHEN** el proceso tiene al menos un artículo con una versión en `ESTADO = 'Publicado'`
- **THEN** la columna "Última actualización" muestra la fecha de publicación más reciente entre esas
  versiones

#### Scenario: Proceso sin documentación publicada
- **WHEN** el proceso no tiene ningún artículo con una versión publicada (puede no tener artículo, o
  tenerlo solo en borrador)
- **THEN** la columna "Última actualización" muestra "-"
