## ADDED Requirements

### Requirement: Agregar solo las líneas nuevas
Si el período ya tiene cartola, `PROC_IMPORT_CARTOLA` SHALL conservar lo ya importado y grabar solo las líneas
del archivo que el período todavía no tiene, devolviendo en `LINEAS_YA_IMPORTADAS` cuántas ya estaban. Una línea
ya está importada cuando el período tiene otra con la misma fecha, `DEBE`, `HABER`, `CONCEPTO` y
`COD_MOVIMIENTO_BANCO`; si el archivo trae varias líneas con esa misma clave, se compara por cantidad (el período
con 1 y el archivo con 2 agrega 1).

#### Scenario: Archivo actualizado con los movimientos del día
- **WHEN** el período tiene 30 movimientos importados y el usuario sube el mismo archivo con 2 movimientos más
- **THEN** `PROC_IMPORT_CARTOLA` devuelve `RESULTADO = 1`, `LINEAS = 2` y `LINEAS_YA_IMPORTADAS = 30`
- **AND** el período queda con 32 movimientos y los 30 anteriores no cambian

#### Scenario: Dos pagos idénticos el mismo día
- **WHEN** el período tiene un movimiento y el archivo trae dos con igual fecha, importes, concepto y código
- **THEN** se agrega uno y `LINEAS_YA_IMPORTADAS = 1`

#### Scenario: Mismo archivo otra vez
- **WHEN** el usuario importa un archivo cuyas líneas ya están todas en el período
- **THEN** `LINEAS = 0`, `LINEAS_YA_IMPORTADAS` es el total y no se graba nada

#### Scenario: Período sin cartola
- **WHEN** el período no tiene cartola
- **THEN** se importan todas las líneas como antes y `LINEAS_YA_IMPORTADAS = 0`

### Requirement: Vista previa de lo nuevo
`PROC_LIST_VISTA_PREVIA_CARTOLA` SHALL mostrar y sumar solo las líneas que se importarían (`TOTAL_LINEAS` y los
totales son los de las nuevas), devolver `LINEAS_YA_IMPORTADAS` y `EXISTENTES_AUSENTES` (filas del período, dentro
del rango de fechas del archivo, que el archivo no trae; solo informativo), y la pantalla SHALL mostrarlos.

#### Scenario: Aviso de ausentes
- **WHEN** el período tiene 3 movimientos entre el 1 y el 10 que el archivo nuevo ya no trae
- **THEN** `EXISTENTES_AUSENTES = 3`, no se borra ni se modifica ninguno y la pantalla lo informa

#### Scenario: Todo ya importado
- **WHEN** todas las líneas del archivo ya están en el período
- **THEN** la vista previa devuelve `RESULTADO = 1` sin líneas nuevas y la pantalla informa "0 nuevas, N ya importadas"

## MODIFIED Requirements

### Requirement: Período conciliado o cerrado
`PROC_IMPORT_CARTOLA` SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR` que lo explique, sin grabar nada, si
el período está cerrado (`FECHA_CIERRE` cargada). Un período con movimientos conciliados NO SHALL bloquear la
importación: lo conciliado no se toca y solo se agregan las líneas nuevas.

#### Scenario: Período cerrado
- **WHEN** el usuario importa en un período cerrado
- **THEN** no se graba nada y `BSAlert` muestra que el período está cerrado

#### Scenario: Período con movimientos conciliados
- **WHEN** el usuario importa en un período que tiene movimientos conciliados
- **THEN** se agregan las líneas nuevas y los movimientos conciliados siguen conciliados
