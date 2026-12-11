# vencimientos-chequera Specification

## Purpose

Permite que el usuario de Emisión de Chequeras (`abm/EmisionChequera`) cargue los vencimientos (fecha, punitorio y descuento) que van a llevar los cupones, y que la emisión los reciba y los aplique a cada cupón generado.

## Requirements

### Requirement: Carga de vencimientos en línea
La grilla `grillaVencimientos` del tab `tab_Vencimiento` SHALL permitir agregar, editar y eliminar filas sin seleccionarlas. Cada fila tiene fecha (`FECHA_HASTA`), punitorio (`PUNITORIO`, `TIPO_MONTO_PUNITORIO`) y descuento (`DESCUENTO`, `TIPO_MONTO_DESCUENTO`). Los tipos solo admiten los valores del dominio `TIPO_MONTO` de `DOMINIOS` (hoy `Importe` y `Porcentaje`) y una fila nueva arranca con `Importe`.

#### Scenario: Agregar un vencimiento
- **WHEN** el usuario presiona "Agregar vencimiento" en el tab `tab_Vencimiento`
- **THEN** `grillaVencimientos` muestra una fila nueva editable, con `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` en `Importe`

#### Scenario: Eliminar un vencimiento
- **WHEN** el usuario presiona el ícono de eliminar de una fila de `grillaVencimientos`
- **THEN** la fila desaparece de la grilla y no se envía a la emisión

#### Scenario: Opciones de tipo de monto
- **WHEN** el usuario despliega `TIPO_MONTO_PUNITORIO` o `TIPO_MONTO_DESCUENTO` en una fila
- **THEN** las opciones son las `CADENA` que devuelve `PROC_GET_DOMINIO('TIPO_MONTO')` (`Importe` y `Porcentaje`)

#### Scenario: Columnas internas ocultas
- **WHEN** se muestra `grillaVencimientos`
- **THEN** las columnas `GENERADOR` y `ORDEN` no son visibles para el usuario

### Requirement: Vencimiento obligatorio para emitir
`generarCupones()` SHALL impedir la emisión si `grillaVencimientos` no tiene al menos una fila, con un mensaje que indique dónde cargarlos.

#### Scenario: Emitir sin vencimientos
- **WHEN** el usuario emite con `grillaVencimientos` vacía
- **THEN** se muestra "Debe cargar al menos un vencimiento en la solapa Vencimientos." y no se llama a `PROC_GENCUPONES_EMITIRFECHA`

### Requirement: Validación de cada vencimiento
`PROC_INS_SEMI_FILTRO_COMP_VENC` SHALL rechazar el lote completo (`RESULTADO = 0`, sin insertar ninguna fila) ante el primer vencimiento inválido, con un `MENSAJE_ERROR` que nombre el número de vencimiento (posición en la grilla, empezando en 1) y el problema. Los tipos de monto se validan contra `PROC_GET_DOMINIO('TIPO_MONTO')`. El formulario SHALL mostrar ese mensaje y no emitir.

#### Scenario: Vencimiento sin fecha
- **WHEN** el vencimiento N° 2 no tiene `FECHA_HASTA`
- **THEN** se muestra "El vencimiento N° 2 no tiene fecha." y no se emite

#### Scenario: Tipo de monto fuera del dominio
- **WHEN** el vencimiento N° 1 llega a `PROC_INS_SEMI_FILTRO_COMP_VENC` con `TIPO_MONTO_DESCUENTO` que no es una `CADENA` de `PROC_GET_DOMINIO('TIPO_MONTO')`
- **THEN** devuelve `RESULTADO = 0` con "El vencimiento N° 1 tiene un tipo de monto inválido." y no inserta filas

#### Scenario: Monto negativo
- **WHEN** el vencimiento N° 1 tiene `PUNITORIO` o `DESCUENTO` menor a 0
- **THEN** se muestra "El vencimiento N° 1 tiene un punitorio negativo." (o "descuento negativo") y no se emite

#### Scenario: Descuento porcentual mayor a 100
- **WHEN** el vencimiento N° 1 tiene `TIPO_MONTO_DESCUENTO = 'Porcentaje'` y `DESCUENTO` mayor a 100
- **THEN** se muestra "El vencimiento N° 1 tiene un descuento mayor al 100 %." y no se emite

#### Scenario: Punitorio porcentual sin tope
- **WHEN** el vencimiento N° 1 tiene `TIPO_MONTO_PUNITORIO = 'Porcentaje'` y `PUNITORIO` mayor a 100
- **THEN** el vencimiento se acepta (un recargo no tiene tope)

#### Scenario: Fechas no crecientes
- **WHEN** la `FECHA_HASTA` del vencimiento N° 3 es anterior o igual a la del N° 2
- **THEN** se muestra "Las fechas de los vencimientos deben ser crecientes: el vencimiento N° 3 tiene una fecha anterior o igual a la del N° 2." y no se emite

### Requirement: Envío de los vencimientos a la emisión
Con vencimientos válidos, el formulario SHALL grabarlos como un lote en `SEMI_FILTRO_COMPROBANTES_VENC` (un `GENERADOR` nuevo de `GEN_SEMI_FILTRO_COMP_VENC`, `ORDEN` según la posición en la grilla) y pasar ese `GENERADOR` como `FILTRO_TABLA_VENC` a `PROC_GENCUPONES_EMITIRFECHA`. Cada cupón emitido SHALL llevar esos vencimientos en `PRE_VENCIMIENTOS_COMPROBANTES`.

