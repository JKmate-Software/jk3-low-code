# parametros-de-consulta Specification

## Purpose

Define qué cuentas puede elegir el operador del formulario `abm/LibroBanco` para consultar su libro
banco, y qué controles de la pantalla recortan esa consulta.

## Requirements

### Requirement: El combo ofrece solo cuentas bancarias bajo PRJ_HONDURAS

El combo `ddlcodcuentabanco` ("Cuentas de Bancos", `COD_PROCESO_SISTEMA_CONTROL` `10080812`) SHALL
ofrecer únicamente las cuentas de fondo con `CUENTAS_FONDOS.TIPO_CUENTA = 'Bancos'` de la empresa
seleccionada **cuando existe el precompilador `PRJ_HONDURAS`** en `TABLA_PRECOMPILADORES`. Bajo ese
precompilador, las cuentas de tipo `Cajas`, `Otras`, `Valores` y `Tarjetas` NO SHALL aparecer en el
combo y, por lo tanto, NO SHALL ser consultables desde `abm/LibroBanco`.

Cuando el precompilador `PRJ_HONDURAS` NO existe, el combo SHALL seguir ofreciendo **todas** las
cuentas de fondo de la empresa seleccionada, cualquiera sea su tipo.

El origen de datos del combo SHALL seguir siendo el procedure `PROC_GET_CUENTA_FONDO_X_COD_EMP`, que
recibe la empresa por parámetro. El recorte por tipo de cuenta SHALL resolverse dentro de ese
procedure, no en el `DATASET` del control ni en el JavaScript del formulario: ni el `DATASET` ni
`CargarCuentasBanco()` SHALL contener lógica de tipo de cuenta o de precompilador.

La firma de `PROC_GET_CUENTA_FONDO_X_COD_EMP` SHALL mantenerse sin cambios: un parámetro de entrada
`COD_EMPRESA` y las columnas de salida `COD_CUENTA` y `CODIGO_DESCRIPCION`.

El combo tampoco SHALL recortar por la asociación usuario↔cuenta de `CUENTAS_FONDOS_USUARIOS`:
cualquier operador con acceso al formulario ve todas las cuentas bancarias de la empresa elegida. La
habilitación por usuario se resuelve por el permiso de acceso al formulario, no por el contenido del
combo.

#### Scenario: La empresa tiene cuentas de fondo de varios tipos y el precompilador es PRJ_HONDURAS

- **WHEN** existe la fila `PRJ_HONDURAS` en `TABLA_PRECOMPILADORES`, el operador abre
  `abm/LibroBanco`, elige una empresa en `ddlcod_empresa` (`10080897`) y despliega
  `ddlcodcuentabanco`
- **THEN** el combo lista solo las cuentas que `PROC_GET_CUENTA_FONDO_X_COD_EMP` devuelve para esa
  empresa con `TIPO_CUENTA = 'Bancos'`
- **AND** cada opción se identifica con `COD_CUENTA` como valor y `CODIGO_DESCRIPCION` como texto
- **AND** ninguna cuenta de tipo `Cajas`, `Otras`, `Valores` o `Tarjetas` aparece como opción

#### Scenario: La empresa no tiene ninguna cuenta bancaria

- **WHEN** existe `PRJ_HONDURAS` y la empresa elegida tiene cuentas de fondo, pero ninguna con
  `TIPO_CUENTA = 'Bancos'`
- **THEN** `ddlcodcuentabanco` no ofrece ninguna cuenta para consultar
- **AND** el formulario NO muestra ningún error propio por esa situación: al presionar "Actualizar"
  sin cuenta elegida avisa "Debe seleccionar una cuenta de banco." igual que en cualquier otro caso

#### Scenario: Una cuenta bancaria no asociada al operador sigue siendo consultable

- **WHEN** la empresa elegida tiene una cuenta con `TIPO_CUENTA = 'Bancos'` que no está asociada al
  usuario autenticado en `CUENTAS_FONDOS_USUARIOS`
- **THEN** esa cuenta SÍ aparece en `ddlcodcuentabanco` y el operador puede consultar sus movimientos

#### Scenario: Sin el precompilador PRJ_HONDURAS el combo no se recorta

- **WHEN** NO existe la fila `PRJ_HONDURAS` en `TABLA_PRECOMPILADORES` y el operador despliega
  `ddlcodcuentabanco` con una empresa elegida
- **THEN** el combo lista todas las cuentas de fondo de esa empresa, incluidas las de tipo `Cajas`,
  `Otras`, `Valores` y `Tarjetas`
- **AND** el resultado es idéntico al que devolvía `PROC_GET_CUENTA_FONDO_X_COD_EMP` antes de este
  change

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
