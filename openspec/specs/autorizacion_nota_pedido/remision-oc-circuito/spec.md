# remision-oc-circuito Specification

## Purpose

Define qué órdenes de compra lista la remisión de OC (formulario `autorizacion_nota_pedido` en modalidad
`REM_ORDEN_COMPRA`) según el circuito de compras de cada OC, y cómo informa al usuario cuando no hay OC
pendientes de remitir.

## Requirements

### Requirement: Autorización exigida solo si el circuito la prevé
`PROC_DET_REM_CIRCUITOS_COMPRAS` SHALL exigir `DET_COMPROBANTES_PROVEEDORES.COD_USUARIO_AUTORIZO IS NOT NULL`
solo cuando el tramo de `DET_CIRCUITOS_MODELOS` que llega al proceso de remisión parte de un proceso con
`PROCESOS.ES_PROCESO_AUTORIZACION = 1`. Si el proceso desde de ese tramo no es de autorización, SHALL listar
los renglones pendientes sin importar `COD_USUARIO_AUTORIZO`. El resto de los filtros no cambia.

#### Scenario: Circuito sin paso de autorización
- **WHEN** una OC del circuito modelo 27 "Circuito Compras Servicios" (tramo 30 Orden de compra → 32
  Remisión) tiene renglones con `CANTIDAD_PENDIENTE > 0`, `COD_USUARIO_AUTORIZO` nulo y la cabecera sin
  `COD_USUARIO_REMITIO`, y un usuario con `ESTACIONES_PROCESO_EJECUTA` del proceso 32 en la sucursal de la OC
  abre la remisión
- **THEN** `getRemisionDetCircuitoCompra` (`PROC_DET_REM_CIRCUITOS_COMPRAS`) carga esos renglones en
  `SEMI_DET_CIRCUITO_COMPRAS` y la grilla `ORDENES_COMPRAS` los muestra

#### Scenario: Circuito con paso de autorización y OC sin autorizar
- **WHEN** una OC del circuito modelo 37 "DESDE ORDEN DE COMPRA" (tramo 31 Autorización de OC → 32
  Remisión) tiene renglones pendientes con `COD_USUARIO_AUTORIZO` nulo
- **THEN** `PROC_DET_REM_CIRCUITOS_COMPRAS` no los carga en `SEMI_DET_CIRCUITO_COMPRAS`, igual que antes

#### Scenario: Circuito con paso de autorización y OC autorizada
- **WHEN** una OC de un circuito cuyo tramo a la remisión parte de un proceso de autorización (31, o 64
  "Autorización OC Tecnología" en el modelo 24) tiene renglones pendientes con `COD_USUARIO_AUTORIZO` cargado
- **THEN** `PROC_DET_REM_CIRCUITOS_COMPRAS` los carga en `SEMI_DET_CIRCUITO_COMPRAS`, igual que antes

#### Scenario: Firma sin cambios
- **WHEN** el FORM_ONLOAD de `abm/autorizacion_nota_pedido` invoca `getRemisionDetCircuitoCompra` con
  `COD_PROCESO_SISTEMA`, `P_COD_USUARIO`, `COD_PERFIL_FAC` y `COD_FILTRO_PEND_REM`
- **THEN** el SP devuelve `SEMI_ORDEN_COMPRA_FILTRO` como hasta ahora, sin parámetros nuevos

### Requirement: Grilla vacía informada como aviso, no como error
En modalidad `REM_ORDEN_COMPRA`, cuando el FORM_ONLOAD carga la grilla `ORDENES_COMPRAS` y
`getDetCircuitosComprasFormAutNotComp` no devuelve filas, el formulario SHALL mostrar con `BSAlert` el aviso
"No hay órdenes de compra pendientes de remitir para el perfil y filtro seleccionados." y no el mensaje
"Ocurrió un error al intentar cargar las ordenes de compras.". Los errores del webservice SHALL seguir
mostrándose con su detalle.

#### Scenario: Remisión sin OC pendientes
- **WHEN** el usuario abre la remisión desde Tareas Pendientes y `getDetCircuitosComprasFormAutNotComp`
  devuelve cero filas
- **THEN** se muestra el aviso "No hay órdenes de compra pendientes de remitir para el perfil y filtro
  seleccionados.", la grilla queda vacía y se sigue limpiando el filtro temporal
  (`borrarFiltrosTablaTempFiltro`)

#### Scenario: Error del webservice
- **WHEN** `getRemisionDetCircuitoCompra` o `getDetCircuitosComprasFormAutNotComp` fallan (callback de error)
- **THEN** el formulario muestra `BSAlert` con el detalle del error, como hoy

#### Scenario: Modalidades de autorización sin cambios
- **WHEN** el formulario se abre en modalidad `AUT_NOTA_PEDIDO` o `AUT_ORDEN_COMPRA`
- **THEN** su comportamiento ante grilla vacía no cambia

### Requirement: Unidades de stock y compra en la grilla de OC
`PROC_GET_DET_CIRCUITOS_COMPRAS` (webservice `getDetCircuitosComprasFormAutNotComp`) SHALL devolver, por cada
renglón, `UNIDAD_STOCK`, `UNIDAD_COMPRA`, `CLAVE_UNIDAD_STOCK` y `CLAVE_UNIDAD_COMPRA` del artículo (la clave
cae a la descripción de la unidad si no tiene `CLAVE_UNIDAD`), igual que en las bases de los clientes, en lugar
de la salida `UNIDAD`. El resto de la firma y los filtros no cambian.

#### Scenario: Renglón de artículo con unidades
- **WHEN** la grilla `ORDENES_COMPRAS` de `autorizacion_nota_pedido` carga un renglón de un artículo con
  `COD_UNIDAD_STOCK` y `COD_UNIDAD_COMPRA` cargados
- **THEN** las columnas `CLAVE_UNIDAD_STOCK` y `CLAVE_UNIDAD_COMPRA` muestran la clave de cada unidad

#### Scenario: Renglón de concepto de compra
- **WHEN** el renglón es de un concepto de compra (sin `COD_ARTICULO`)
- **THEN** las cuatro columnas de unidades vienen nulas y el renglón se lista igual