#### Scenario: Emisión con dos vencimientos
- **WHEN** el usuario carga dos vencimientos válidos y emite
- **THEN** `PROC_INS_SEMI_FILTRO_COMP_VENC` devuelve un `GENERADOR` y `RESULTADO = 1`, `PROC_GENCUPONES_EMITIRFECHA` lo recibe en `FILTRO_TABLA_VENC`, y cada `COD_PREIMPRESION` generado tiene dos filas en `PRE_VENCIMIENTOS_COMPROBANTES` con `ORDEN` 1 y 2

#### Scenario: Recargo y descuento según el tipo de monto
- **WHEN** un vencimiento tiene `TIPO_MONTO_DESCUENTO = 'Porcentaje'` y `DESCUENTO = 10`, y el cupón suma 1000
- **THEN** su fila en `PRE_VENCIMIENTOS_COMPROBANTES` tiene `DESCUENTO = 100`; con `Importe` tendría `DESCUENTO = 10`

#### Scenario: Error al grabar los vencimientos
- **WHEN** la llamada a `PROC_INS_SEMI_FILTRO_COMP_VENC` falla (error de la base o de red)
- **THEN** se muestra el error con `BSAlert` y no se llama a `PROC_GENCUPONES_EMITIRFECHA`

### Requirement: Descarte del lote de vencimientos
Después de llamar a `PROC_GENCUPONES_EMITIRFECHA`, con éxito o con error, el formulario SHALL borrar el lote con `PROC_DEL_SEMI_FILTRO_COMP_VENC` para no dejar filas huérfanas en `SEMI_FILTRO_COMPROBANTES_VENC`.

#### Scenario: Lote descartado tras emitir
- **WHEN** termina la emisión con un `GENERADOR` dado
- **THEN** `SEMI_FILTRO_COMPROBANTES_VENC` no tiene filas con ese `GENERADOR`

### Requirement: Rama de emisión por cliente
`PROC_GENCUPONES_EMITIRFECHA` SHALL emitir por `A_EMITIR_COMPROBANTES_FECH_GRUP` cuando `PROC_EXISTE_PRECOMPILADOR2('PRJ_ZUNDA')` devuelve 1, y por `A_EMITIR_COMPROBANTES_FECHAS5` + `EMITIR_COMP_FECHAS_CONF2` en el resto, como en la base de Zunda. Su firma no cambia y no exige `FILTRO_TABLA_VENC`: `abm/emisiondechequeras` lo sigue llamando sin vencimientos.

#### Scenario: Base sin PRJ_ZUNDA
- **WHEN** se emite en una base donde `TABLA_PRECOMPILADORES.PRECOMPILADOR2` no tiene `PRJ_ZUNDA`
- **THEN** la emisión usa `EMITIR_COMP_FECHAS_CONF2`, igual que antes del cambio

#### Scenario: Llamada sin FILTRO_TABLA_VENC
- **WHEN** `abm/emisiondechequeras` llama a `PROC_GENCUPONES_EMITIRFECHA` sin `FILTRO_TABLA_VENC`
- **THEN** devuelve `SALIDA = 1` como antes, sin error por falta de vencimientos

### Requirement: Vencimientos en el comprobante impreso
Al imprimir un cupón emitido con vencimientos, `PROC_ASIG_NROCOMP_PREIMPPREJK3` SHALL asignarles a sus filas de `PRE_VENCIMIENTOS_COMPROBANTES` el mismo `COD_TALONARIO` y `NRO_COMPROBANTE` que al precomprobante, para que `PREIMP_ACTUALIZAR_COMPROBANTES` los copie a `VENCIMIENTOS_COMPROBANTES` con la misma fecha, orden y recargo.

#### Scenario: Cupón impreso con dos vencimientos
- **WHEN** desde `abm/ImpresionComprobantes` se imprime un precomprobante cuyo `COD_PREIMPRESION` tiene dos filas en `PRE_VENCIMIENTOS_COMPROBANTES` (`ORDEN` 1 y 2)
- **THEN** `VENCIMIENTOS_COMPROBANTES` tiene dos filas con el `COD_TALONARIO` y el `NRO_COMPROBANTE` asignados, `ORDEN` 1 y 2, y la `FECHA_VENCIMIENTO` y el `RECARGO` de cada fila de `PRE_VENCIMIENTOS_COMPROBANTES`

#### Scenario: Precomprobante sin vencimientos
- **WHEN** se imprime un precomprobante sin filas en `PRE_VENCIMIENTOS_COMPROBANTES`
- **THEN** se numera y se registra igual que antes, sin filas en `VENCIMIENTOS_COMPROBANTES` y sin error

#### Scenario: Varios precomprobantes en una impresión
- **WHEN** se imprimen juntos varios precomprobantes seleccionados de la misma transacción
- **THEN** los vencimientos de cada uno quedan en `VENCIMIENTOS_COMPROBANTES` con el número de su propio comprobante, sin mezclarse
