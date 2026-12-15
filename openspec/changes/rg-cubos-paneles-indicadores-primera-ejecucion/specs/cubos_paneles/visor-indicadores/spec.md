## Purpose

Define cómo el visor "Cubos Paneles" (formulario 100841153) aplica los indicadores de un panel
(`INDICADORES_PANELES`, leídos con el webservice `getIndicadoresPaneles`) al armar la grilla: qué
columnas suma y cuáles agrupa, desde la primera ejecución.

## ADDED Requirements

### Requirement: Indicadores aplicados desde la primera ejecución
Al ejecutar un panel con el botón `btnCuboPanel`, el visor SHALL leer los indicadores del panel
(`getIndicadoresPaneles`) antes de armar la grilla `#grid_export`. Cada columna Fila cuyo `CAMPO`
sea un indicador con operación `Sumar` SHALL mostrarse con su total (formato moneda) y SHALL quedar
fuera de la agrupación. El resultado de la primera ejecución SHALL ser igual al de las siguientes con
los mismos parámetros.

#### Scenario: Primera ejecución de un panel con indicadores
- **WHEN** el usuario abre el formulario, elige en `PANEL` un panel con indicadores `Sumar` (p. ej.
  "Origen y Aplicacion de Fondos Detallado", con DEBE y HABER), construye el panel, carga los
  parámetros y presiona `btnCuboPanel` por primera vez
- **THEN** la grilla agrupa solo por las dimensiones que no son indicadores y DEBE/HABER muestran
  sus totales por grupo y el total general, sin abrir un grupo por cada importe

#### Scenario: Segunda ejecución con los mismos parámetros
- **WHEN** el usuario vuelve a presionar `btnCuboPanel` sin cambiar el panel ni los parámetros
- **THEN** la grilla muestra los mismos grupos y totales que en la primera ejecución

### Requirement: Indicadores del panel elegido al cambiar de panel
Cada ejecución SHALL usar solo los indicadores del panel seleccionado en ese momento en `PANEL`. Los
indicadores de un panel ejecutado antes en la misma sesión no SHALL afectar la grilla de otro panel.

#### Scenario: Cambio de un panel a otro
- **WHEN** el usuario ejecuta el panel A y, sin recargar el formulario, elige el panel B, lo
  construye y presiona `btnCuboPanel`
- **THEN** la grilla de B suma y excluye de la agrupación solo los indicadores de B; una columna de
  B que es indicador en A pero no en B se agrupa como dimensión

### Requirement: Paneles sin indicadores sin cambios
Un panel sin filas en `INDICADORES_PANELES` SHALL mostrarse igual que antes del cambio: todas sus
columnas Fila agrupan y no hay sumas.

#### Scenario: Ejecución de un panel sin indicadores
- **WHEN** el usuario ejecuta un panel sin indicadores
- **THEN** la grilla agrupa por todas las columnas Fila, como antes del cambio, y el combo
  `#indicadores` queda vacío

### Requirement: Error al leer los indicadores visible y sin grilla vacía
Si falla la llamada a `getIndicadoresPaneles`, el visor SHALL mostrar el error con `BSAlert`, SHALL
armar la grilla igual sin sumas (todas las columnas Fila agrupan) y SHALL ocultar el spinner
`#spinnerPanel`.

#### Scenario: Falla getIndicadoresPaneles
- **WHEN** el usuario presiona `btnCuboPanel` y la llamada a `getIndicadoresPaneles` devuelve error
- **THEN** aparece un `BSAlert` con el detalle del error, la grilla muestra los datos agrupados sin
  totales de indicadores y el spinner `#spinnerPanel` no queda visible

### Requirement: Resto del visor sin cambios
La exportación a Excel (`exportarExcel`), el gráfico (combos `#ejeX`/`#ejeY`/`#indicadores`), los
filtros por dimensión y el movimiento de dimensiones entre barra y filas SHALL comportarse igual que
antes del cambio.

#### Scenario: Exportar a Excel
- **WHEN** el usuario presiona `exportarExcel` con un panel y parámetros cargados
- **THEN** se descarga el Excel con los mismos datos que antes del cambio

#### Scenario: Mover una dimensión después de ejecutar
- **WHEN** después de ejecutar un panel con indicadores el usuario pasa una dimensión de la barra a
  filas (o al revés) o reordena las filas
- **THEN** la grilla se rearma con los indicadores sumados y fuera de la agrupación
