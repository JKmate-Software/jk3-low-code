# visualizacion-mapa-parcelas-contiguas Specification

## Purpose

Permite a un usuario buscar una parcela por legajo y visualizar su mapa de parcelas contiguas
(vista chica 3x3 o grande 6x6), con color por estado de parcela opcional, en un único formulario
Low-Code JK3 que reemplaza funcionalmente a los dos formularios Delphi equivalentes.

## Requirements

### Requirement: Búsqueda de parcela por legajo
El formulario SHALL permitir buscar una parcela por legajo mediante el control de búsqueda que usa
el browser `buscarParcelaxLeg` (cod. 1003823), y al seleccionar un resultado SHALL disparar
automáticamente la consulta del mapa de parcelas contiguas para esa parcela, sin requerir un paso
adicional de confirmación.

#### Scenario: Selección de una parcela existente
- **WHEN** el usuario escribe un legajo en el buscador y selecciona una coincidencia del browser
  `buscarParcelaxLeg`
- **THEN** el formulario consulta el webservice sobre `PROC_DATOS_PARCELAS_CONTIG_JK3` con el
  `COD_PARCELA` de la parcela seleccionada y renderiza el mapa correspondiente

### Requirement: Vista grande del mapa (6x6)
Por defecto, o al seleccionar la opción "Grande", el formulario SHALL mostrar las 36 celdas
devueltas por `PROC_DATOS_PARCELAS_CONTIG_JK3` (`VISTA_IN = 1`), organizadas en una grilla de 6
filas por 6 columnas, con la celda de la parcela origen (`ES_ORIGEN = 1`) resaltada y las celdas de
la misma manzana lógica (`ES_MISMA_MANZANA = 1`) visualmente distinguidas del resto.

#### Scenario: Render de la grilla grande
- **WHEN** el webservice devuelve 36 filas con `RESULTADO = 1` para `VISTA_IN = 1`
- **THEN** el formulario pinta una grilla de 6x6 celdas, la celda con `ES_ORIGEN = 1` se muestra con
  borde grueso, negrita y fuente más grande que el resto, y las celdas con `ES_MISMA_MANZANA = 1` se
  separan visualmente de las demás con un borde grueso cada 2 celdas

#### Scenario: Celdas vacías en el borde del mapa
- **WHEN** una fila devuelta trae `COD_PARCELA` NULL (celda sin parcela física)
- **THEN** esa celda se muestra vacía, sin color de fondo, sin quedar negra ni con ningún color por
  defecto distinto de vacío

### Requirement: Vista chica del mapa (3x3)
Al seleccionar la opción "Chica", el formulario SHALL mostrar las 9 celdas devueltas por
`PROC_DATOS_PARCELAS_CONTIG_JK3` (`VISTA_IN = 0`), organizadas en una grilla de 3 filas por 3
columnas con la parcela origen siempre en el centro.

#### Scenario: Cambio de vista grande a chica
- **WHEN** el usuario tiene el mapa grande visible y cambia el radio button a "Chica"
- **THEN** el formulario vuelve a llamar al webservice con `VISTA_IN = 0` y renderiza exactamente las
  9 celdas que rodean a la parcela origen, con el origen al centro de la grilla 3x3

### Requirement: Color por estado de parcela, activable
El formulario SHALL permitir alternar, mediante un radio button, entre pintar cada celda con el
color de fondo del estado de la parcela (`COLOR_WEB`, en formato `#rrggbb`) o mostrar todas las
celdas sin color de fondo, conservando en ambos casos el texto, el resaltado del origen y los
bordes de manzana. El color de texto de cada celda SHALL calcularse en función de la luminancia del
color de fondo, para mantenerse legible tanto sobre colores claros como oscuros.

#### Scenario: Activar color por estado
- **WHEN** el usuario selecciona la opción "Pintar por estado"
- **THEN** cada celda con `COD_PARCELA` no nulo se pinta con el `COLOR_WEB` devuelto para esa celda,
  y el color del texto se elige blanco o negro según la luminancia de ese color de fondo

#### Scenario: Desactivar color por estado
- **WHEN** el usuario selecciona la opción "Sin color"
- **THEN** ninguna celda muestra color de fondo, pero el texto, el resaltado de la celda origen y los
  bordes de separación de manzana se mantienen sin cambios

### Requirement: Impresión del mapa
El formulario SHALL ofrecer una acción de impresión que genere una salida imprimible del mapa
actualmente visible (vista y color seleccionados), incluyendo el legajo de la parcela consultada.

#### Scenario: Imprimir el mapa visible
- **WHEN** el usuario tiene un mapa renderizado (chico o grande, con o sin color) y hace clic en
  "Imprimir"
- **THEN** se genera una salida imprimible que muestra el mismo mapa visible en pantalla, con el
  legajo de la parcela consultada visible en la salida

### Requirement: Reporte de error de consulta
Si `PROC_DATOS_PARCELAS_CONTIG_JK3` devuelve `RESULTADO = 0`, el formulario SHALL mostrar el mensaje
de `MENSAJE_ERROR` al usuario en vez de intentar renderizar una grilla vacía o parcial.

#### Scenario: El SP devuelve error
- **WHEN** el webservice responde con una única fila con `RESULTADO = 0` y `MENSAJE_ERROR` cargado
- **THEN** el formulario muestra ese mensaje de error al usuario y no dibuja ninguna celda del mapa

### Requirement: Los formularios Delphi existentes no se alteran
Los formularios Delphi `FormVisualizarParcelasContiguas` y `FormVisualizarParcelasContiguasGRANDE`,
y los stored procedures que consumen (`PROC_DATOS_PARCELAS_CONTIGUAS` y
`PROC_DATOS_PARCELAS_CONTIGUAS2`), SHALL seguir funcionando exactamente igual que antes de este
cambio.

#### Scenario: Uso del Delphi en paralelo al formulario web nuevo
- **WHEN** un usuario abre `FormVisualizarParcelasContiguasGRANDE` en el cliente Delphi después de
  publicado el formulario web nuevo
- **THEN** el comportamiento (datos, colores, impresión) es idéntico al que tenía antes de este
  cambio
