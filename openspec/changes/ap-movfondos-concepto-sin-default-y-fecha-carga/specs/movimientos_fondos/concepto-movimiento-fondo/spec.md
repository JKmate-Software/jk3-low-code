## Purpose

Define cómo se carga y se persiste el concepto del encabezado de un movimiento de fondos en el
formulario `movimientosfondos` (codProceso 1002011621), y cómo se registra la fecha y hora de carga
del movimiento, sea que el formulario se abra como ABM directo o como modal desde otro formulario.

## ADDED Requirements

### Requirement: El concepto del movimiento es de carga exclusivamente manual

El sistema NO DEBE escribir ningún valor por defecto en el control `CONCEPTO` del formulario
`movimientosfondos` al seleccionar, cambiar o cargar automáticamente un tipo de comprobante o un
talonario. El valor de `MOVIMIENTOS_FONDOS.CONCEPTO` SIEMPRE DEBE ser el texto que el operador dejó
escrito en ese control al momento de grabar. Si el operador no escribió nada, el concepto SE DEBE
grabar vacío: la descripción del tipo de comprobante ya está asociada al movimiento por su
`COD_TIPO_COMPROBANTE` y repetirla en el concepto es información redundante.

#### Scenario: El operador escribe el concepto en el modal abierto desde imputyfacturacion

- **WHEN** el operador abre `movimientosfondos` como modal desde `imputyfacturacion`
  (`/abm/movimientosfondos?modoabm=1`), escribe un texto en el control `CONCEPTO` y graba el
  movimiento
- **THEN** `MOVIMIENTOS_FONDOS.CONCEPTO` guarda exactamente ese texto
- **AND** la finalización de la carga asíncrona de tipos de comprobante y talonarios
  (`Talonario_SinJS.CargaDeDatosGenerales()` y su callback `despuesDeSeleccionarTipoDeComprobante`)
  no modifica el texto escrito por el operador, sin importar si termina antes o después de que el
  operador escriba

#### Scenario: El operador graba sin escribir concepto

- **WHEN** el operador graba un movimiento de fondos sin haber escrito nada en el control `CONCEPTO`
- **THEN** `MOVIMIENTOS_FONDOS.CONCEPTO` queda vacío
- **AND** no contiene la descripción del tipo de comprobante (`TIPOS_COMPROBANTES.DESCRIPCION`) ni la
  del talonario (`TALONARIOS.DESCRIPCION`)

#### Scenario: El operador cambia el tipo de comprobante en el ABM directo

- **WHEN** el operador abre `movimientosfondos` como ABM directo y selecciona o cambia el tipo de
  comprobante en `DDListTiposComprobantes`
- **THEN** el texto del control `CONCEPTO` permanece tal como estaba, sin ser reemplazado por la
  descripción del tipo de comprobante seleccionado

#### Scenario: El operador selecciona un talonario

- **WHEN** el operador selecciona un talonario en el control `COD_TALONARIO`
  (evento `COD_TALONARIO_ONSELECTITEM`)
- **THEN** el texto del control `CONCEPTO` permanece tal como estaba, sin ser reemplazado por la
  descripción del talonario ni por la del tipo de comprobante

#### Scenario: El operador deselecciona el talonario

- **WHEN** el operador deselecciona el talonario en el control `COD_TALONARIO`, dejándolo sin valor
- **THEN** el control `CONCEPTO` se limpia, quedando vacío

### Requirement: Un concepto enviado explícitamente por el formulario llamador se respeta

Cuando un formulario abre `movimientosfondos` como modal y envía un concepto explícito en el objeto
de sesión `MOVIMIENTO_FONDO` (propiedad `Concepto`), el sistema DEBE precargar ese valor en el control
`CONCEPTO`. Este caso no es un valor por defecto redundante sino un dato que el formulario llamador
eligió enviar, y el operador DEBE poder editarlo antes de grabar.

Esa precarga corre dentro de la cadena asíncrona de `Talonario_SinJS.CargaDeDatosGenerales()`, es
decir que puede completarse después de que el modal ya es visible y editable. Por eso el sistema
SOLO DEBE escribir el valor recibido cuando el control `CONCEPTO` todavía está vacío: si el operador
ya escribió algo, ese texto tiene prioridad y NO DEBE ser reemplazado.

#### Scenario: El formulario llamador envía un concepto

- **WHEN** un formulario abre `movimientosfondos` como modal con `movFondo.AbreDesdeOtroForm` en
  verdadero y `movFondo.Concepto` con un valor
- **THEN** el control `CONCEPTO` se precarga con ese valor
- **AND** si el operador lo modifica antes de grabar, `MOVIMIENTOS_FONDOS.CONCEPTO` guarda el texto
  modificado por el operador

#### Scenario: El formulario llamador no envía concepto

- **WHEN** un formulario abre `movimientosfondos` como modal sin enviar `movFondo.Concepto`
- **THEN** el control `CONCEPTO` queda vacío y disponible para que el operador lo escriba

