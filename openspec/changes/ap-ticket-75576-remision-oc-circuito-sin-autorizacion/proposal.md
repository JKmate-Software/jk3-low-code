**Ticket JKmate:** #75576 -- Error al hacerle una remisión a una OC

# Proposal

## Why

La remisión de órdenes de compra (`abm/remisionordendecompra`, alias de `abm/autorizacion_nota_pedido` en
modalidad `REM_ORDEN_COMPRA`) solo lista OC con renglones autorizados (`COD_USUARIO_AUTORIZO IS NOT NULL`),
aunque el circuito de compras no tenga un paso de autorización antes de la remisión. En Plenitud, el
"Circuito Compras Servicios" (modelo 27: Orden de compra → Remisión) dejó todas las OC trabadas: aparecen
pendientes en Tareas Pendientes, pero la remisión no encuentra ninguna y muestra "Ocurrió un error al
intentar cargar las ordenes de compras.". Soporte lo mitigó con datos y configuración (autorizó las OC
pendientes y activó la autorización automática de un usuario), pero cualquier otro usuario que cargue OC en
ese circuito vuelve a quedar bloqueado.

## What Changes

- `PROC_DET_REM_CIRCUITOS_COMPRAS` exige la autorización del renglón solo cuando el tramo del circuito que
  llega a la remisión parte de un proceso de autorización (`PROCESOS.ES_PROCESO_AUTORIZACION = 1`). En los
  circuitos sin ese paso (p. ej. Orden de compra → Remisión) lista las OC pendientes aunque no estén
  autorizadas. Misma firma y mismo resultado.
- El formulario `autorizacion_nota_pedido`, cuando la grilla de OC queda vacía al abrirse desde Tareas
  Pendientes, muestra un aviso informativo ("No hay órdenes de compra pendientes de remitir para el perfil y
  filtro seleccionados.") en lugar del mensaje de error. Los errores reales del webservice se siguen
  mostrando con su detalle.

## Capabilities

### New Capabilities
- `autorizacion_nota_pedido/remision-oc-circuito`: qué OC lista la remisión de órdenes de compra según el
  circuito de compras, y cómo informa la ausencia de OC pendientes.

### Modified Capabilities
<!-- Ninguna: no hay spec previa del formulario autorizacion_nota_pedido. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011559-autorizacion_nota_pedido/` (`abm/autorizacion_nota_pedido`,
  usado también por el alias `abm/remisionordendecompra`, 111161072). Hoy no está montado en DESARROLLO
  (VCS: SOLICITUD APROBADA): hay que tomarlo antes de implementar.
- **Eventos a modificar** (código de eventos existentes, editando el `.js` de `eventos/`; sin tools de
  estructura): FORM_ONLOAD (`COD_TIPO_EVENTO` 1000) y el evento de funciones (1030, función
  `cargarDatosEnGrilla`). Cierra con `compilar_y_previsualizar`.
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_DET_REM_CIRCUITOS_COMPRAS` (misma firma), en
  `db-scripts/autorizacion_nota_pedido/pendientes/`, con rollback previo. Sin cambios de esquema.
- **Consumidores (`JKMT_DONDE_SE_USA`)**: `abm/autorizacion_nota_pedido` (riesgo MEDIO): su FORM_ONLOAD usa
  `getRemisionDetCircuitoCompra`, que llama al SP. Solo cambia la lógica interna, no la firma.
- **Comportamiento por circuito (datos de Plenitud)**: los circuitos 22, 23, 24, 37 y 38 (tramo desde 31 o 64,
  autorización) quedan igual; el 27 (desde 30) y los 25 a 35 (desde 29, "Orden Compra Masiva") pasan a
  listar OC sin autorizar.
- **Sin cambios**: `PROC_SET_DET_REM_CIRC_COMPRAS` y `PROC_REMITIR_ORDENES_COMPRA` (no validan autorización);
  configuración de circuitos y usuarios (`ESTACIONES_PROCESO_EJECUTA.AUTORIZA_AUTOMATICO`).
- **Dependencias nuevas**: ninguna (`getRemisionDetCircuitoCompra` y `getDetCircuitosComprasFormAutNotComp`
  ya se usan en el formulario).
