# filtro-usuario-sucursal-opcional Specification

## Purpose

Permite acotar la consulta de reversiones de fondos por usuario y/o sucursal sin obligar a
completar esos campos, y muestra la sucursal de cada reversión en el resultado.

## Requirements

### Requirement: Filtro opcional por usuario y sucursal en PROC_MOVIMIENTOS_REVERSION
`PROC_MOVIMIENTOS_REVERSION` SHALL aceptar `COD_USUARIO` y `COD_SUCURSAL` como parámetros
opcionales (pueden llegar `NULL`) y SHALL aplicar el filtro correspondiente solo cuando el
parámetro viene informado.

#### Scenario: Consulta sin usuario ni sucursal informados
- **WHEN** se invoca `PROC_MOVIMIENTOS_REVERSION` con `COD_USUARIO` y `COD_SUCURSAL` nulos y un
  rango de fechas válido
- **THEN** el SP devuelve todas las reversiones del rango de fechas, sin descartar ninguna por
  usuario o sucursal

#### Scenario: Consulta con sucursal informada
- **WHEN** se invoca `PROC_MOVIMIENTOS_REVERSION` con `COD_SUCURSAL` informado
- **THEN** el SP devuelve únicamente las reversiones cuyo comprobante pertenece a esa sucursal

### Requirement: Filtro de usuario matchea contra usuario de caja o usuario que creó el movimiento
Cuando `COD_USUARIO` viene informado, `PROC_MOVIMIENTOS_REVERSION` SHALL devolver las reversiones
donde ese usuario coincide con `COD_USUARIO` (usuario de caja) **o** con `COD_USUARIO_CREO`
(quien creó el movimiento), sin exigir que coincida con ambos a la vez.

#### Scenario: Usuario informado coincide solo como usuario de caja
- **WHEN** se invoca `PROC_MOVIMIENTOS_REVERSION` con `COD_USUARIO = X` y existe una reversión
  donde `MOVIMIENTOS_FONDOS.COD_USUARIO = X` pero `COD_USUARIO_CREO <> X`
- **THEN** esa reversión se incluye en el resultado

#### Scenario: Usuario informado coincide solo como usuario que creó el movimiento
- **WHEN** se invoca `PROC_MOVIMIENTOS_REVERSION` con `COD_USUARIO = X` y existe una reversión
  donde `MOVIMIENTOS_FONDOS.COD_USUARIO_CREO = X` pero `COD_USUARIO <> X`
- **THEN** esa reversión se incluye en el resultado

### Requirement: Sucursal visible en el resultado y en la grilla
`PROC_MOVIMIENTOS_REVERSION` SHALL devolver el nombre de la sucursal de cada reversión, resuelta
a partir del comprobante asociado, y la grilla `grillita` del formulario `consultas_reversiones`
SHALL mostrar esa sucursal en una columna visible.

#### Scenario: Resultado incluye la sucursal del movimiento
- **WHEN** se invoca `PROC_MOVIMIENTOS_REVERSION` con cualquier filtro válido
- **THEN** cada fila del resultado incluye el nombre de la sucursal del comprobante de la
  reversión

#### Scenario: La grilla muestra la columna Sucursal
- **WHEN** el usuario ejecuta una consulta desde el formulario `consultas_reversiones`
- **THEN** la grilla `grillita` muestra una columna "Sucursal" con el valor devuelto por el SP
  para cada fila

### Requirement: Usuario y sucursal dejan de ser obligatorios en el formulario
El evento `CONTROL_FORM_1117412096_CLICK` (botón "Consultar") SHALL dejar de validar como
obligatorios los campos Usuario y Sucursal, manteniendo obligatorias las validaciones de
`fecha_desde` y `fecha_hasta`.

#### Scenario: Consultar sin completar Usuario ni Sucursal
- **WHEN** el usuario completa `fecha_desde` y `fecha_hasta` pero deja vacíos Usuario y Sucursal,
  y hace clic en "Consultar"
- **THEN** no se muestra ningún `BSAlert` bloqueante y se ejecuta la consulta enviando `NULL`
  para `COD_USUARIO` y `COD_SUCURSAL`

#### Scenario: Consultar sin completar fecha_desde o fecha_hasta
- **WHEN** el usuario hace clic en "Consultar" con `fecha_desde` o `fecha_hasta` vacíos
- **THEN** se muestra un `BSAlert` bloqueante y no se ejecuta la consulta, igual que hoy
