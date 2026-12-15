**Tarea JKmate:** #7234 -- [Ticket: 75711] FECHAS DE VENCIMIENTO EN CUPONES DE PAGO
**Ticket JKmate:** #75711 -- FECHAS DE VENCIMIENTO EN CUPONES DE PAGO

# Proposal

## Why

En Emisión de Chequeras (`abm/EmisionChequera`, 1111210210) el usuario no puede saber con qué fechas se emite: hay dos campos "Cant. de Meses a Emitir", cuatro campos que se llaman solo "Fecha", un "Hasta Fecha" suelto y dos tildes ("Por Cantidad de Meses", "Generar Cheques") que cambian la pantalla pero no lo que se emite. La emisión usa siempre los valores de la solapa "Rangos de Fechas", aunque esté oculta, y con los valores por defecto no toma cuotas atrasadas. Zunda (ticket 75711) necesita emitir cupones con la deuda atrasada y sus tres vencimientos, y hoy capacitar en esta pantalla lleva horas.

## What Changes

- Se **desactivan** (`ACTIVO = 0`, no se borran) los controles que no llegan a la emisión: "Por Cantidad de Meses" (`checkCantidadMeses`), "Cant. de Meses a Emitir" y "Hasta Fecha" de arriba (`txtCantMesesEmitir`, `ucFechaHasta`), "Generar Cheques" (`ChkGeneraCheques`) y la solapa "Chequeras" (`TabChequeras`) con sus campos.
- La solapa "Rangos de Fechas" queda como la única forma de elegir las cuotas, con las cantidades de meses y la fecha resultante al lado, y etiquetas que dicen lo que hacen:
  - "Meses de deuda atrasada a incluir" → "Cuotas con vencimiento desde"
  - "Meses a emitir hacia adelante" → "Cuotas con vencimiento hasta"
  - "Sin cuotas impagas desde" → "Excluir clientes con impagas vencidas hasta"
- "Fecha Generación" pasa a llamarse "Fecha de los comprobantes".
- Cada cantidad recalcula solo su propia fecha: escribir una fecha a mano ya no se pisa al cambiar la otra cantidad.
- Un aviso en la solapa explica qué cuotas entran y que la fecha "hasta" también genera cuotas, para todos los clientes del filtro si no se carga uno.
- Se comenta (con fecha y change, sin borrar) el código muerto del JS: `Periodo_Change()` (escribía en `#txtfechageneracion`, que no existe; la fecha de los comprobantes sigue arrancando en hoy), la rama comentada de "Por Cantidad de Meses" en `generarCupones()`, `verTabChequeras()` y los cálculos de la solapa Chequeras en `calcularFechas()`.
- Se corrigen errores de consola del formulario que hacían fallar su test automático: el iframe de impresión llamaba a `resizeIframe` (inexistente), "Por Cobrador" consultaba sin período y `BuscarCliente` llamaba a `cargarCategoriaIvaCliente` (inexistente). El test del formulario pasa a un spec puntual que elige un período antes de ejercitar los controles.
- Al final, se documenta el formulario para capacitación (cada campo, ejemplos y situaciones) en el HelpDesk.

La emisión no cambia: se envían los mismos parámetros, con los mismos valores por defecto.

## Capabilities

### New Capabilities
- `EmisionChequera/rango-cuotas-emision`: cómo el usuario elige qué cuotas entran en la emisión de chequeras (rango de vencimientos, exclusión de morosos y fecha de los comprobantes) y qué ve en pantalla para entenderlo.

### Modified Capabilities
_(ninguna)_

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1111210210-EmisionChequera/`
- `form.json`/`form.html` (se regeneran al compilar): controles 111121291, 111121299-111121311, 111121325, 111121327-111121331.
- `eventos/1111210210-FORM_SCRIPTS.js`: `CargarDatosSistemaActual()`, `cargarTextBoxsCantidades()`, `calcularFechas()`, `verTabChequeras()`, `Periodo_Change()`, `generarCupones()`.
- `eventos/1111210210-111121285-DDLCODPEREMISION_ONSELECTITEM.js`, `...-111121325-...RANGOFECHA_CHANGE.js`, `...-111121327-...RANGOFECHA_CHANGE.js`.

**Tools MCP para el cambio estructural:** `modificar_control` (títulos y `ACTIVO = 0`) y `compilar_y_previsualizar`.

**Cambios de BD:** sin cambios de esquema ni de SPs. `PROC_GENCUPONES_EMITIRFECHA` recibe los mismos parámetros.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna. `PROC_GET_PERIODO_EMISION_X_COD` deja de usarse en el JS y queda linkeado.

**Documentación:** dos artículos de HelpDesk del formulario (guía de usuario y técnica) con `jkmate-document-form`.
