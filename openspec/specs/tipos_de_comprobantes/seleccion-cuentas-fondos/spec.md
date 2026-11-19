# seleccion-cuentas-fondos Specification

## Purpose

Define cómo el ABM de tipos de comprobantes (`tipos_de_comprobantes`) muestra y busca las cuentas de fondos en todas sus selecciones de cuenta, para que el usuario pueda elegir una cuenta por su código o por su nombre y la vea siempre como "código, descripción".

## Requirements

### Requirement: Los combos de cuenta muestran código y descripción
Los combos `CONTROL_FORM_10084107` ("Cuenta debe", campo `COD_CUENTA`) y `CONTROL_FORM_10084109` ("Cuenta haber", campo `COD_CUENTA_HABER`) SHALL mostrar cada opción, en la lista y en el valor seleccionado, con el `CODIGO_DESCRIPCION` ("<código>, <descripción>") que devuelve `PROC_GET_CUENTAS_FONDOS`.

#### Scenario: Opción con código y descripción
- **WHEN** el usuario despliega `CONTROL_FORM_10084107` y `PROC_GET_CUENTAS_FONDOS` devuelve la cuenta con `CODIGO` 11 y `DESCRIPCION` "PROVEEDOR A"
- **THEN** la opción se muestra como "11, PROVEEDOR A"

#### Scenario: Valor seleccionado con código y descripción
- **WHEN** el usuario elige una cuenta en `CONTROL_FORM_10084109`
- **THEN** el combo muestra como valor seleccionado el `CODIGO_DESCRIPCION` de esa cuenta

### Requirement: Búsqueda por código o por nombre en los combos de cuenta
`CONTROL_FORM_10084107` y `CONTROL_FORM_10084109` SHALL encontrar una cuenta escribiendo parte de su código o parte de su descripción.

#### Scenario: Búsqueda por código
- **WHEN** el usuario escribe "11" en `CONTROL_FORM_10084107`
- **THEN** el combo lista las cuentas de `PROC_GET_CUENTAS_FONDOS` cuyo `CODIGO_DESCRIPCION` contiene "11", entre ellas "11, PROVEEDOR A"

#### Scenario: Búsqueda por nombre
- **WHEN** el usuario escribe "PROVEEDOR" en `CONTROL_FORM_10084109`
- **THEN** el combo lista las cuentas cuyo `CODIGO_DESCRIPCION` contiene "PROVEEDOR"

### Requirement: Los buscadores de cuenta de Datos Adicionales muestran código y descripción
Los buscadores `CONTROL_FORM_10084139` ("Cuenta debe") y `CONTROL_FORM_10084140` ("Cuenta haber") SHALL mostrar el `CODIGO_DESCRIPCION` de la cuenta elegida en `BrowserCuentasFondos` y, al abrir un registro, el de la cuenta grabada en `COD_CUENTA_DEBE_2` / `COD_CUENTA_HABER_2` (vía `getCuentasFondoXCod` en `FORM_ONLOADRECORD`).

#### Scenario: Cuenta elegida en el buscador
- **WHEN** el usuario elige la cuenta "11, PROVEEDOR A" en `BrowserCuentasFondos` desde `CONTROL_FORM_10084139`
- **THEN** `CONTROL_FORM_10084139` muestra "11, PROVEEDOR A"

#### Scenario: Registro existente en el buscador
- **WHEN** el usuario abre un tipo de comprobante con `COD_CUENTA_HABER_2` cargado
- **THEN** `CONTROL_FORM_10084140` muestra el `CODIGO_DESCRIPCION` de esa cuenta

### Requirement: Se graba la clave de la cuenta
Las selecciones de cuenta SHALL seguir grabando `COD_CUENTA` de `CUENTAS_FONDOS` (en `COD_CUENTA`, `COD_CUENTA_HABER`, `COD_CUENTA_DEBE_2` y `COD_CUENTA_HABER_2`), y los tipos de comprobante existentes SHALL abrirse con las cuentas que tenían.

#### Scenario: Alta con cuenta elegida por código
- **WHEN** el usuario da de alta un tipo de comprobante eligiendo "11, PROVEEDOR A" en `CONTROL_FORM_10084107`
- **THEN** se graba en `COD_CUENTA` el `COD_CUENTA` de esa cuenta

#### Scenario: Registro existente en los combos
- **WHEN** el usuario abre un tipo de comprobante con `COD_CUENTA` y `COD_CUENTA_HABER` cargados
- **THEN** `CONTROL_FORM_10084107` y `CONTROL_FORM_10084109` muestran el `CODIGO_DESCRIPCION` de las cuentas grabadas
