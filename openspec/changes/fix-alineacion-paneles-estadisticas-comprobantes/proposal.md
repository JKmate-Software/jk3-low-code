## Why

En el tab "Estadisticas" del formulario **Consulta de Comprobantes** (`1112514029-consulta_de_comprobantes`), el botón `btnRefrescarEstadisticas` (agregado en el ticket #71088) y los 3 paneles de estadísticas ("Pendientes por generar", "Pendientes por presentar", "Mínimos requeridos por lote") son controles hermanos dentro del mismo contenedor (`CONTROL_FORM_111747468`), todos con `RESPONSIVE: col-md-4`. Al ser 4 elementos de un tercio de pantalla dentro de la misma grilla Bootstrap, los primeros 3 (botón + "Pendientes por generar" + "Pendientes por presentar") completan la primera fila (12 columnas) y el cuarto ("Mínimos requeridos por lote") pasa solo a una segunda fila, pegado a la izquierda con espacio vacío a la derecha. El resultado visual es que el botón queda mezclado en la misma fila que dos de los tres paneles, y el tercer panel queda desalineado respecto de los otros dos.

## What Changes

- Agrupar los 3 paneles ("Pendientes por generar", "Pendientes por presentar", "Mínimos requeridos por lote") dentro de un contenedor nuevo (`DIV`, `col-md-12`), hijo de `CONTROL_FORM_111747468` y hermano del botón `btnRefrescarEstadisticas`, para que formen su propia fila Bootstrap independiente de la fila del botón.
- Mover los 3 paneles existentes (`111747477`, `111747469`, `111747473`) de padre `111747468` al nuevo contenedor, conservando su `RESPONSIVE: col-md-4` y su orden relativo actual (Pendientes por generar, Pendientes por presentar, Mínimos requeridos por lote).
- No se modifica el ancho ni la posición del botón `btnRefrescarEstadisticas` (sigue `col-md-4`, `ORDEN: 0`, arriba de todo): al ocupar el nuevo contenedor de paneles el 100% del ancho (`col-md-12`), automáticamente pasa a una fila propia debajo del botón sin necesidad de tocarlo.
- Compilar el formulario (`compilar_y_previsualizar`) para reflejar la nueva estructura en `form.html`.

## Capabilities

### Modified Capabilities
- `consulta_de_comprobantes/consulta-comprobantes-estadisticas`: se agrega el requisito de que los 3 paneles de estadísticas estén alineados entre sí en una misma fila, ubicada debajo del botón de refresco (no se modifica el requisito existente sobre el ancho/posición del botón).

## Impact

- Formulario Low-Code afectado: `1112514029-consulta_de_comprobantes` (`Z:\desarrollo\Forms\1112514029-consulta_de_comprobantes\`).
- Estructura del formulario: nuevo control `DIV` (`COD_TIPO_CONTROL: 10`, `col-md-12`) dentro de `CONTROL_FORM_111747468`, creado con la tool MCP `crear_control`; reubicación de los controles `111747477`, `111747469` y `111747473` (cambio de `COD_PROCESO_SIST_CONTROL_PADRE`) hacia el nuevo `DIV`, vía `modificar_control`.
- Tools MCP a usar: `crear_control`, `modificar_control`, `compilar_y_previsualizar`, `obtener_estado_formulario` (verificación).
- Sin cambios de esquema de base de datos.
- Sin cambios en `llenarEstadisticas()`, en el evento `click` de `btnRefrescarEstadisticas`, ni en las grillas `G_COMPROBANTES`/`G_DEVUELTOS2` o sus botones asociados.
- Sin dependencias nuevas a declarar en `dependencias.json`.
- Usuarios afectados: operadores que consultan el tab "Estadisticas" del formulario Consulta de Comprobantes.
