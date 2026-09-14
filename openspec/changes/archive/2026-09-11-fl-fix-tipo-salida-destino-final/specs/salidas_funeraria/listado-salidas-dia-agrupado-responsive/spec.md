## MODIFIED Requirements

### Requirement: Orden agrupado por categoría de salida
El resultado de `PROC_GET_SALIDAS_FUN_DIA`, consumido por `sfCargarSalidas`/`sfPintarFilas` en
`eventos/1125813951-FORM_SCRIPTS.js` y pintado en el contenedor `#sfFilas` del control
`CONTROL_FORM_11258207`, SHALL listar primero todas las filas con `TIPO_SALIDA = 'Cierre'` y a
continuación todas las filas con `TIPO_SALIDA = 'Sin coordinación'`. Dentro de cada grupo, las filas
SHALL mantener el orden ascendente por `HORA_SALIDA` que ya tienen hoy.

#### Scenario: Salidas de ambos tipos programadas para el mismo día
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de tipo Cierre y
  servicios sin coordinación mezclados
- **THEN** el resultado devuelve primero todas las filas de tipo Cierre ordenadas por `HORA_SALIDA`
  ascendente, y luego todas las filas de tipo Sin coordinación

#### Scenario: Solo un tipo de salida programado
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de un solo
  `TIPO_SALIDA`
- **THEN** el resultado mantiene el orden ascendente por `HORA_SALIDA` dentro de ese único grupo,
  igual que el comportamiento actual

## ADDED Requirements

### Requirement: Navegación de fecha consultada
El dashboard SHALL permitir cambiar el día consultado (día anterior / día siguiente) sin recargar la
página, disparando una nueva llamada a `PROC_GET_SALIDAS_FUN_DIA` con el `PFECHA` correspondiente en
lugar de quedar fijo en el día actual.

#### Scenario: El operador navega al día siguiente
- **WHEN** el operador usa el control de navegación de fecha para avanzar un día
- **THEN** el dashboard recarga el listado con `PFECHA` igual a ese nuevo día, y el auto-refresh
  periódico sigue recargando esa misma fecha navegada (no vuelve a "hoy" por sí solo)

### Requirement: Resaltado de salidas próximas a partir
Toda fila con `TIPO_SALIDA = 'Cierre'` cuyo `HORA_SALIDA` esté a 30 minutos o menos de la hora
actual (y aún no haya pasado) SHALL mostrarse con un resaltado de parpadeo sutil en rojo, recalculado
periódicamente sin necesidad de volver a consultar el servidor.

#### Scenario: Una salida está por partir en menos de 30 minutos
- **WHEN** la hora actual está a 30 minutos o menos de `HORA_SALIDA` de una fila `Cierre`, y esa hora
  todavía no pasó
- **THEN** esa fila se muestra con el resaltado de parpadeo sutil en rojo

#### Scenario: Una salida ya pasó su hora
- **WHEN** `HORA_SALIDA` de una fila `Cierre` ya pasó respecto de la hora actual
- **THEN** esa fila no se resalta con el parpadeo (deja de aplicar la clase si la tenía)
