# generacion-cuotas-periodicas-pendientes Specification

## Purpose

Es el primer tramo interno del evento de click en "Imprimir": antes de emitir el reporte de deuda,
genera las cuotas periódicas pendientes de las categorías seleccionadas en la grilla (o de todas, si
no se seleccionó ninguna) hasta una fecha de corte, reusando el mecanismo de generación de cuotas
periódicas que ya existe en el sistema. No es una acción que el usuario dispare por separado.

## Requirements

### Requirement: Listado de categorías de cuota periódica
El sistema SHALL mostrar en `GRILLA_CATEGORIAS` todas las categorías de la tabla
`CAT_CUOTAS_PERIODICAS` al cargar el formulario, incluyendo el `COD_CAT_CUOTA_PERIODICA` de cada
fila.

#### Scenario: Carga del formulario
- **WHEN** el usuario abre el formulario
- **THEN** `GRILLA_CATEGORIAS` se llena con todas las filas de `CAT_CUOTAS_PERIODICAS`, cada una
  con su `COD_CAT_CUOTA_PERIODICA`

### Requirement: Validación de fecha de corte obligatoria
El sistema SHALL exigir que el campo `fecha_hasta` tenga un valor antes de generar cuotas
periódicas ni de emitir el reporte.

#### Scenario: Intento de impresión sin fecha cargada
- **WHEN** el usuario hace click en `BTN_IMPRIMIR` sin haber cargado un valor en `fecha_hasta`
- **THEN** el sistema muestra la alerta "Debe seleccionar una fecha." mediante `BSAlert` y no
  ejecuta ningún webservice ni emite el reporte

### Requirement: Generación de cuotas para categorías seleccionadas
El sistema SHALL generar las cuotas periódicas pendientes de las categorías seleccionadas en
`GRILLA_CATEGORIAS`, hasta la fecha cargada en `fecha_hasta`, como paso previo a emitir el reporte,
cuando el usuario selecciona una o más filas.

#### Scenario: Generación con categorías seleccionadas
- **WHEN** el usuario selecciona una o más filas en `GRILLA_CATEGORIAS`, carga `fecha_hasta` y
  hace click en `BTN_IMPRIMIR`
- **THEN** el sistema ejecuta `genfiltro` para obtener un código de filtro, ejecuta
  `InsertTablaTempFiltro` por cada fila seleccionada con `CLAVE_UNICA` = `COD_CAT_CUOTA_PERIODICA`
  de la fila y `FILTRO` = el código obtenido, y luego ejecuta `GENERAR_CUOTAS_PER_GRAL` con
  `FECHA_HASTA_EMISION` = `fecha_hasta` (formato `YYYY-MM-DD`) y `FILTRO_CAT_CUOTAS` = el código
  obtenido, mostrando un único spinner durante todo el proceso (generación + impresión) hasta que el
  reporte se abre

### Requirement: Generación de cuotas para todas las categorías
El sistema SHALL generar las cuotas periódicas pendientes de todas las categorías, como paso previo
a emitir el reporte, cuando el usuario no selecciona ninguna fila en `GRILLA_CATEGORIAS`.

#### Scenario: Generación sin selección de categorías
- **WHEN** el usuario no selecciona ninguna fila en `GRILLA_CATEGORIAS`, carga `fecha_hasta` y hace
  click en `BTN_IMPRIMIR`
- **THEN** el sistema ejecuta `GENERAR_CUOTAS_PER_GRAL` con `FECHA_HASTA_EMISION` = `fecha_hasta`
  (formato `YYYY-MM-DD`) y sin el parámetro `FILTRO_CAT_CUOTAS`, mostrando un único spinner durante
  todo el proceso (generación + impresión) hasta que el reporte se abre

### Requirement: Manejo de errores durante la generación
El sistema SHALL ocultar el spinner y notificar el error, sin emitir el reporte, si falla cualquiera
de los webservices invocados durante la generación de cuotas periódicas.

#### Scenario: Error en algún webservice del proceso
- **WHEN** falla la ejecución de `genfiltro`, `InsertTablaTempFiltro` o `GENERAR_CUOTAS_PER_GRAL`
- **THEN** el sistema oculta el spinner y notifica el error, y no continúa con la emisión del
  reporte
