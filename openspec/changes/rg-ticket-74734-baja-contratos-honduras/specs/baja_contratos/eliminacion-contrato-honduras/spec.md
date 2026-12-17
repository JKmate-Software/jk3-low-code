## Purpose

Permite a los clientes con el precompilador `PRJ_HONDURAS` eliminar un contrato desde el formulario
web Baja de Contratos (`abm/baja_contratos`), liberando la parcela y sus lugares y dejando un registro
de auditoría consultable de cada eliminación.

## ADDED Requirements

### Requirement: Controles visibles en la rama Honduras
Con `PRJ_HONDURAS`, el `onLoad` del formulario 100384986 SHALL mostrar solo `txtCli`, el botón Buscar
por cliente (`CONTROL_FORM_10038766`), `txtPro`, el botón Buscar por propuesta (`CONTROL_FORM_10038768`),
`txtCon`, `DESCRIPCION`, `txtFecCon`, `stEstadoPropuesta`, `stTipoPropuesta`, `ddlEstLug`, `ddlEstPar`,
`ddlMotivoBajaContrato`, `txtObs` y Grabar (`CONTROL_FORM_10038791`), y SHALL ocultar el resto de los
controles de datos (`txtImpCancelar`, `chkGenDes`, `ddlCatDes`, `txtMon`, `chkDesPag`, `txtHoraBaja`,
`txtFecCom`, `ddlPerFac`, `chkLibFol`, `ddlTipComNC`, `ddlTalNC`, `TIPO_COMP_REG`, `TALONARIO_REG`,
`ddlEstCon`, `ddlEstCre`, `ddlEstPlaVen`, `ddlEstPro`, `ddlMotNotCre`, `ddlCategoriaMensaje`,
`stCantidadLugaresVendidos`, `stCantidadLugaresLibres`, `stCantLugaresOcupados`).
Sin `PRJ_HONDURAS`, `stEstadoPropuesta` y `stTipoPropuesta` SHALL quedar ocultos y el resto de los
controles SHALL comportarse igual que antes del change.

#### Scenario: Apertura con PRJ_HONDURAS
- **WHEN** un usuario abre Baja de Contratos en una base con `PRJ_HONDURAS`
- **THEN** ve solo los controles listados como visibles y no ve los de NC, talonarios, perfil de facturación, descuentos ni los demás estados

#### Scenario: Apertura sin PRJ_HONDURAS
- **WHEN** un usuario abre Baja de Contratos en una base sin `PRJ_HONDURAS` (por ejemplo, con `PRJ_TEPIC`)
- **THEN** no ve `stEstadoPropuesta` ni `stTipoPropuesta` y el resto del formulario se ve igual que antes del change

### Requirement: Estado y tipo de la propuesta del contrato
Al seleccionar un contrato, sea por cliente (`buscarClienteSAC` → `buscarContratosTitular`) o por
propuesta (`buscarPropuestaxLegajo` → `PROC_GET_CONTRATO_X_PROPUESTA`), el formulario SHALL mostrar en
`stEstadoPropuesta` el estado de la propuesta y en `stTipoPropuesta` el tipo de contrato, de solo
lectura. `limpiarForm()` SHALL vaciarlos.

#### Scenario: Contrato elegido por cliente
- **WHEN** el usuario busca por cliente y elige un contrato en `buscarContratosTitular`
- **THEN** `stEstadoPropuesta` muestra `ESTADO_PROPUESTA` y `stTipoPropuesta` muestra `TIPO_CONTRATO` del contrato elegido

#### Scenario: Contrato elegido por propuesta
- **WHEN** el usuario busca por propuesta y `PROC_GET_CONTRATO_X_PROPUESTA` devuelve el contrato
- **THEN** `stEstadoPropuesta` y `stTipoPropuesta` muestran el estado de la propuesta y el tipo de contrato devueltos

