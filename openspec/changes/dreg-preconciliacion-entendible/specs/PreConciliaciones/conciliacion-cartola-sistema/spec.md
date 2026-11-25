# Spec Delta

## Purpose

Permite conciliar en `abm/PreConciliaciones` las líneas de la cartola del banco de un período con
los movimientos del sistema de esa cuenta, de forma automática, por sugerencias o manual, dejando
cada conciliación guardada y explicando qué se concilió y qué queda pendiente.

## ADDED Requirements

### Requirement: Datos del período a la vista
Al elegir cuenta (`ddlCuentasDeFondos`) y período (`ddlConciliaciones`), la sección 1 SHALL mostrar
el estado del período (abierto o cerrado con fecha), las fechas del extracto y de pendientes, la
tolerancia de días de la cuenta y las líneas del banco importadas y conciliadas, según
`PROC_GET_RESUMEN_CONCILIACION`.

#### Scenario: Período abierto con cartola
- **WHEN** el usuario elige BANCO SUDAMERIS CTA CTE y el período 01/10/2021–30/11/2021
- **THEN** ve "Abierto", el extracto del 01/10 al 30/11/2021, "Tolerancia: 3 días" y "24 líneas del
  banco, 0 conciliadas"

#### Scenario: Período cerrado
- **WHEN** elige un período con `FECHA_CIERRE`
- **THEN** ve "Cerrado el <fecha>" y los botones de conciliar y desconciliar quedan deshabilitados

### Requirement: Tolerancia de días por cuenta
La tolerancia de la cuenta SHALL leerse de `CUENTAS_FONDOS.DIAS_TOLERANCIA_CONCILIACION` (3 si es
NULL) y SHALL poder cambiarse desde la sección 1 entre 0 y 15 días con `PROC_SET_TOLERANCIA_CUENTA`;
el cambio aplica a las próximas conciliaciones de esa cuenta.

#### Scenario: Cambiar la tolerancia
- **WHEN** el usuario cambia la tolerancia a 2 y confirma
- **THEN** `PROC_SET_TOLERANCIA_CUENTA` devuelve `RESULTADO = 1` y la próxima conciliación
  automática usa 2 días

#### Scenario: Valor fuera de rango
- **WHEN** ingresa 20
- **THEN** se muestra "La tolerancia tiene que ser un número de días entre 0 y 15." y no se guarda

### Requirement: Una línea del banco se concilia una sola vez
Ningún camino de conciliación (automático, sugerencias, manual) SHALL vincular una línea del banco
ya vinculada en el período, ni conciliar dos veces el mismo movimiento del sistema.

#### Scenario: Dos egresos iguales y una sola línea del banco
- **WHEN** el sistema tiene dos egresos de 50.000 del mismo día y el banco una sola línea de 50.000
- **THEN** a lo sumo uno queda conciliado con esa línea y el otro sigue pendiente

### Requirement: Conciliación automática por referencia
`PROC_CONCILIAR_AUTOMATICO` SHALL conciliar primero los movimientos cuyo Nº de operación del banco
(`COD_MOVIMIENTO_BANCO`, sin ceros a la izquierda) es igual a la serie del comprobante, al Nº de
cheque o a los últimos 6 dígitos del cupón numérico, con el mismo lado e importe exacto, sin límite
de días, independientemente de `BANCOS.FORMATO_IMPORTACION`.

#### Scenario: Referencia que coincide
- **WHEN** una línea del banco tiene Nº de operación igual a la serie de un movimiento del sistema del
  mismo importe y lado, a 3 días de diferencia
- **THEN** queda conciliada y se cuenta en `POR_REFERENCIA`

### Requirement: Conciliación automática por importe y fecha
Para lo que no concilió por referencia, `PROC_CONCILIAR_AUTOMATICO` SHALL conciliar un movimiento con
una línea del banco del mismo lado e importe exacto con fechas a no más de la tolerancia de la cuenta,
solo si esa línea es el único candidato del movimiento y el movimiento es el único candidato de esa
línea.

#### Scenario: Candidato único dentro de la tolerancia
- **WHEN** un ingreso de 500.000 del 09/05 tiene una sola línea del banco de 500.000 el 11/05 y esa
  línea no tiene otro movimiento posible, con tolerancia 3
- **THEN** quedan conciliados y se cuentan en `POR_IMPORTE`

#### Scenario: Candidatos ambiguos
- **WHEN** hay dos líneas del banco de 56.000 dentro de la tolerancia de un movimiento de 56.000
- **THEN** no se concilia automáticamente y queda como sugerencia

#### Scenario: Fuera de la tolerancia
- **WHEN** la única línea posible está a 5 días con tolerancia 3
- **THEN** no se concilia automáticamente y queda como sugerencia

