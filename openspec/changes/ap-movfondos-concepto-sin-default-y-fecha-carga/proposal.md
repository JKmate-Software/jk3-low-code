**Tarea JKmate:** #6100 -- Movimientos de fondos: quitar autocompletado del concepto y corregir FECHA_HORA_CARGA

## Why

El formulario `movimientosfondos` (codProceso 1002011621) autocompleta el campo `CONCEPTO` con la
descripción del tipo de comprobante seleccionado. Cuando el formulario se abre como modal desde otro
formulario (`imputyfacturacion`, iframe `/abm/movimientosfondos?modoabm=1`), ese autocompletado llega
tarde -- la pantalla ya está visible y editable mientras la cadena asíncrona de
`Talonario_SinJS.CargaDeDatosGenerales()` sigue corriendo -- y pisa el texto que el operador ya
escribió. El resultado es que `MOVIMIENTOS_FONDOS.CONCEPTO` guarda la descripción del tipo de
comprobante en lugar de lo que el operador cargó.

Caso testigo: `COD_MOVIMIENTO_FONDO` 909331 quedó con `CONCEPTO` = `"COB PUNTO FSJ 2"`, idéntico a
`TIPOS_COMPROBANTES[186].DESCRIPCION` (se descartó el talonario como origen:
`TALONARIOS[264].DESCRIPCION` es `"CONTADO PUNTO FSJ 2"`). En septiembre 2026, de los 11 movimientos
grabados desde este formulario, los 3 abiertos como modal desde `imputyfacturacion` (909331, 909207,
909182) tienen el concepto pisado y los 8 del ABM directo no.

En la misma función de guardado se detectó un segundo defecto: `FECHA_HORA_CARGA` se arma con
`moment().format('YYYY-MM-DD HH:MM')`, y en moment.js `MM` es el mes, no los minutos. Todo movimiento
grabado desde este formulario queda registrado con minutos = número de mes y segundos = 00, lo que
inutiliza cualquier auditoría o corte por horario.

## What Changes

- Se elimina el autocompletado del campo `CONCEPTO` en todos los caminos de apertura del formulario
  `movimientosfondos`. El campo pasa a ser de carga exclusivamente manual: si el operador no escribe
  nada, se graba vacío. La descripción del tipo de comprobante ya está disponible en el propio tipo de
  comprobante del movimiento, repetirla en el concepto es información redundante.
- Se conserva el comportamiento de limpiar el campo `CONCEPTO` al deseleccionar el talonario.
- Se conserva la aplicación de un concepto pasado explícitamente por otro formulario vía
  `movFondo.Concepto`: no es un valor por defecto redundante sino un dato enviado de forma deliberada.
  Esa precarga pasa a aplicarse **solo si el control `CONCEPTO` sigue vacío**, porque corre en la misma
  cadena asíncrona que causaba el defecto original y, sin ese guard, pisaría igual lo que el operador
  ya escribió.
- `imputyfacturacion` (1111111704) pasa a enviar un concepto por defecto en `movFondo.Concepto`,
  replicando el criterio del formulario Delphi `UFacturacionFondos` (`'Pago ' + CajaCliente.Text`)
  pero usando la cuota o el rango de cuotas seleccionadas en lugar del número de comprobante: en JK3
  ese número lo asigna `setProcesarPagosYF` **después** de grabar el movimiento de fondos, así que no
  existe al abrir el modal. Queda `Cuota <nro> - <cliente>` o `Cuotas <mín> a <máx> - <cliente>`
  (por ejemplo `Cuotas 12 a 18 - Juan Perez`), recortado a los 50 caracteres de
  `MOVIMIENTOS_FONDOS.CONCEPTO`. A diferencia del Delphi no se antepone `Pago`, porque el tipo de
  comprobante del movimiento ya identifica la operación. Es un valor por defecto, no impuesto: si el
  operador escribe algo, queda lo del operador.
- Se corrige el formato de `FECHA_HORA_CARGA` en el alta del encabezado del movimiento, para que
  registre hora y minutos reales.
- **No** se modifica el armado de la leyenda de las líneas de `DET_MOVIMIENTOS_FONDOS`: el fallback
  actual a la descripción de la cuenta pasa a usarse cuando el concepto queda vacío, y ese es el
  comportamiento buscado.