### Requirement: Validaciones de pantalla antes de eliminar
Con `PRJ_HONDURAS`, Grabar SHALL exigir contrato (`txtCon`), estado de lugar (`ddlEstLug`), estado de
parcela (`ddlEstPar`) y observación (`txtObs`, no vacía) antes de llamar a cualquier webservice, con un
`BSAlert` que indique el dato faltante. Luego SHALL ejecutar `PROC_CTRL_MSG_CONTRATO_BAJA` igual que la
rama genérica (bloquea si algún aviso trae `CONTINUAR = 0`, pide confirmación si hay avisos) y, antes de
eliminar, SHALL pedir confirmación con el número de contrato.

#### Scenario: Falta la observación
- **WHEN** el usuario presiona Grabar con contrato y estados elegidos pero `txtObs` vacío
- **THEN** ve un aviso pidiendo la observación y no se llama a ningún webservice

#### Scenario: Aviso bloqueante
- **WHEN** `PROC_CTRL_MSG_CONTRATO_BAJA` devuelve un aviso con `CONTINUAR = 0`
- **THEN** el usuario ve el mensaje y el contrato no se elimina

#### Scenario: Cancela la confirmación
- **WHEN** el usuario responde que no a "¿Confirma eliminar el contrato Nro X?"
- **THEN** no se llama a `PROC_DEL_CONTRATO_HONDURAS` y no se modifica nada