### Requirement: Resultado de la conciliación automática
"Conciliar" SHALL generar los pendientes del período (`PROC_GEN_SEMI_CONCILIACION_BANC` y
`PROC_GEN_MOVIMIEN_CARTOL`), ejecutar `PROC_CONCILIAR_AUTOMATICO` y mostrar cuántos concilió por
referencia y por importe, cuántos quedan pendientes del sistema y del banco y cuántas sugerencias
hay. En un período cerrado SHALL mostrar el mensaje del SP sin conciliar nada.

#### Scenario: Resumen después de conciliar
- **WHEN** el usuario toca "Traer pendientes y conciliar"
- **THEN** ve, por ejemplo, "Se conciliaron 18 (4 por referencia, 14 por importe y fecha). Quedan 4
  del sistema y 6 del banco. 2 sugerencias para revisar."

### Requirement: Sugerencias para confirmar
La pantalla SHALL marcar los pares que propone `PROC_LIST_SUGERENCIAS_CONCILIA` (mismo lado e importe,
fecha más cercana dentro de MAXVALUE(tolerancia, 7) días) indicando los días de diferencia y si hay
más de un candidato; el usuario SHALL elegir cuáles acepta y conciliarlos en una sola llamada con
`PROC_CONCILIAR_PARES`, que omite los que ya no estén pendientes o no coincidan en lado e importe.

#### Scenario: Confirmar sugerencias marcadas
- **WHEN** el usuario marca 2 sugerencias y toca "Conciliar sugerencias marcadas"
- **THEN** `PROC_CONCILIAR_PARES` devuelve `CONCILIADOS = 2` y las dos pasan a la sección de
  conciliados

#### Scenario: Sugerencia ya usada
- **WHEN** una sugerencia marcada apunta a una línea del banco conciliada mientras tanto
- **THEN** se cuenta en `OMITIDOS` y se informa "1 no se concilió porque ya no estaba pendiente"

### Requirement: Conciliación manual coherente con la automática
La conciliación manual SHALL comparar el importe (`IMPORTE`, la misma columna que usa el automático)
con decimales, exigir que los movimientos del sistema y las líneas del banco sean del mismo lado
(ingreso con abono, egreso con cargo) y que los totales sean iguales, y SHALL permitir 1:1, 1:N y
N:1 pero no N:M. Los totales de la selección SHALL mostrarse en el idioma del banco (débito/cargo,
crédito/abono) junto con la diferencia.

#### Scenario: Un ingreso contra dos abonos
- **WHEN** el usuario selecciona un ingreso de 300.000 y dos abonos del banco de 100.000 y 200.000
- **THEN** la diferencia es 0 y "Conciliar selección" concilia los tres

#### Scenario: Lados distintos
- **WHEN** selecciona un ingreso del sistema y un cargo del banco del mismo importe
- **THEN** se muestra "Un ingreso del sistema se concilia con un abono del banco (y un egreso con un
  cargo)." y no se concilia

#### Scenario: Importes con decimales
- **WHEN** selecciona 1.234,50 del sistema y 1.234,00 del banco
- **THEN** la diferencia es 0,50 y no se concilia

### Requirement: Todo queda guardado al conciliar
Las conciliaciones hechas por el automático, por sugerencias o manualmente SHALL quedar guardadas al
momento, sin un paso "Guardar". Si el período tiene conciliaciones anteriores sin guardar
(`SIN_GUARDAR` > 0), la pantalla SHALL ofrecer confirmarlas con `PROC_GRABAR_PRECONCILIACION`.

#### Scenario: Conciliaciones viejas sin guardar
- **WHEN** el período tiene 5 conciliaciones con `SEL_TEMPORAL = 1`
- **THEN** la sección 1 avisa "Hay 5 conciliaciones anteriores sin confirmar" con el botón
  "Confirmarlas", que las deja guardadas

### Requirement: Conciliados del período y desconciliar
La sección de conciliados SHALL mostrar en la pantalla (sin modal) las líneas del banco conciliadas
del período con su movimiento del sistema, y SHALL permitir desconciliar un grupo
(`PROC_ELIMINA_DET_CONCILIA_XCOD`) con confirmación, volviendo ambos lados a pendientes. No SHALL
existir un botón que borre toda la conciliación del período.

#### Scenario: Desconciliar un par
- **WHEN** el usuario desconcilia un par y confirma
- **THEN** el par desaparece de conciliados y aparece en pendientes al volver a traer los datos

### Requirement: Etiqueta del lado de cada línea del banco
`PROC_GEN_MOVIMIEN_CARTOL` SHALL etiquetar como débito ("Debe", cargo del banco) toda línea sin abono
(`COALESCE(DEBE, 0) = 0`), aunque `DEBE` esté vacío.

#### Scenario: Débito de un CSV de dos columnas
- **WHEN** una línea de `CARTOLAS_BANCOS` tiene `DEBE` NULL y `HABER` 50.000
- **THEN** en la grilla de pendientes del banco figura como débito (cargo)