- **No** se corrigen los movimientos históricos ya grabados con el concepto pisado: no existe registro
  de lo que el operador había escrito.

## Capabilities

### New Capabilities

- `movimientos_fondos/concepto-movimiento-fondo`: cómo se carga y se persiste el concepto del
  encabezado de un movimiento de fondos, y cómo se registra su fecha y hora de carga.

### Modified Capabilities

(ninguna)

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`
  - Línea 167, dentro de `despuesDeSeleccionarTipoDeComprobante`: seteo de `#CONCEPTO` con
    `$("#DDListTiposComprobantes option:selected").text()`.
  - Línea 2978, dentro de `RegistrarEncabezadoMovimientoDeFondos`: `FECHA_HORA_CARGA_E` armado con
    `moment().format('YYYY-MM-DD HH:MM')`.
  - Líneas 258-259, dentro de `despuesDeSeleccionarTipoDeComprobante`: la precarga de
    `movFondo.Concepto` pasa a condicionarse a que `#CONCEPTO` esté vacío.
  - Sin cambios (se conserva explícitamente): el armado de leyendas del detalle en 837-862 y
    4583-4599.
- `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-100202245-COD_TALONARIO_ONSELECTITEM.js`
  - Líneas 25 y 27: seteos de `#CONCEPTO` con `tipoComprobante.DESCRIPCION` y con `text`.
  - Sin cambios: línea 33 (`$("#CONCEPTO").val("")` de la rama else).
- `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`
  - Función nueva `conceptoPorDefectoMovimientoFondo()`, que arma el concepto a partir de las cuotas
    seleccionadas en `GRILLACUOTAS` (campo `CUOTA`, INTEGER) y de `$("#ClienteCargado").val()`.
  - `continuaGrabacionDespuesDeValidacionDescuentos()`: asignación de `movFondo.Concepto` antes de
    guardar el objeto en la sesión `MOVIMIENTO_FONDO` y abrir el modal.

**Referencia Delphi**

- `workspace/UFacturacionFondos.pas:1521-1524` (camino modal) y `:1737-1740` (camino directo
  `TAdmComprobantesFondos`): `if GeneraFactura then Concepto := FrameNumero.NumeroComprobante +
  ' - Pago ' + CajaCliente.Text else Concepto := 'Pago ' + CajaCliente.Text`.
- `workspace/UFacturacionFondos.pas:710`: `EXECUTE PROCEDURE PROC_ACT_CONCEPTO_MOV(...)`, que después
  de grabar pisa los primeros 15 caracteres del concepto con el `NRO_COMPROBANTE_FACTURACION` real.
  **No se replica**: en JK3 se usa la cuota en lugar del número de comprobante, así que no hace falta
  corregir nada después del alta.
- `workspace/UFacturacionMostrador.pas:520` solo declara `RegistrarMovimientoFondos` como abstracto;
  la lógica del concepto vive toda en `UFacturacionFondos.pas`.

**Tools MCP para el cambio estructural**

Ninguna. Son ediciones sobre el código JS de eventos que ya existen, así que los archivos `.js` se
editan directo (no aplica `crear_evento_*`). Al terminar el lote de ediciones corresponde llamar
`compilar_y_previsualizar` sobre el formulario 1002011621 y esperar `exitoso: true` antes de verificar.

**Cambios de BD**

Sin cambios de esquema. No hay DDL, ni `INSERT`, ni corrección de datos históricos, por lo tanto no se
genera ningún script en `db-scripts/`. No se modifica ningún stored procedure, webservice, browser ni
reporte existente.

**Dependencias nuevas a declarar en `dependencias.json`**

Ninguna. El change no incorpora webservices, browsers ni reportes.

**Alcance del impacto funcional**

El cambio alcanza tanto al ABM directo de `movimientosfondos` como a todos los formularios que lo
abren como modal. Montados en esta instancia: `imputyfacturacion`, `ordenescompra`,
`devolucion_saldos_favor`. Riesgo bajo: se quita un autocompletado de un campo de texto libre, no se
altera ningún circuito contable ni de fondos.
