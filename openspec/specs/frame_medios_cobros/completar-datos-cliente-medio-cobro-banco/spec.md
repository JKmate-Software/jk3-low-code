# completar-datos-cliente-medio-cobro-banco Specification

## Purpose

Al cargar un medio de cobro de tipo Banco en `abm/frame_medios_cobros`, garantiza que
Titular/Tipo Documento/Nro Documento nunca queden vacíos en pantalla si el cliente tiene esos
datos, aunque la fila bancaria propia no los tenga completos, y que el campo Banco muestre el
nombre del banco en vez del código.

## Requirements

### Requirement: Completar por campo con datos del cliente cuando el dato bancario propio es NULL
Al cargar el frame de Banco (`FRAME_MODCOBRO_CargarFrameBanco()`) para un medio de cobro que SÍ
tiene fila en `MEDIOS_COBROS_BANCOS`, el sistema SHALL completar `FRAME_MODCOBRO_BAN_TITULAR`,
`FRAME_MODCOBRO_BAN_TIPODOC` y `FRAME_MODCOBRO_BAN_NRODOC` con `NOMBRE`/`TIPO_DOCUMENTO`/
`NRO_DOCUMENTO` del cliente (obtenidos vía `PROC_GET_CLIENTES_X_CODIGO`) para cada uno de esos
campos cuyo valor en `MEDIOS_COBROS_BANCOS` (`TITULAR`/`TIPO_DOCUMENTO`/`NRO_DOCUMENTO`) sea NULL.

#### Scenario: Fila bancaria existente con titular y documento en NULL
- **WHEN** se carga un medio de cobro Banco cuya fila en `MEDIOS_COBROS_BANCOS` tiene
  `COD_BANCO`/`TIPO_CUENTA`/`NRO_CUENTA`/`CBU` cargados pero `TITULAR`, `TIPO_DOCUMENTO` y
  `NRO_DOCUMENTO` en NULL
- **THEN** `FRAME_MODCOBRO_BAN_TITULAR`, `FRAME_MODCOBRO_BAN_TIPODOC` y
  `FRAME_MODCOBRO_BAN_NRODOC` se completan con `NOMBRE`, `TIPO_DOCUMENTO` y `NRO_DOCUMENTO` del
  cliente (`PROC_GET_CLIENTES_X_CODIGO`)

#### Scenario: Fila bancaria existente con solo el titular en NULL
- **WHEN** se carga un medio de cobro Banco cuya fila tiene `TITULAR` en NULL pero
  `TIPO_DOCUMENTO`/`NRO_DOCUMENTO` propios cargados
- **THEN** `FRAME_MODCOBRO_BAN_TITULAR` se completa con el `NOMBRE` del cliente, y
  `FRAME_MODCOBRO_BAN_TIPODOC`/`FRAME_MODCOBRO_BAN_NRODOC` muestran el `TIPO_DOCUMENTO`/
  `NRO_DOCUMENTO` propios de `MEDIOS_COBROS_BANCOS` sin modificarlos

### Requirement: No pisar datos bancarios propios ya cargados
Cuando `TITULAR`, `TIPO_DOCUMENTO` o `NRO_DOCUMENTO` en `MEDIOS_COBROS_BANCOS` tienen valor propio
(no NULL), el sistema SHALL mostrar ese valor propio y SHALL NOT reemplazarlo por el dato
equivalente del cliente.

#### Scenario: Fila bancaria completa
- **WHEN** se carga un medio de cobro Banco cuya fila en `MEDIOS_COBROS_BANCOS` tiene
  `TITULAR`, `TIPO_DOCUMENTO` y `NRO_DOCUMENTO` cargados
- **THEN** `FRAME_MODCOBRO_BAN_TITULAR`, `FRAME_MODCOBRO_BAN_TIPODOC` y
  `FRAME_MODCOBRO_BAN_NRODOC` muestran esos valores propios, sin consultar
  `PROC_GET_CLIENTES_X_CODIGO`

### Requirement: Mantener el fallback completo cuando no existe fila bancaria
Cuando no existe ninguna fila en `MEDIOS_COBROS_BANCOS` para el medio de cobro consultado
(`PROC_GET_MEDIOS_COB_BANCOS` no devuelve filas), el sistema SHALL seguir invocando
`FRAME_MODCOBRO_cargarDatosCliente("Banco")` igual que hoy, sin cambios de comportamiento.

#### Scenario: Medio de cobro Banco sin fila propia
- **WHEN** `PROC_GET_MEDIOS_COB_BANCOS` no devuelve ninguna fila para el medio de cobro
- **THEN** `FRAME_MODCOBRO_BAN_TITULAR`, `FRAME_MODCOBRO_BAN_TIPODOC` y
  `FRAME_MODCOBRO_BAN_NRODOC` se completan íntegramente con los datos del cliente vía
  `FRAME_MODCOBRO_cargarDatosCliente("Banco")`

### Requirement: Mostrar el nombre del banco, no el código, al cargar un medio de cobro Banco existente
Al cargar el frame de Banco (`FRAME_MODCOBRO_CargarFrameBanco()`) para un medio de cobro que tiene
fila en `MEDIOS_COBROS_BANCOS`, el sistema SHALL resolver el nombre del banco a partir de
`COD_BANCO` (consultando `PROC_GET_BANCOS`) y SHALL mostrarlo en `FRAME_MODCOBRO_BAN_BANCO`,
guardando el código en la variable `FRAME_MODCOBRO_COD_BANCO` — el mismo patrón (nombre visible en
el input, código en la variable global) que ya usa `FRAME_MODCOBRO_BAN_BANCO_CLICKBUSCAR` cuando el
usuario elige el banco manualmente.

#### Scenario: Carga de un medio de cobro Banco existente
- **WHEN** se carga un medio de cobro Banco cuya fila en `MEDIOS_COBROS_BANCOS` tiene `COD_BANCO`
  cargado
- **THEN** `FRAME_MODCOBRO_BAN_BANCO` muestra el nombre del banco (campo `BANCO` de
  `PROC_GET_BANCOS`), no el código numérico, y `FRAME_MODCOBRO_COD_BANCO` queda en ese `COD_BANCO`

### Requirement: No afectar el guardado del código de banco
El guardado del medio de cobro (`guardarMedioCobroBanco`) SHALL seguir enviando `COD_BANCO` desde
la variable `FRAME_MODCOBRO_COD_BANCO`, nunca desde el valor visible de `FRAME_MODCOBRO_BAN_BANCO`.

#### Scenario: Guardar después de cargar un medio de cobro existente
- **WHEN** se guarda un medio de cobro Banco inmediatamente después de haberlo cargado (sin tocar
  el campo Banco)
- **THEN** el `COD_BANCO` enviado es el mismo que tenía la fila original, tomado de
  `FRAME_MODCOBRO_COD_BANCO`
