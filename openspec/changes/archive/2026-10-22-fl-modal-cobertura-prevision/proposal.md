**Tarea JKmate:** #6447 -- Modal de selección de cobertura cuando hay más de una en llamada_dat_per

## Why

En `llamada_dat_per`, al elegir un contrato de previsión desde el browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut`, el procedure `CONSULTA_CO_TITULAR_FILTRTODOS` resuelve la `COD_COBERTURA` del contrato con un `SELECT FIRST 1` sobre `PLAN_SERV_SOC_COBERTURAS` (por `COD_PLAN_SERVICIO_SOCIAL`). Cuando el plan de servicio social del contrato tiene más de una `COD_COBERTURA` configurada, el sistema elige una arbitrariamente sin que el operador se entere, lo que puede asociar el contrato a una cobertura incorrecta (y en consecuencia a un plan de venta modelo y configuración de servicio social equivocados aguas abajo, en el paso que ya resuelve `fl-modal-plan-venta-modelo`).

## What Changes

- Al seleccionar en el browser un contrato cuyo plan de servicio social tiene más de una `COD_COBERTURA` configurada en `PLAN_SERV_SOC_COBERTURAS`, se muestra una modal de selección única con esas coberturas, antes de continuar con la resolución de plan de venta modelo ya existente (`PROC_LIST_PLANES_COBERTURA`).
- Si el plan de servicio social tiene una sola cobertura configurada (caso actual y mayoritario), el comportamiento no cambia: se resuelve automáticamente sin modal.
- Se agrega un nuevo stored procedure y webservice, de solo lectura, para listar las coberturas configuradas para un `COD_PLAN_SERVICIO_SOCIAL` dado (no se modifica `CONSULTA_CO_TITULAR_FILTRTODOS`, que sigue devolviendo la primera como hoy, para no alterar a otros consumidores del browser).
- Se agrega un nuevo control de modal en `llamada_dat_per` y se ajusta el evento `CONTROL_FORM_10038923_CLICK` para consultar ese webservice tras elegir el contrato, antes de la llamada ya existente a `PROC_LIST_PLANES_COBERTURA`: la `COD_COBERTURA` elegida por el operador (o la única disponible) reemplaza a `seleccionado.COD_COBERTURA` como entrada de ese paso siguiente, que continúa sin cambios.

## Capabilities

### New Capabilities
- `llamada_dat_per/seleccion-cobertura-prevision`: selección explícita de la cobertura cuando el plan de servicio social del contrato de previsión elegido tiene más de una configurada.

### Modified Capabilities
(ninguna — no se modifica el contrato de `CONSULTA_CO_TITULAR_FILTRTODOS` ni la capability `llamada_dat_per/seleccion-plan-venta-modelo-prevision`, que sigue recibiendo la `COD_COBERTURA` ya resuelta como siempre)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js` (evento del botón de búsqueda de contrato de previsión), inmediatamente antes del bloque que ya invoca `PROC_LIST_PLANES_COBERTURA`.
- **Tools MCP para el cambio estructural:** `crear_control` (modal nueva + sus controles internos), `crear_evento_control` (eventos de la modal), edición directa del `.js` existente para `CONTROL_FORM_10038923_CLICK`, `crear_webservice_desde_procedure` + `linkear_webservice_formulario` para el nuevo webservice.
- **Cambios de BD:** nuevo stored procedure de solo lectura que consulta `PLAN_SERV_SOC_COBERTURAS` x `COBERTURA` por `COD_PLAN_SERVICIO_SOCIAL` (script en `db-scripts/llamada_dat_per/pendientes/`). No se altera ningún objeto existente — en particular, no se reutilizan ni modifican `PROC_GET_COBERT_X_PLAN_SS` ni `PROC_COBERT_X_PLAN_SS` (preexistentes, documentado el motivo en `design.md`).
- **Dependencias nuevas a declarar:** el nuevo webservice en `dependencias/dependencias.json` de `100384994-llamada_dat_per` (mismo señalamiento preexistente que `fl-modal-plan-venta-modelo`: el formulario no declara ningún browser pese a usarlos — sigue fuera de alcance de este change).
