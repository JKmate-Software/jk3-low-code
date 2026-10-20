# modos-coloreado-parcelas Specification

## Purpose

Define los tres modos de coloreado de las parcelas en el mapa SVG de `abm/mapaManzanas` (estado /
mantenimiento / tipo de contrato), su exclusión mutua y la leyenda derivada de cada modo.

## Requirements

### Requirement: Modo de coloreado por defecto (ESTADOS)
Con los checkboxes `CHECKMANTENIMIENTOS` y `CHECKTIPOSCONTR` destildados, el mapa SHALL colorear
cada parcela según `ESTADOS_PARCELA.COLOR_WEB`, igual que el comportamiento actual.

#### Scenario: Sin ningún check tildado
- **WHEN** se dibuja una manzana con ambos checkboxes destildados
- **THEN** cada parcela se pinta con el `COLOR_WEB` de su fila en `ESTADOS_PARCELA`

### Requirement: Modo de coloreado por mantenimiento
Al tildar `CHECKMANTENIMIENTOS`, el mapa SHALL colorear cada parcela según el `COLOR_MANT_WEB`
devuelto por `PROC_DATOS_MAPA_PARC_X_MAN2` para su `ESTADO_MANT`, y la leyenda del HTMLBOX
`Estados` SHALL listar únicamente los estados de deuda presentes en la manzana dibujada.

#### Scenario: Tildar "Visualizar Mantenimientos"
- **WHEN** el usuario tilda `CHECKMANTENIMIENTOS` con una manzana ya dibujada
- **THEN** `cambiarModo()` repinta cada parcela con el `COLOR_MANT_WEB` correspondiente a su
  `ESTADO_MANT` y `renderLeyenda('MANTENIMIENTOS')` lista solo los estados de deuda presentes en
  esa manzana

#### Scenario: Parcela sin propuesta de mantenimiento
- **WHEN** una parcela trae `COD_ESTADO_MANT = -1`
- **THEN** se pinta y se etiqueta en la leyenda como `SIN MANT`, usando el `COLOR_MANT_WEB` de la
  fila `ESTADOS_DEUDAS` con `COD_ESTADO_DEUDA = -1`

### Requirement: Modo de coloreado por tipo de contrato
Al tildar `CHECKTIPOSCONTR`, el mapa SHALL colorear cada parcela según el `COLOR_TIPO_CONT_WEB`
devuelto por `PROC_DATOS_MAPA_PARC_X_MAN2` para su `COD_ESTADO_TIPO_CONT`, y la leyenda SHALL
listar únicamente los tipos de contrato presentes en la manzana dibujada.

#### Scenario: Tildar "Visualizar Tipos Contratos"
- **WHEN** el usuario tilda `CHECKTIPOSCONTR` con una manzana ya dibujada
- **THEN** `cambiarModo()` repinta cada parcela con el `COLOR_TIPO_CONT_WEB` correspondiente y
  `renderLeyenda('TIPOS_CONTRATO')` lista solo los tipos de contrato presentes en esa manzana

#### Scenario: Parcela sin contrato vigente
- **WHEN** una parcela no tiene un contrato vigente asociado
- **THEN** `colorDeParcela()` la pinta gris y la etiqueta como `SIN CONTRATO`, resuelto en el
  cliente (no hay fila centinela en `TIPOS_CONTRATOS` para este caso)

### Requirement: Exclusión mutua entre los checkboxes de modo
`CHECKMANTENIMIENTOS` y `CHECKTIPOSCONTR` SHALL ser mutuamente excluyentes: tildar uno SHALL
destildar el otro automáticamente. Esto corrige el comportamiento del Delphi `UGraficoParque`,
donde ambos checks son independientes y pueden desincronizar el mapa con la leyenda.

#### Scenario: Tildar un check estando el otro ya tildado
- **WHEN** el usuario tilda `CHECKTIPOSCONTR` mientras `CHECKMANTENIMIENTOS` ya está tildado
- **THEN** el evento `onChange` de `CHECKTIPOSCONTR` destilda `CHECKMANTENIMIENTOS` antes de
  repintar, dejando un único modo activo

### Requirement: Cambio de modo sin llamada de red
Cambiar de modo de coloreado SHALL repintar las parcelas ya dibujadas a partir de la respuesta
cacheada de `datosMapaPacXMan`, sin emitir una nueva request al webservice ni reconstruir el SVG,
preservando el zoom y el desplazamiento de Panzoom.

#### Scenario: Cambiar de modo sobre una manzana ya dibujada
- **WHEN** el usuario tilda o destilda cualquiera de los dos checkboxes con una manzana ya
  dibujada y con zoom/desplazamiento aplicados
- **THEN** no se dispara ninguna request nueva a `datosMapaPacXMan`, el SVG no se reconstruye, y
  el zoom/desplazamiento previos se mantienen sin cambios

### Requirement: Color faltante mostrado como gris pero nombrado en la leyenda
Cuando el `COLOR_WEB`/`COLOR_MANT_WEB`/`COLOR_TIPO_CONT_WEB` de un valor es `NULL` (por ejemplo el
estado `CANCELADO` de `ESTADOS_DEUDAS`, o cualquier fila de `TIPOS_CONTRATOS` sin color migrado),
la parcela SHALL pintarse gris pero SHALL seguir apareciendo nombrada en la leyenda del modo
activo.

#### Scenario: Valor con color NULL
- **WHEN** una parcela pertenece a un estado/tipo cuyo color en base es `NULL`
- **THEN** `colorDeParcela()` la pinta con el gris por defecto y `renderLeyenda()` igual incluye
  ese estado/tipo por nombre en la leyenda

### Requirement: Checkboxes de modo deshabilitados en "Todas las Manzanas"
En la vista "Todas las Manzanas", `CHECKMANTENIMIENTOS` y `CHECKTIPOSCONTR` SHALL estar
deshabilitados, y SHALL rehabilitarse al dibujar una manzana puntual.

#### Scenario: Entrar a "Todas las Manzanas"
- **WHEN** el usuario abre la vista "Todas las Manzanas"
- **THEN** ambos checkboxes de modo quedan deshabilitados

#### Scenario: Volver a una manzana puntual
- **WHEN** el usuario dibuja una manzana puntual después de haber estado en "Todas las Manzanas"
- **THEN** ambos checkboxes de modo vuelven a estar habilitados

### Requirement: Parcela resaltada conserva su resalte al cambiar de modo
Una parcela resaltada en amarillo por `Alerta()` SHALL seguir amarilla ante un cambio de modo, y
al dejar de estar resaltada SHALL recuperar el `COLOR_WEB` del modo activo sin quedar con un `#`
duplicado.

#### Scenario: Cambiar de modo con una parcela resaltada
- **WHEN** una parcela está resaltada en amarillo por `Alerta()` y el usuario cambia de modo de
  coloreado
- **THEN** la parcela permanece amarilla durante el cambio de modo

#### Scenario: Quitar el resalte de una parcela con color de fondo con almohadilla
- **WHEN** `Alerta()` restaura el color de una parcela cuyo `COLOR_WEB` de origen ya incluye `#`
  (por ejemplo el estado LIBRE, `#c7c2c2`)
- **THEN** el color restaurado es un único `#c7c2c2`, sin `##` duplicado
