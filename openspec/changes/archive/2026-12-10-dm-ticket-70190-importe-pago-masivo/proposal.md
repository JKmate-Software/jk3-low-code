**Ticket JKmate:** #70190 -- Ajuste Form Pago a Proveedores (Plenitud)

## Why

En Pago Masivo a Proveedores (`abm/pago_masivo_proveedores`), Plenitud reporta que el Importe a Pagar
"a veces se puede modificar y a veces no", porque sale un mensaje que lo impide. El mensaje aparece en
casos donde las reglas de negocio no lo justifican, por dos defectos en el JS del formulario:

- **Fechas:** `actualizarImporteAPagar` compara fechas de vencimiento parseando con
  `new Date('DD/MM/YYYY')`. Con día ≤ 12 la fecha se interpreta con día y mes invertidos; con día > 12
  la fecha es inválida. Por eso el resultado depende de la fecha de cada cuota, y de ahí el "a veces".
- **Importe como texto (solo en producción):** el importe editado queda guardado como texto
  ("1.250.000,00") y `parseFloat` lo lee como 1,25. DESARROLLO ya lo resuelve, pero esa versión no se
  desplegó.

El desarrollador confirmó el alcance: basta con que el mensaje no aparezca cuando no corresponde. Las
reglas se mantienen.

## What Changes

- Al editar `IMPORTE_A_PAGAR` (columna 9 de `GRILLAPAGOSMASIVOSPROVEEDORES`, evento BLUR 34401 →
  `actualizarImporteAPagar`), las fechas de vencimiento con formato `DD/MM/YYYY` se interpretan
  correctamente. Esto aplica a:
  - la validación de orden de cuotas;
  - el ordenamiento de los comprobantes de un mismo código;
  - la detección del último comprobante.
- `parseFechaSegura` se mueve al nivel superior de `FORM_SCRIPTS` (hoy está anidada dentro de
  `SeleccionarGridSemiPago`), para que la usen las dos funciones.
- El importe a pagar de cada fila se maneja siempre como número dentro de los datos de la grilla:
  - al editarlo;
  - al recalcular el total acumulado (`actualizarTotalAcumulado`);
  - al guardar (`GuardarGrillaPagosMasivos`).
  
  Es el comportamiento que ya tiene DESARROLLO.
- Se mantienen sin cambios las tres reglas:
  - no pagar más que el saldo;
  - no saltear cuotas;
  - pago parcial solo en el último comprobante de un mismo código.
- Antes de desplegar, se comparan los `FORM_SCRIPTS` de DESARROLLO y de producción de Plenitud, para
  saber qué otras diferencias viajan con este cambio.
- **Agregado el 2026-12-10, decisión del desarrollador:** la asignación de períodos de pago a cuotas es solo para
  `PRJ_FUTURO`. El formulario completo de DESARROLLO la deja siempre visible, así que sin ese precompilador
  `FORM_ONLOAD` oculta todo lo relacionado:
  - la solapa "Asignar Periodos de pagos";
  - el filtro "Periodos de pago";
  - el check "Sin periodos asignados";
  - las columnas `PERIODO_PAGO` y `COD_PERIODO_PAGO`.
  
  Además, `cargarPagosMasivosFiltros` deja de enviar los parámetros de período.

Fuera de alcance (change B, pendiente): concepto del pago por lote y adjuntos por lote.

## Capabilities

### New Capabilities

- `pago_masivo_proveedores/edicion-importe-a-pagar`: validación del importe a pagar al editarlo en la
  grilla del pago masivo, con fechas de vencimiento en formato `DD/MM/YYYY` e importes numéricos.
- `pago_masivo_proveedores/asignacion-periodos-pago`: la asignación y el filtro de períodos de pago solo se ofrecen con
  `PRJ_FUTURO`.

### Modified Capabilities

Ninguna. `openspec/specs/` no tiene specs previas de `pago_masivo_proveedores`. El change activo
`dm-cuenta-debe-proveedor-pago-masivo` agrega `pago_masivo_proveedores/cuenta-debe-proveedor`, que es
otra capability.

## Impact

- **Formulario afectado:** 1000010288 `abm/pago_masivo_proveedores` (`JK3-ADA/Forms/1000010288-pago_masivo_proveedores/`,
  hoy no montado; en el VCS está en SOLICITUD APROBADA, sin tomar).
  - Evento de formulario `FORM_SCRIPTS` (tipo 1030; vigente en DESARROLLO: ID 173382). Funciones
    `actualizarImporteAPagar`, `SeleccionarGridSemiPago`, `actualizarTotalAcumulado` y
    `GuardarGrillaPagosMasivos`.
  - El evento BLUR de la columna `IMPORTE_A_PAGAR` (ID 34401) no cambia.
- **Tools MCP:** ninguna de estructura. Se edita el `.js` del evento existente en `eventos/` y se corre
  `compilar_y_previsualizar`. Antes hay que tomar el formulario (`jkmate-form-checkout`).
- **Base de datos:** sin cambios de esquema y sin SPs modificados.
- **Dependencias:** ninguna nueva en `dependencias.json`.
- **Coordinación:** el change activo `dm-cuenta-debe-proveedor-pago-masivo` modifica
  `PROC_VALIDAR_PAGOS_MASIV_JK3`, pero no el JS. No hay conflicto de archivos. Si los dos se despliegan
  juntos en Plenitud, el `FORM_SCRIPTS` que se sube es el de este change.
- **Despliegue en Plenitud:** se sube el `FORM_SCRIPTS` completo de DESARROLLO, así que viajan también
  las demás diferencias acumuladas desde junio de 2026 (prod: ID 43766, 2026-06-06). La task de
  comparación las deja explícitas.
