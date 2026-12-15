# cuentas_fondos/seleccion-cuentas-por-codigo Specification

## Purpose

Define cómo el ABM de cuentas de fondos (`abm/cuentas_fondos`) muestra, busca y ordena las cuentas contables, NIF y de fondos en sus combos, para que el usuario pueda elegir una cuenta contable o de fondos tanto por su código como por su nombre.

## Requirements

### Requirement: Los combos de cuentas contables y de fondos muestran código y descripción
Los combos `COD_CUENTA_CONTABLE` (Imputación contable), `COD_CUENTA_FONDO` (Imputación de Fondos) y la columna `CONTROL_GRID_100842081_8` (Cuenta Dep.) de la grilla `CONTROL_FORM_100842081` SHALL mostrar cada opción, en la lista y en el valor seleccionado, con el texto `CODIGO_DESCRIPCION` ("<código>, <descripción>") que devuelve el SP de su DATASET. El combo `CONTROL_FORM_100381551` (Imputación contable NIFF) SHALL seguir mostrando `DESCRIPCION`, porque `PROC_GET_CUENTAS_NIF` no devuelve `CODIGO_DESCRIPCION`.

#### Scenario: Opción con código y descripción
- **WHEN** el usuario despliega `COD_CUENTA_FONDO` y existe en `PROC_GET_CUENTAS_FONDOS` la cuenta con `CODIGO` 11050501 y `DESCRIPCION` "CAJA GENERAL MEDELLIN"
- **THEN** la opción se muestra como "11050501, CAJA GENERAL MEDELLIN"

#### Scenario: Valor seleccionado con código y descripción
- **WHEN** el usuario elige una cuenta en `COD_CUENTA_CONTABLE`
- **THEN** el combo muestra como valor seleccionado el `CODIGO_DESCRIPCION` de esa cuenta en `PROC_GET_CUENTAS`

#### Scenario: Columna Cuenta Dep. de la grilla de usuarios
- **WHEN** el usuario edita la columna `CONTROL_GRID_100842081_8` de una fila de `CONTROL_FORM_100842081`
- **THEN** las opciones se muestran con el `CODIGO_DESCRIPCION` de `PROC_GET_CUENTAS_FONDOS`

#### Scenario: Combo NIF sigue con descripción
- **WHEN** el usuario despliega `CONTROL_FORM_100381551`
- **THEN** cada opción se muestra con la `DESCRIPCION` que devuelve `PROC_GET_CUENTAS_NIF`, como antes del cambio

### Requirement: Búsqueda por código o por nombre
Los combos `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y `CONTROL_GRID_100842081_8` SHALL encontrar una cuenta escribiendo parte de su código o parte de su descripción. `CONTROL_FORM_100381551` SHALL seguir buscando solo por descripción.

#### Scenario: Búsqueda por código
- **WHEN** el usuario escribe "1105" en `COD_CUENTA_FONDO`
- **THEN** el combo lista las cuentas de `PROC_GET_CUENTAS_FONDOS` cuyo `CODIGO_DESCRIPCION` contiene "1105", entre ellas "11050501, CAJA GENERAL MEDELLIN"

#### Scenario: Búsqueda por nombre
- **WHEN** el usuario escribe "MEDELLIN" en `COD_CUENTA_FONDO`
- **THEN** el combo lista las cuentas cuyo `CODIGO_DESCRIPCION` contiene "MEDELLIN"

#### Scenario: Combo NIF busca solo por nombre
- **WHEN** el usuario escribe parte de una descripción en `CONTROL_FORM_100381551`
- **THEN** el combo lista las cuentas de `PROC_GET_CUENTAS_NIF` cuya `DESCRIPCION` la contiene

### Requirement: Opciones ordenadas por descripción
Los 4 combos de cuentas (`COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO`, `CONTROL_FORM_100381551` y `CONTROL_GRID_100842081_8`) SHALL listar sus opciones ordenadas alfabéticamente por `DESCRIPCION` (no por código).

#### Scenario: Orden alfabético por descripción
- **WHEN** el usuario despliega `COD_CUENTA_CONTABLE` y existen las cuentas "401, ADELANTO DE COMISION" y "544, ACONTECIMIENTO SOCIAL"
- **THEN** "544, ACONTECIMIENTO SOCIAL" aparece antes que "401, ADELANTO DE COMISION"

#### Scenario: Combo NIF ordenado por descripción
- **WHEN** el usuario despliega `CONTROL_FORM_100381551`
- **THEN** las opciones de `PROC_GET_CUENTAS_NIF` aparecen ordenadas alfabéticamente por `DESCRIPCION`

### Requirement: Se graba la clave de la cuenta
Los combos SHALL seguir grabando la clave de la cuenta (`COD_CUENTA` en `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y `CUENTA_DEPOSITO` de `CUENTAS_FONDOS_USUARIOS`; `COD_CUENTA_NIF` en `COD_CUENTA_CONTABLE_NIF`), y los registros existentes de `CUENTAS_FONDOS` SHALL abrirse con la cuenta que tenían.

#### Scenario: Alta con cuenta elegida por código
- **WHEN** el usuario da de alta una cuenta de fondos eligiendo en `COD_CUENTA_CONTABLE` la opción "11050501, CAJA GENERAL MEDELLIN"
- **THEN** se graba en `CUENTAS_FONDOS.COD_CUENTA_CONTABLE` el `COD_CUENTA` de esa cuenta

#### Scenario: Registro existente
- **WHEN** el usuario abre una cuenta de fondos ya grabada con `COD_CUENTA_FONDO` y `COD_CUENTA_CONTABLE_NIF` cargados
- **THEN** `COD_CUENTA_FONDO` muestra el `CODIGO_DESCRIPCION` y `CONTROL_FORM_100381551` la `DESCRIPCION` de las cuentas grabadas

#### Scenario: Validación de imputación sin cambios
- **WHEN** el usuario graba una cuenta de fondos
- **THEN** la validación de imputación contable/de fondos de `FORM_SCRIPTS` se comporta igual que antes del cambio
