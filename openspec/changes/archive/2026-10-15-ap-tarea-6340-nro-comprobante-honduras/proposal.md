**Tarea JKmate:** #6340 -- ordenescompra (PRJ_HONDURAS): número de FC/NC/ND de proveedor en formato EEEPPP0NNNNNNNN

# Proposal

## Why

En Honduras, las facturas, notas de crédito y notas de débito de proveedor se grabaron siempre (desde
Delphi) en `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` con el formato `EEEPPP0NNNNNNNN` (15 dígitos sin
guiones, `LETRA = '0'`), que es el que esperan los reportes vía `FORMATO_COMPROBANTE_HONDURAS`
(`EEE-PPP-TT-NNNNNNNN`). El formulario web `ordenescompra`, único lugar donde hoy se ingresan
comprobantes de proveedor, no tiene rama para `PRJ_HONDURAS`: arma `L-PPPP-NNNNNNNN` /
`EEE-PPP-NNNNNNNN`, que la validación de largo rechaza o que no respeta el formato fiscal, y el control de
duplicados no encuentra lo cargado desde Delphi.

## What Changes

- Con `PRJ_HONDURAS` y modalidad `FACTURACIONPROVEEDORES`, `NOTACREDITO` o `NOTADEBITO`, el número del
  comprobante se arma como `LPAD(establecimiento,3) + LPAD(punto,3) + '0' + LPAD(correlativo,8)` a partir
  de las tres cajas del control `NROTALONARIO`.
- Ese número se usa en todos los caminos del formulario que validan, controlan existencia o graban el
  comprobante: validación (`ValidarNroComp`), botón "Validar número", control de existencia
  (`existefacturaProveedor`), grabado desde `btnGrabar` (`COMPROBANTES_PROVEEDORES`) y el encabezado
  semi temporal que arma `btnCerrar` (`SEMI_COMPROBANTES_PROVEEDORES`).
- En esas modalidades se graba `LETRA = '0'`, igual que Delphi.
- En las mismas condiciones, cada caja de `NROTALONARIO` se completa con ceros a la izquierda al perder el
  foco (establecimiento y punto a 3, correlativo a 8), solo si contiene únicamente dígitos y no supera ese
  largo.
- Orden de compra y nota de pedido, y el resto de los países, no cambian.
- No se modifica el motor (`site.js`) ni la base de datos.

## Capabilities

### New Capabilities
- `ordenescompra/numero-comprobante-proveedor-honduras`: formato con que se valida, controla y graba el
  número de FC/NC/ND de proveedor en Honduras.

### Modified Capabilities
- (ninguna)

## Impact

- **Código/formulario afectado:**
  - `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js` (`validarAntesDeGuardar`,
    `validarNroComprobante`, `existeFacturaCompras`, `grabarFacturaProveedor`, funciones auxiliares
    nuevas y manejadores `blur` de las cajas de `NROTALONARIO`).
  - `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-100201020-BTNCERRAR_CLICK.js` (encabezado
    semi temporal de FC/NC/ND desde `btnCerrar`: `insSemiComprteProv` → `PROC_INSERTAR_SEMI_CTE_PROV` y
    `setSemiComprteProveedores` → `PROC_SET_SEMI_PROV_UPD`, ambos sobre `SEMI_COMPROBANTES_PROVEEDORES`).
  - `BTNVALIDARNUMERO_CLICK` no cambia (usa `validarNroComprobante`).
- **Tools MCP para el cambio estructural:** ninguna; solo se editan eventos existentes (`.js`), luego
  `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema ni de SPs. `PROC_CTRL_NRO_COMPPROV` (webservice
  `ValidarNroComp`) no aplica máscara para Honduras y controla duplicados por proveedor + número + tipo;
  `FORMATO_COMPROBANTE_HONDURAS` ya formatea el número de 15 dígitos.
- **Dependencias nuevas en `dependencias.json`:** ninguna (los webservices usados ya están en uso).
