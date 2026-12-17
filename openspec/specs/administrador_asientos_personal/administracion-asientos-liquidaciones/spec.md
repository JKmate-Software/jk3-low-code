# administracion-asientos-liquidaciones Specification

## Purpose

Permite administrar desde la web los asientos contables de las liquidaciones de sueldos de un período
(listar, generar, ver/corregir, eliminar e imprimir), con la misma lógica de datos que el "Generador
de Asientos Personal" del desktop y el diseño de los administradores de asientos de Ventas y Compras.

## Requirements

### Requirement: Filtros en cascada de tipo de liquidación, año y período
El formulario `abm/administrador_asientos_personal` SHALL ofrecer los combos `selTipoLiquidacion`
(dominio `TIPO_LIQUIDACION`), `selAnio` (años de `PERIODOS_LIQUIDACIONES` del tipo elegido) y
`selPeriodo` (períodos del tipo y, si se eligió, del año, ordenados por fecha de pago descendente).
Al elegir un período SHALL mostrar su mes, inicio y fin en controles de solo lectura. El año es
opcional; el período es obligatorio para listar.

#### Scenario: Elegir tipo y año
- **WHEN** el usuario elige "Sueldo" en `selTipoLiquidacion` y 2013 en `selAnio`
- **THEN** `selPeriodo` lista solo los períodos de `PERIODOS_LIQUIDACIONES` con `TIPO_LIQUIDACION = 'Sueldo'` y `ANIO = 2013`

#### Scenario: Elegir tipo sin año
- **WHEN** el usuario elige un tipo y deja `selAnio` vacío
- **THEN** `selPeriodo` lista todos los períodos de ese tipo

#### Scenario: Elegir período
- **WHEN** el usuario elige un período en `selPeriodo`
- **THEN** `txtMes`, `txtInicioPeriodo` y `txtFinPeriodo` muestran el mes, el inicio y el fin de ese período

#### Scenario: Actualizar sin período
- **WHEN** el usuario presiona `btnActualizar` sin período elegido
- **THEN** se avisa "Debe seleccionar un período de liquidación" y no se consulta

### Requirement: Listado de liquidaciones con estado de su asiento
Al presionar `btnActualizar`, la grilla `GRILLA_LIQUIDACIONES` SHALL mostrar una fila por cada
liquidación de empleado del período cuyo tipo de comprobante tiene pasaje contable, según
`PROC_TRAER_ASIENTOS_PERSONAL`, con: tipo de liquidación, etiqueta, empleado, departamento, total,
fecha del asiento, asiento modelo y los indicadores con asiento, balanceado, contabilizado,
distribución a centros y con cuenta (✓ verde / ✗ rojo con texto). Empresa vacía significa todas.
Los radios Con/Sin/Ambos asiento, centros y cuentas filtran el resultado. El indicador de
distribución a centros conserva el cálculo de `ESTADO_ASIENTOS_PERSONAL`, igual que el desktop.

#### Scenario: Período con liquidaciones
- **WHEN** el usuario elige un período con liquidaciones y presiona `btnActualizar` con "Ambos" en los tres grupos de radios
- **THEN** la grilla muestra todas las liquidaciones del período, con y sin asiento

#### Scenario: Filtro sin asiento
- **WHEN** el usuario elige "Sin asiento" y presiona `btnActualizar`
- **THEN** la grilla muestra solo las liquidaciones sin asiento

#### Scenario: Período sin liquidaciones contabilizables
- **WHEN** el período no tiene liquidaciones o su tipo de comprobante no tiene pasaje contable
- **THEN** se avisa que no hay liquidaciones para mostrar y la grilla queda vacía

