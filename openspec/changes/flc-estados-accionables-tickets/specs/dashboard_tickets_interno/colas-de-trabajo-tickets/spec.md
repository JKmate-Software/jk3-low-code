## Purpose

Le muestra al operador de soporte, de un vistazo, cuántos tickets tiene pendientes en cada próxima acción concreta (revisar, agendar, enviar presupuesto, facturar, etc.) y le permite saltar directo a esa lista con un click, en vez de tener que buscar o recordar qué tickets le faltan.

## ADDED Requirements

### Requirement: Contadores por cola de trabajo
El dashboard interno de tickets SHALL mostrar 7 contadores, cada uno con la cantidad de tickets que cumplen el criterio correspondiente, calculado sobre el último hito (`DET_RECLAMOS_CLIENTES`, el de mayor `FECHA_ORDEN`/`COD_MENSAJE_CLIENTE`) de cada reclamo:

| Contador | Criterio |
|---|---|
| Para revisar | Último resultado = `PARA REVISAR` |
| Para agendar | Último resultado = `PARA AGENDAR` |
| Para enviar presupuesto | Último resultado = `PARA ENVIAR PRESUPUESTO` |
| Presupuesto +10 días sin respuesta | Estado actual = `PRESUPUESTO PENDIENTE APROBACIÓN` y `FECHA_ORDEN` del último hito es anterior a `CURRENT_DATE - 10` |
| Pendiente confirmación cliente | Estado actual = `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` |
| Cancelados | Estado actual = `CANCELADO` |
| A facturar | Último resultado = `A FACTURAR` |

#### Scenario: Ticket recién creado sin tomar
- **WHEN** un reclamo tiene como último hito el resultado `PARA REVISAR` y ningún hito posterior
- **THEN** ese reclamo cuenta dentro del contador "Para revisar"

#### Scenario: Presupuesto enviado hace más de 10 días sin que el cliente responda
- **WHEN** el último hito de un reclamo tiene `COD_RESULTADO_RECLAMO` asociado al estado `PRESUPUESTO PENDIENTE APROBACIÓN` y su `FECHA_ORDEN` es anterior a `CURRENT_DATE - 10`
- **THEN** ese reclamo cuenta dentro del contador "Presupuesto +10 días sin respuesta"

#### Scenario: Ticket ya facturado no cuenta como pendiente
- **WHEN** el último hito de un reclamo tiene resultado `FACTURADO` (en vez de `A FACTURAR`)
- **THEN** ese reclamo NO cuenta dentro del contador "A facturar"

### Requirement: Click en un contador filtra la lista de tickets
Al presionar cualquiera de los 7 contadores, el sistema SHALL navegar a `abm/misTicketsInterno` (COD_PROCESO_SISTEMA 170421179) pasando el criterio correspondiente como filtro, de forma que la lista muestre exactamente los tickets contados en ese contador — ninguno de los 7 casos requiere un mecanismo de navegación distinto a los otros.

#### Scenario: Operador hace click en "Para agendar"
- **WHEN** el operador presiona el contador "Para agendar" con valor mayor a cero
- **THEN** se abre/navega a `abm/misTicketsInterno` mostrando únicamente los reclamos cuyo último resultado es `PARA AGENDAR`
