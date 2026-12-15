# parametros-de-consulta Specification (delta)

## ADDED Requirements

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

## REMOVED Requirements

### Requirement: El combo ofrece todas las cuentas de fondo de la empresa

**Reason**: El cliente de Honduras pide expresamente el recorte a cuentas bancarias (decisión del
2026-09-21), que es lo contrario de lo que este requisito fijó el 2026-09-18 al revertir el change
`ap-librobanco-ajustes-combo-impresion-formato`. Con 1180 cuentas de fondo en la empresa 5 y solo 30
de tipo `Bancos`, el combo sin recorte es impracticable para el operador. El requisito se reemplaza
por "El combo ofrece solo cuentas bancarias bajo PRJ_HONDURAS", que conserva la conducta anterior
para el resto de los precompiladores en lugar de eliminarla.

**Migration**: Ninguna migración de datos. Bajo `PRJ_HONDURAS`, un operador que hoy consulta el libro
banco de una cuenta de tipo `Cajas`, `Otras`, `Valores` o `Tarjetas` desde `abm/LibroBanco` deja de
poder elegirla; esos movimientos siguen disponibles en los formularios `1002011621-movimientosfondos` y
`1111210224-ConsultaCaja`. Las instalaciones sin `PRJ_HONDURAS` no requieren ninguna acción: su conducta
queda cubierta por el nuevo requisito.