### Requirement: Generación de asientos de las liquidaciones seleccionadas
`btnGenerarAsiento` SHALL generar, previa confirmación, el asiento de cada fila seleccionada que no
tenga asiento, con `GENERAR_ASIENTO_PERSONAL` vía `PROC_GEN_ASIENTOPERSONAL_MASIVO`. El asiento
modelo SHALL ser el del período (`COD_ASIENTO_ASOCIADO`) o, si no tiene, el elegido en
`selAsientoModelo`. Las filas con asiento se ignoran. El asiento que no balancea, sin cuenta o con
distribución a centros errónea SHALL guardarse igual y quedar marcado en la grilla.

#### Scenario: Generar con modelo del período
- **WHEN** el usuario selecciona liquidaciones sin asiento de un período con asiento modelo asociado y confirma
- **THEN** se crea un asiento por liquidación con ese modelo y la grilla se actualiza con "con asiento" en ✓

#### Scenario: Período sin modelo y combo vacío
- **WHEN** el período no tiene asiento modelo asociado y `selAsientoModelo` está vacío
- **THEN** se avisa que hay que elegir un asiento modelo y no se genera nada

#### Scenario: Selección con filas que ya tienen asiento
- **WHEN** la selección mezcla filas con y sin asiento
- **THEN** solo se generan las que no tienen asiento y no se duplica ningún asiento

#### Scenario: Ninguna fila sin asiento
- **WHEN** todas las filas seleccionadas ya tienen asiento
- **THEN** se avisa que hay que seleccionar al menos una liquidación sin asiento

#### Scenario: Asiento que no balancea
- **WHEN** el asiento generado no balancea
- **THEN** queda guardado y la grilla muestra ✗ "Balanceado" en su fila

#### Scenario: Período cerrado
- **WHEN** alguna liquidación seleccionada tiene fecha contable dentro de un período cerrado `MOD_PERSON` de su empresa
- **THEN** no se genera ningún asiento y se muestra el `MENSAJE_ERROR` del SP

### Requirement: Ver y corregir un asiento
El ícono de ver asiento de cada fila SHALL abrir el asiento en el formulario `abm/asientos_modulos`
dentro del modal `modalAsiento`. Si la fila no tiene asiento SHALL avisarlo.

#### Scenario: Fila con asiento
- **WHEN** el usuario hace click en el ícono de ver de una fila con asiento
- **THEN** se abre `modalAsiento` con ese asiento en `abm/asientos_modulos`

#### Scenario: Fila sin asiento
- **WHEN** el usuario hace click en el ícono de ver de una fila sin asiento
- **THEN** se avisa que la liquidación no tiene asiento

### Requirement: Eliminación de asientos no contabilizados
`btnEliminarAsiento` SHALL eliminar, previa confirmación, los asientos de las filas seleccionadas que
tengan asiento, con `PROC_BORRAR_ASIENTOS_PERSONAL`. El SP SHALL rechazar toda la operación si
alguno está contabilizado o en período cerrado `MOD_PERSON`.

#### Scenario: Eliminar no contabilizados
- **WHEN** el usuario selecciona filas con asiento no contabilizado y confirma
- **THEN** los asientos se eliminan y la grilla los muestra sin asiento

#### Scenario: Selección con un contabilizado
- **WHEN** alguna fila seleccionada tiene el asiento contabilizado
- **THEN** no se elimina ningún asiento y se avisa que hay asientos contabilizados que primero deben anularse

#### Scenario: Ninguna fila con asiento
- **WHEN** ninguna fila seleccionada tiene asiento
- **THEN** se avisa que hay que seleccionar al menos una liquidación con asiento

### Requirement: Impresión de asientos
`btnImprimirAsiento` SHALL imprimir con el reporte `reporteAsientoModulos` los asientos de las filas
seleccionadas que tengan asiento.

#### Scenario: Imprimir seleccionados
- **WHEN** el usuario selecciona filas con asiento y presiona `btnImprimirAsiento`
- **THEN** se abre `reporteAsientoModulos` con esos asientos

#### Scenario: Sin asientos en la selección
- **WHEN** ninguna fila seleccionada tiene asiento
- **THEN** se avisa que hay que seleccionar al menos una liquidación con asiento
