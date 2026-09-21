# parametros-de-consulta Specification

## Purpose

Define qué cuentas puede elegir el operador del formulario `abm/LibroBanco` para consultar su libro
banco, y qué controles de la pantalla recortan esa consulta.

## Requirements

### Requirement: El combo ofrece todas las cuentas de fondo de la empresa

El combo `ddlcodcuentabanco` ("Cuentas de Bancos", `COD_PROCESO_SISTEMA_CONTROL` `10080812`) SHALL
ofrecer **todas** las cuentas de fondo de la empresa seleccionada, cualquiera sea su tipo. El
formulario NO SHALL recortar el combo por tipo de cuenta: una cuenta de caja, de valores o de
tarjeta es tan consultable como una bancaria.

El origen de datos del combo SHALL ser el procedure `PROC_GET_CUENTA_FONDO_X_COD_EMP`, que recibe la
empresa por parámetro.

El combo tampoco SHALL recortar por la asociación usuario↔cuenta de `CUENTAS_FONDOS_USUARIOS`:
cualquier operador con acceso al formulario ve todas las cuentas de fondo de la empresa elegida. La
habilitación por usuario se resuelve por el permiso de acceso al formulario, no por el contenido del
combo.

#### Scenario: La empresa tiene cuentas de fondo

- **WHEN** el operador abre `abm/LibroBanco`, elige una empresa en `ddlcod_empresa` y despliega
  `ddlcodcuentabanco`
- **THEN** el combo lista las cuentas que `PROC_GET_CUENTA_FONDO_X_COD_EMP` devuelve para esa empresa
- **AND** cada opción se identifica con `COD_CUENTA` como valor y `CODIGO_DESCRIPCION` como texto

#### Scenario: Existe una cuenta de fondo no bancaria

- **WHEN** la empresa elegida tiene cuentas de fondo que no son de tipo banco (caja, valores,
  tarjeta)
- **THEN** esas cuentas SÍ aparecen en `ddlcodcuentabanco` y el operador puede consultar sus
  movimientos

#### Scenario: Una cuenta no asociada al operador sigue siendo consultable

- **WHEN** la empresa elegida tiene una cuenta que no está asociada al usuario autenticado en
  `CUENTAS_FONDOS_USUARIOS`
- **THEN** esa cuenta SÍ aparece en `ddlcodcuentabanco` y el operador puede consultar sus movimientos

### Requirement: El combo de cuentas respeta la empresa seleccionada

El combo `ddlcodcuentabanco` SHALL mostrar solo cuentas de la empresa seleccionada en
`ddlcod_empresa` (`10080897`) —pasándola como parámetro de entrada de
`PROC_GET_CUENTA_FONDO_X_COD_EMP`, no como filtro posterior sobre su salida— y SHALL refrescar su
contenido cuando esa selección cambia, mediante el evento `DDLCOD_EMPRESA_CHANGE` y la función
`CargarCuentasBanco()`.

`CargarCuentasBanco()` SHALL limitarse a leer la `COD_EMPRESA` y asignar el filtro del combo. NO
SHALL ejecutar ninguna llamada al servidor cuyo resultado se descarte.

#### Scenario: El operador cambia de empresa

- **WHEN** el operador cambia el valor de `ddlcod_empresa`
- **THEN** `ddlcodcuentabanco` vuelve a resolverse filtrando por la nueva `COD_EMPRESA`
- **AND** las cuentas de la empresa anterior dejan de estar disponibles

#### Scenario: No hay empresa seleccionada

- **WHEN** `ddlcod_empresa` está en su opción vacía ("---Seleccionar---")
- **THEN** `ddlcodcuentabanco` no ofrece cuentas para consultar

### Requirement: La consulta exige cuenta y rango de fechas

Antes de traer datos, el formulario SHALL validar que haya una cuenta elegida en
`ddlcodcuentabanco` y un rango completo en `txtfechadesde` / `txtfechahasta`, con fecha desde menor
o igual a fecha hasta. Cuando la validación falla, SHALL avisar con `BSAlert` y NO SHALL ejecutar la
consulta.

#### Scenario: Falta la cuenta

- **WHEN** el operador presiona "Actualizar" sin elegir cuenta en `ddlcodcuentabanco`
- **THEN** el formulario muestra "Debe seleccionar una cuenta de banco." y no consulta

#### Scenario: Rango de fechas invertido

- **WHEN** el operador ingresa una fecha desde posterior a la fecha hasta
- **THEN** el formulario muestra "La fecha desde no puede superar a la fecha hasta." y no consulta

### Requirement: Los controles de recorte de la pantalla son los que el formulario usa

La pantalla NO SHALL exponer controles de filtro que ningún evento del formulario lea. El checkbox
`chkcomprobante` (`10080808`) SHALL seguir determinando el `TIPO_CONCEPTO_ENTRA` que se envía al
imprimir el listado (`1` tildado, `2` destildado).

#### Scenario: El checkbox huérfano ya no está

- **WHEN** el operador abre `abm/LibroBanco`
- **THEN** no existe en pantalla el checkbox "Movimiento" (`chkmovimiento`, `10080807`), que ningún
  evento leía
- **AND** el checkbox "Comprobante" (`chkcomprobante`) sigue presente y operativo

#### Scenario: El checkbox de comprobante sigue afectando la impresión

- **WHEN** el operador destilda "Comprobante" y presiona "Imprimir"
- **THEN** el reporte se pide con `TIPO_CONCEPTO_ENTRA` = `2`
