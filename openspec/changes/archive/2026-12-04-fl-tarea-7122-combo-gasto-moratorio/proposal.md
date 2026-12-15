**Tarea JKmate:** #7122 -- Corregir regresión de la #7099 en Martínez: cobro con punitorio falla por COD_GASTO inexistente (CONDICION_IMPUESTO null)
**Ticket JKmate:** #75522 -- Error en cobranza (no se ve reflejado el punitorio)

# Proposal

## Why

Tras desplegar la #7099 en Organización Martínez, cobrar desde Imputación y Facturación (`abm/imputyfacturacion`) una
cuota sin factura con punitorio falla con `validation error for column "DET_COMPROBANTES_GASTOS"."CONDICION_IMPUESTO",
value "*** null ***"` (`PROC_INSERT_DETCOMP_GASTO` <- `PROC_PROCESAR_PAGOS_YF_DET_COMP` <- `PROC_PROCESAR_PAGOS_YF`).
La causa es de origen: el combo `SelectCatClientePun` ("Cat. Cliente Moratorio") se carga con categorías de gasto
(`PROC_GET_CAT_GAST_X_PERF`, valor `COD_CAT_GASTO`) y ese valor viaja como `COD_GASTO` a `setProcesarPagosYF`, que lo usa
contra `GASTOS.COD_GASTO` (`PROC_INSERT_DETCOMP_GASTO`, `GENND`, `GENNDCOM`; FK `DET_COMPROBANTES_GASTOS.COD_GASTO` ->
`GASTOS`). Solo funciona donde categoría y gasto comparten código: en PLENITEST coinciden (2 y 2) y por eso la #7099 no
lo detectó. En Martínez `GASTOS` estaba vacía; como contingencia se dieron de alta gasto y categoría con el mismo código.

## What Changes

- `abm/imputyfacturacion`: el cajero elige primero la categoría de gasto (combo `SelectCatClientePun`, categorías del
  perfil, como hoy) y después el gasto en un combo nuevo `SelectGastoPun` ("Gasto Moratorio") con los gastos de esa
  categoría. Si la categoría tiene un solo gasto, se selecciona solo. `COD_GASTO` pasa a llevar el gasto elegido.
- Con punitorio mayor a 0, el formulario no deja cobrar sin gasto elegido y avisa si la categoría no tiene gastos
  cargados.
- Con interés prorrateado (`PRJ_TEPIC`) los dos combos siguen ocultos y no se envía `COD_GASTO`, como hoy.
- SP y webservice nuevos `PROC_GET_GASTOS_X_CAT_GASTO` (gastos de una categoría) para cargar el combo nuevo.
- `PROC_PROCESAR_PAGOS_YF`: con punitorio en el cobro, si llega un `COD_GASTO` que no existe en `GASTOS` rechaza el cobro
  con `RESULTADO` 0 y un mensaje claro, antes de cualquier escritura. Misma firma.
- La firma de `setProcesarPagosYF` no cambia.

## Capabilities

### New Capabilities
- `imputyfacturacion/seleccion-gasto-moratorio`: cómo elige el cajero el gasto de moratorio (categoría -> gasto) en
  Imputación y Facturación y qué valor se envía al procesar el cobro.

### Modified Capabilities
- `imputyfacturacion/punitorio-gastos-cobro`: requirement nuevo "Gasto de moratorio existente" (rechazo de un
  `COD_GASTO` inexistente con punitorio, antes de grabar).

## Impact

- **Formulario:** `JK3-ADA/Forms/1111111704-imputyfacturacion/` (tomado). Control nuevo `SelectGastoPun` (SELECT 15)
  junto a `SelectCatClientePun`; evento `change` nuevo en `SelectCatClientePun`; `eventos/1111111704-FORM_SCRIPTS.js`
  (`CargarGastos`, función nueva de carga de gastos, validación y armado de `COD_GASTO` en las dos llamadas: validación
  y proceso).
- **Tools MCP:** `crear_control`, `mover_control`/`modificar_control` (ORDEN), `crear_evento_control`,
  `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. SP nuevo `PROC_GET_GASTOS_X_CAT_GASTO`; `CREATE OR ALTER` de `PROC_PROCESAR_PAGOS_YF`
  (misma firma). Scripts en `db-scripts/imputyfacturacion/pendientes/`.
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservice `PROC_GET_GASTOS_X_CAT_GASTO` (lo linkea
  `crear_webservice_desde_procedure`).
- **Consumidores de `PROC_PROCESAR_PAGOS_YF` (`JKMT_DONDE_SE_USA`)**, cambio de lógica interna con misma firma (riesgo
  MEDIO):
  - `abm/imputyfacturacion`, `FORM_SCRIPTS`, vía `setProcesarPagosYF` (riesgo MEDIO): pasa a rechazar un `COD_GASTO`
    inexistente cuando hay punitorio. Es el formulario que se corrige en este change.
  - `abm/movimientosfondos`, `FORM_SCRIPTS`, vía `setProcesarPagosYF` (riesgo MEDIO, probable falso positivo): solo las
    versiones de 2023 del evento llaman al webservice; la vigente (2026-04-30) no lo usa.
- **Otros clientes:** donde categoría y gasto no comparten código, hoy el cobro con punitorio falla con error de base
  (o factura con el gasto equivocado si el código de la categoría coincide con otro gasto). Con el change, el formulario
  manda un gasto real.
- **Despliegue en Martínez:** paquete con el formulario y los dos SP; la verificación previa revisa que cada categoría
  de los perfiles tenga al menos un gasto.