#### Scenario: El operador escribe antes de que llegue la precarga

- **WHEN** un formulario abre `movimientosfondos` como modal con `movFondo.Concepto` con un valor, y
  el operador escribe un texto en el control `CONCEPTO` antes de que termine la carga asíncrona de
  tipos de comprobante y talonarios
- **THEN** el texto escrito por el operador permanece intacto
- **AND** el valor de `movFondo.Concepto` NO se escribe en el control

### Requirement: imputyfacturacion envía un concepto por defecto con las cuotas y el cliente

Cuando el formulario `imputyfacturacion` (codProceso 1111111704) abre `movimientosfondos` como modal
para registrar el cobro, DEBE enviar en `movFondo.Concepto` un concepto por defecto armado con las
cuotas seleccionadas en la grilla `GRILLACUOTAS` y el nombre del cliente. El criterio viene del
formulario Delphi `UFacturacionFondos` (`Concepto := FrameNumero.NumeroComprobante + ' - Pago ' +
CajaCliente.Text`), con dos diferencias: el número de comprobante se reemplaza por la cuota o el
rango de cuotas — en JK3 ese número lo asigna `setProcesarPagosYF`, que corre después de grabar el
movimiento de fondos, así que no está disponible al abrir el modal — y no se antepone `Pago`, porque
el tipo de comprobante del movimiento ya identifica la operación.

El texto DEBE recortarse a 50 caracteres, que es el largo de `MOVIMIENTOS_FONDOS.CONCEPTO`.

Este concepto es un valor por defecto para el operador, no un valor impuesto: se precarga según el
requirement anterior, es decir solo si el control `CONCEPTO` sigue vacío, y el operador SIEMPRE puede
reemplazarlo antes de grabar.

#### Scenario: Se selecciona una sola cuota

- **WHEN** el operador tiene una única cuota seleccionada en `GRILLACUOTAS` y confirma el cobro
- **THEN** `movFondo.Concepto` se arma como `Cuota <nro> - <nombre del cliente>`

#### Scenario: Se seleccionan varias cuotas

- **WHEN** el operador tiene más de una cuota seleccionada en `GRILLACUOTAS` y confirma el cobro
- **THEN** `movFondo.Concepto` se arma como `Cuotas <mínima> a <máxima> - <nombre del cliente>`,
  tomando la cuota mínima y la máxima de las seleccionadas

#### Scenario: No hay cuotas con número

- **WHEN** el operador confirma el cobro y ninguna fila seleccionada de `GRILLACUOTAS` tiene un número
  de cuota válido
- **THEN** `movFondo.Concepto` queda con el nombre del cliente solo, sin prefijo de cuotas

#### Scenario: El operador escribe su propio concepto

- **WHEN** el operador escribe un texto en el control `CONCEPTO` del modal de `movimientosfondos`
  abierto desde `imputyfacturacion`
- **THEN** `MOVIMIENTOS_FONDOS.CONCEPTO` guarda ese texto y no el concepto por defecto

### Requirement: La leyenda de las líneas del detalle usa el concepto y, si está vacío, la descripción de la cuenta

Al grabar las líneas de `DET_MOVIMIENTOS_FONDOS`, el sistema DEBE usar como leyenda el concepto
cargado por el operador cuando este tiene texto, y la descripción de la cuenta de fondos cuando el
concepto está vacío. Este es el comportamiento vigente y se mantiene sin cambios.

#### Scenario: El operador cargó un concepto

- **WHEN** se graban las líneas de detalle de un movimiento cuyo control `CONCEPTO` tiene texto
- **THEN** la leyenda de cada línea de `DET_MOVIMIENTOS_FONDOS` se arma a partir de ese concepto

#### Scenario: El concepto quedó vacío

- **WHEN** se graban las líneas de detalle de un movimiento cuyo control `CONCEPTO` quedó vacío
- **THEN** la leyenda de cada línea de `DET_MOVIMIENTOS_FONDOS` se arma a partir de la descripción de
  la cuenta de fondos correspondiente

### Requirement: La fecha y hora de carga registra el momento real del alta

Al grabar el encabezado de un movimiento de fondos, el sistema DEBE registrar en
`MOVIMIENTOS_FONDOS.FECHA_HORA_CARGA` la fecha y la hora reales del alta, con los minutos efectivos
del reloj. El valor NO DEBE derivarse de un formato que confunda el mes con los minutos.

#### Scenario: Alta de un movimiento de fondos

- **WHEN** el operador graba un movimiento de fondos desde el formulario `movimientosfondos`
  (encabezado registrado por `RegistrarEncabezadoMovimientoDeFondos`)
- **THEN** `MOVIMIENTOS_FONDOS.FECHA_HORA_CARGA` refleja la fecha, la hora y los minutos reales del
  momento del alta
- **AND** los minutos registrados no coinciden sistemáticamente con el número de mes de la fecha de
  alta
