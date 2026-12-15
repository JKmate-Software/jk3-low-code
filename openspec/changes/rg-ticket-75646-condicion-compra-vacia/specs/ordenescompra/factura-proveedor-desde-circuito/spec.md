## Purpose

Define cómo `abm/ordenescompra` en modalidad `FACTURACIONPROVEEDORES` (alias `abm/facturaproveedor`)
carga la pre-factura generada por el circuito de compras cuando alguno de sus datos opcionales viene
vacío, sin cortar la carga.

## ADDED Requirements

### Requirement: Carga de la pre-factura con condición de compra vacía
Al abrir el formulario con `COD_COMP_PROV_FACTURACION`, si el registro de `getSemiCompProveedor` trae
`COD_CONDICION_COMPRA` NULL o vacío, el formulario MUST NOT invocar `getCondCompraXCod` y SHALL dejar
el select `condicionCompra` sin selección, completando el resto de la carga (concepto, tipo de
comprobante, detalle) sin mostrar error.

#### Scenario: Pre-factura del circuito sin condición de compra
- **WHEN** el usuario abre `abm/facturaproveedor?COD_PROCESO=34&COD_COMP_PROV_FACTURACION=<cod>` y la
  pre-factura `<cod>` en `SEMI_COMPROBANTES_PROVEEDORES` tiene `COD_CONDICION_COMPRA` NULL
- **THEN** el formulario carga sin el error "The input string '' was not in a correct format", no
  se ejecuta `getCondCompraXCod` y `condicionCompra` queda vacío para que el usuario lo elija

#### Scenario: Grabar sin elegir la condición
- **WHEN** la pre-factura se cargó con `condicionCompra` vacío y el usuario intenta grabar sin
  elegirla
- **THEN** el formulario muestra "Debe seleccionar una condición de compra" y no graba

#### Scenario: Pre-factura con condición de compra
- **WHEN** la pre-factura tiene `COD_CONDICION_COMPRA` con valor
- **THEN** el formulario invoca `getCondCompraXCod` y selecciona esa condición en `condicionCompra`,
  igual que antes del cambio

### Requirement: Datos opcionales vacíos de la pre-factura no se cargan en sus selects
Cuando el registro de `getSemiCompProveedor` trae NULL o vacío en `COD_TIPO_COMPROBANTE`,
`COD_SUCURSAL` o `COD_CENTRO_COSTO`, el formulario MUST NOT seleccionar un ítem vacío en
`tipoCbte`, `sucursal` o `centroCosto` respectivamente. Para `COD_TIPO_COMPROBANTE` vacío SHALL aplicar
al select `tipoCbte` los filtros de factura del perfil (`COD_USUARIO_CAJA`, `MODULO`,
`TIPO_COMPROBANTE: 'Factura'`, `COD_PERFIL_FC`). Fuera de `FACTURACIONPROVEEDORES`, un
`NRO_COMPROBANTE` NULL o vacío MUST NOT cargarse en `NROTALONARIO`.

#### Scenario: Pre-factura sin sucursal ni centro de costo
- **WHEN** la pre-factura tiene `COD_SUCURSAL` y `COD_CENTRO_COSTO` NULL
- **THEN** `sucursal` y `centroCosto` quedan sin selección

#### Scenario: Pre-factura sin tipo de comprobante
- **WHEN** la pre-factura tiene `COD_TIPO_COMPROBANTE` NULL
- **THEN** `tipoCbte` queda sin selección y filtrado por los tipos de factura del perfil

#### Scenario: Pre-factura con todos los datos
- **WHEN** la pre-factura tiene tipo de comprobante, sucursal y centro de costo con valor
- **THEN** `tipoCbte`, `sucursal` y `centroCosto` se seleccionan con esos valores, igual que antes
  del cambio