### Requirement: Validaciones de negocio de la eliminación
`PROC_DEL_CONTRATO_HONDURAS` SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR` claro, sin modificar
datos, cuando:
- falta `P_COD_CONTRATO`, `P_COD_ESTADO_LUGAR`, `P_COD_ESTADO_PARCELA`, `P_COD_USUARIO` u
  `P_OBSERVACIONES` (vacía o solo espacios);
- el contrato no existe;
- `P_COD_MOTIVO_BAJA` llega vacío y `MOTIVOS_BAJAS_CONTRATOS` tiene al menos un motivo;
- el estado de lugar no está en `ESTADOS_LUGARES` con `DISPONIBLE_VENTA = 1`;
- el estado de parcela no está en `ESTADOS_PARCELA` con `DISPONIBLE_VENTA = 1`, `PERMANENTE = 1` y
  `ASOCIADO_A_PERSONA`, `ASOCIADO_A_CONTACTO`, `ASOCIADO_A_VENDEDOR` y `ASOCIADO_A_ENTIDAD` en 0;
- algún lugar del contrato (`CONTRATOS_LUGAR`) tiene inhumaciones (`LUGAR_INHUMACION`);
- el contrato tiene títulos vigentes (`TITULO` con `COD_MOTIVO_REIMPRESION IS NULL`);
- el contrato tiene cuotas pagadas (`CONTRATOS.COD_PLAN_VENTA` → `PLANES_VENTAS_CREDITOS` → `CREDITOS`
  con `ANULADO = 0` → `CUOTAS` con `FECHA_PAGO IS NOT NULL` y `ANULADO = 0`), o cuotas periódicas
  pagadas por `CONTRATOS.COD_CONFIGURACION`.

#### Scenario: Contrato con inhumaciones
- **WHEN** se intenta eliminar un contrato cuyo lugar tiene una fila en `LUGAR_INHUMACION`
- **THEN** `RESULTADO = 0`, el mensaje indica que hay inhumaciones y el contrato, la parcela y los lugares no cambian

#### Scenario: Contrato con cuotas pagadas
- **WHEN** se intenta eliminar un contrato cuyo crédito (por `CONTRATOS.COD_PLAN_VENTA`) tiene una cuota con `FECHA_PAGO` y `ANULADO = 0`
- **THEN** `RESULTADO = 0`, el mensaje indica que hay cuotas pagadas y no se modifica nada

#### Scenario: Motivo sin motivos cargados
- **WHEN** `MOTIVOS_BAJAS_CONTRATOS` está vacía y se elimina sin motivo, con observación
- **THEN** la eliminación sigue y el registro de auditoría queda con motivo vacío

#### Scenario: Motivo con motivos cargados
- **WHEN** `MOTIVOS_BAJAS_CONTRATOS` tiene motivos y se elimina sin elegir motivo
- **THEN** `RESULTADO = 0` con un mensaje que pide el motivo de baja

### Requirement: Eliminación del contrato y liberación de la parcela
Si pasa las validaciones, `PROC_DEL_CONTRATO_HONDURAS` SHALL, en la misma transacción y en este orden:
registrar la auditoría (ver requirement siguiente); tomar la primera parcela del contrato en
`CONTRATOS_LUGAR` con `FECHA_BAJA IS NULL` y, si existe, pasar todos sus lugares (`LUGAR`) al estado de
lugar elegido, insertar una fila en `HIST_ESTADOS_PARCELAS` y actualizar `PARCELA` al estado de parcela
elegido con `PERSONA_ASOCIADA`, `COD_VENDEDOR_ASOCIADO`, `COD_CONTACTO_ASOCIADO`,
`COD_ENTIDAD_ASOCIADA` y `FECHA_VIGENCIA_ESTADO` en NULL; y por último borrar la fila de `CONTRATOS`.
SHALL devolver `RESULTADO = 1`. No SHALL borrar `PLANES_VENTAS`, `CREDITOS` ni
`CONFIG_CUOTAS_PERIODICAS`. Cualquier error de la base (por ejemplo, una FK sin cascada) SHALL
propagarse sin capturar, deshaciendo todo.

#### Scenario: Eliminación exitosa
- **WHEN** se elimina un contrato sin impedimentos, con estado de lugar L y estado de parcela P
- **THEN** los lugares de su parcela quedan en L, la parcela queda en P sin datos asociados, hay una fila nueva en `HIST_ESTADOS_PARCELAS`, el contrato ya no existe en `CONTRATOS` y el formulario muestra "Contrato eliminado correctamente." y se limpia

#### Scenario: Falla el borrado por una FK
- **WHEN** el `DELETE` de `CONTRATOS` falla por una tabla relacionada sin cascada
- **THEN** el usuario ve el error de la base y ni la parcela, ni los lugares, ni la auditoría quedan modificados

### Requirement: Registro de auditoría de la eliminación
Antes del borrado, `PROC_DEL_CONTRATO_HONDURAS` SHALL insertar una fila en `CONTRATOS_ELIMINADOS` con:
`COD_CONTRATO`, `COD_PROPUESTA`, `DESCRIPCION`, `FECHA_CONTRATO`, `COD_TIPO_CONTRATO`,
`COD_ESTADO_CONTRATO`, `IMPORTE_CONTRATO`, `TITULARES` (nombres de `CONTRATOS_CLIENTES` por `ORDEN`),
`COD_PARCELA`, `LEGAJO_PARCELA`, `COD_ESTADO_PARCELA_ANT`, `COD_ESTADO_PARCELA_NUEVO`, `LUGARES`
(nivel, lugar y estado anterior de cada lugar de la parcela), `COD_ESTADO_LUGAR_NUEVO`,
`COD_MOTIVO_BAJA`, `OBSERVACIONES`, `COD_USUARIO` y `FECHA_HORA`. La fila de `HIST_ESTADOS_PARCELAS`
SHALL llevar en `OBSERVACIONES` "Baja de contrato Nro <COD_CONTRATO> - Propuesta <COD_PROPUESTA>".

#### Scenario: Auditoría consultable después del borrado
- **WHEN** se elimina el contrato 123 de la propuesta 456
- **THEN** `CONTRATOS_ELIMINADOS` tiene una fila con `COD_CONTRATO = 123`, sus titulares, parcela, lugares, estados anterior y nuevo, usuario, fecha y hora, motivo y observación, y `HIST_ESTADOS_PARCELAS.OBSERVACIONES` dice "Baja de contrato Nro 123 - Propuesta 456"

#### Scenario: Validación rechazada no deja auditoría
- **WHEN** `PROC_DEL_CONTRATO_HONDURAS` devuelve `RESULTADO = 0`
- **THEN** no se inserta ninguna fila en `CONTRATOS_ELIMINADOS`
