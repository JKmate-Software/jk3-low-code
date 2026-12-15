# Spec Delta

## MODIFIED Requirements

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
