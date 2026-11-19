**Tarea JKmate:** #6428 -- Modal de selección cuando hay mas de un plan de venta modelo en llamada_dat_per

## Why

En `llamada_dat_per`, al elegir un contrato de previsión desde el browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut`, el procedure `CONSULTA_CO_TITULAR_FILTRTODOS` resuelve el `COD_PLAN_VENTA_MODELO` de la cobertura con un `SELECT FIRST 1` sobre `COBERTURA_PLAN_MODELO`. Cuando una misma `COD_COBERTURA` tiene más de un plan de venta modelo configurado, el sistema elige uno arbitrariamente sin que el operador se entere de que había otras opciones, lo que puede asociar el contrato a un plan incorrecto.

## What Changes

- Al seleccionar en el browser un contrato cuya cobertura tiene más de un `COD_PLAN_VENTA_MODELO` configurado en `COBERTURA_PLAN_MODELO`, se muestra una modal de selección única con esas opciones antes de continuar el flujo de alta de beneficiario/titular.
- Si la cobertura tiene un solo plan configurado (caso actual y mayoritario), el comportamiento no cambia: se resuelve automáticamente sin modal.
- Se agrega un nuevo stored procedure y webservice para listar los planes de venta modelo configurados para una `COD_COBERTURA` dada (no se modifica `CONSULTA_CO_TITULAR_FILTRTODOS`, que sigue devolviendo el primero como hoy, para no alterar a otros consumidores del browser).
- Se agrega un nuevo control de modal en `llamada_dat_per` y se ajusta el evento `CONTROL_FORM_10038923_CLICK` para consultar ese webservice tras elegir el contrato, y usar el plan elegido por el operador (o el único disponible) en `jsonPrevision`, `COD_PLAN_VENTA_MODELO_PREV` y el resto del flujo (`abrirModalNuevoTitular`/`logicaPrevision`).

## Capabilities

### New Capabilities
- `llamada_dat_per/seleccion-plan-venta-modelo-prevision`: selección explícita del plan de venta modelo cuando la cobertura del contrato de previsión elegido tiene más de uno configurado.

### Modified Capabilities
(ninguna — no se modifica el contrato de `CONSULTA_CO_TITULAR_FILTRTODOS` ni otra capability existente)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js` (evento del botón de búsqueda de contrato de previsión).
- **Tools MCP para el cambio estructural:** `crear_control` (modal nueva + sus controles internos), `crear_evento_control` (eventos de la modal), edición directa del `.js` existente para `CONTROL_FORM_10038923_CLICK`, `crear_webservice_desde_procedure` + `linkear_webservice_formulario` para el nuevo webservice.
- **Cambios de BD:** nuevo stored procedure de solo lectura que consulta `COBERTURA_PLAN_MODELO` x `PLANES_VENTAS_MODELOS` por `COD_COBERTURA` (script en `db-scripts/llamada_dat_per/pendientes/`). No se altera ningún objeto existente.
- **Dependencias nuevas a declarar:** el nuevo webservice en `dependencias/dependencias.json` de `100384994-llamada_dat_per` (hoy sin browsers declarados pese a que el evento ya usa `BrowsersJKMT.Iniciar` con `buscarContratosPrenecesidad`/`_fut` — fuera de alcance de este change, se señala para que el desarrollador decida si linkearlos aparte).
