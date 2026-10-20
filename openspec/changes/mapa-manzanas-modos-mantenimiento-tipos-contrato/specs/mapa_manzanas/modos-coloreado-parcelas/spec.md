## Purpose

Define con qué criterio se colorean las parcelas del mapa de manzanas del parque y qué leyenda las
acompaña, permitiendo al usuario alternar entre el estado de la parcela, el estado de deuda de
mantenimiento de su propuesta y el tipo de contrato vigente sobre ella.

## ADDED Requirements

### Requirement: Modos de coloreado disponibles

El formulario `1002011517-mapaManzanas` SHALL ofrecer tres modos de coloreado de las parcelas de la
manzana dibujada: `ESTADOS` (estado de parcela, tomado de `ESTADOS_PARCELA`), `MANTENIMIENTOS` (estado de
deuda de mantenimiento, tomado de `ESTADOS_DEUDAS`) y `TIPOS_CONTRATO` (tipo de contrato vigente, tomado
de `TIPOS_CONTRATOS`).

El modo se selecciona con dos controles `INPUT CHECK` ubicados en el div `Div_Lateral`, inmediatamente
antes del `HTMLBOX Estados`: **Visualizar Mantenimientos** y **Visualizar Tipos Contratos**. Con los dos
destildados el modo activo es `ESTADOS`.

#### Scenario: Modo por defecto al abrir el formulario

- **WHEN** el usuario abre `abm/mapaManzanas` y dibuja una manzana
- **THEN** los dos `INPUT CHECK` están destildados
- **AND** las parcelas se pintan con `COLOR_WEB` de `ESTADOS_PARCELA`, tal como devuelve
  `PROC_DATOS_MAPA_PARC_X_MAN2`

#### Scenario: Activar el modo Mantenimientos

- **WHEN** el usuario tilda **Visualizar Mantenimientos**
- **THEN** cada parcela se pinta con el `COLOR_MANT_WEB` correspondiente a su `COD_ESTADO_MANT`

#### Scenario: Activar el modo Tipos Contratos

- **WHEN** el usuario tilda **Visualizar Tipos Contratos**
- **THEN** cada parcela se pinta con el `COLOR_TIPO_CONT_WEB` correspondiente a su
  `COD_ESTADO_TIPO_CONT`

#### Scenario: Volver al modo Estados

- **WHEN** el usuario destilda el `INPUT CHECK` que estaba tildado
- **THEN** el modo activo vuelve a `ESTADOS` y las parcelas recuperan el color de `ESTADOS_PARCELA`

### Requirement: Exclusividad mutua de los dos checks

Los dos `INPUT CHECK` SHALL ser mutuamente excluyentes: no puede haber más de uno tildado a la vez. Esto
corrige el comportamiento del formulario Delphi `UGraficoParque`, donde `CheckMantenimientos` y
`checktiposcontr` son independientes y tildar ambos deja el mapa pintado con un criterio y la leyenda con
otro.

#### Scenario: Tildar uno con el otro ya tildado

- **WHEN** el usuario tiene tildado **Visualizar Mantenimientos** y tilda **Visualizar Tipos Contratos**
- **THEN** **Visualizar Mantenimientos** queda destildado
- **AND** el mapa y la leyenda pasan íntegramente al modo `TIPOS_CONTRATO`, sin estados intermedios en
  los que mapa y leyenda respondan a criterios distintos

### Requirement: Repintado sin recargar datos

El cambio de modo SHALL repintar las parcelas ya dibujadas sin invocar nuevamente el webservice
`datosMapaPacXMan`. Los tres criterios de color viajan en la misma respuesta del procedure, y las
manzanas del parque llegan a 2406 parcelas.

#### Scenario: Cambio de modo sobre una manzana ya dibujada

- **WHEN** el usuario cambia de modo con una manzana dibujada en pantalla
- **THEN** no se emite ninguna llamada nueva a `datosMapaPacXMan`
- **AND** los `<polygon>` existentes cambian de color sin que se reconstruya el SVG, conservando el nivel
  de zoom y el desplazamiento del Panzoom

### Requirement: Leyenda acorde al modo activo

El `HTMLBOX Estados` SHALL mostrar la leyenda del modo activo, construida a partir de los valores
efectivamente presentes en la manzana dibujada, sin repetir entradas y ordenada alfabéticamente por
nombre.

#### Scenario: Leyenda en modo Mantenimientos

- **WHEN** el modo activo es `MANTENIMIENTOS`
- **THEN** la leyenda lista un renglón por cada `ESTADO_MANT` distinto presente en la manzana, con su
  `COLOR_MANT_WEB`
- **AND** no lista estados de `ESTADOS_DEUDAS` que no tengan ninguna parcela en esa manzana

#### Scenario: Leyenda en modo Tipos Contratos

- **WHEN** el modo activo es `TIPOS_CONTRATO`
- **THEN** la leyenda lista un renglón por cada `TIPO_CONTRATO` distinto presente en la manzana, con su
  `COLOR_TIPO_CONT_WEB`

#### Scenario: Cambio de manzana con un modo activo

- **WHEN** el usuario dibuja otra manzana teniendo un modo distinto de `ESTADOS` activo
- **THEN** el modo se mantiene
- **AND** la leyenda se recalcula con los valores presentes en la manzana nueva

### Requirement: Parcelas sin dato para el criterio activo

Cada modo SHALL representar explícitamente las parcelas que no tienen valor para su criterio, en vez de
dejarlas sin pintar o arrastrar el color de otro modo.

#### Scenario: Parcela sin mantenimiento

- **WHEN** el modo activo es `MANTENIMIENTOS` y una parcela tiene `COD_ESTADO_MANT = -1` — sin propuesta,
  o sin estado de deuda activo en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** se pinta con el color de la fila `COD_ESTADO_DEUDA = -1` de `ESTADOS_DEUDAS`
- **AND** la leyenda la identifica con el nombre de esa fila, `SIN MANT`

#### Scenario: Parcela sin contrato vigente

- **WHEN** el modo activo es `TIPOS_CONTRATO` y una parcela tiene `COD_ESTADO_TIPO_CONT` nulo
- **THEN** se pinta de gris y la leyenda la identifica como `SIN CONTRATO`
- **AND** ese valor se resuelve en el cliente, sin agregar una fila centinela a `TIPOS_CONTRATOS`

#### Scenario: Valor sin color cargado en la tabla

- **WHEN** el modo activo es `TIPOS_CONTRATO` o `MANTENIMIENTOS` y el `COLOR_WEB` de la fila
  correspondiente en `TIPOS_CONTRATOS` o `ESTADOS_DEUDAS` es nulo — el caso de los 82 tipos de contrato
  sin color y del estado de deuda `CANCELADO`
- **THEN** la parcela se pinta de gris
- **AND** la leyenda igualmente lista el nombre del tipo de contrato o del estado de deuda, para que el
  usuario vea que falta el color y no que falta el valor

### Requirement: Modos inaplicables en la vista de todas las manzanas

En la vista que dibuja todas las manzanas del parque (`BuscarTodasLasManzanas()`) el color representa a
la manzana, no a la parcela, por lo que los tres modos no aplican. Los dos `INPUT CHECK` SHALL quedar
deshabilitados mientras esa vista esté activa.

#### Scenario: Entrar a la vista de todas las manzanas

- **WHEN** se muestra la vista de todas las manzanas
- **THEN** los dos `INPUT CHECK` quedan deshabilitados

#### Scenario: Volver a una manzana puntual

- **WHEN** el usuario dibuja una manzana puntual
- **THEN** los dos `INPUT CHECK` vuelven a estar habilitados con el modo que estaba activo

### Requirement: Consistencia del resaltado de parcela buscada

Los buscadores por parcela, DNI, cliente, contrato e inhumado resaltan en amarillo la parcela encontrada
y guardan su color previo para restaurarlo. Ese color guardado SHALL corresponder siempre al modo activo,
y su restauración SHALL producir un color válido.

#### Scenario: Cambio de modo con una parcela resaltada

- **WHEN** hay una parcela resaltada en amarillo y el usuario cambia de modo
- **THEN** la parcela sigue resaltada en amarillo
- **AND** al dejar de estar resaltada recupera el color que le corresponde en el modo nuevo, no en el
  anterior

#### Scenario: Restauración de un color que ya incluye almohadilla

- **WHEN** se restaura el color de una parcela cuyo `COLOR_WEB` viene de la tabla con `#` incluido, como
  el estado `LIBRE` (`#c7c2c2`)
- **THEN** el color aplicado es `#c7c2c2` y no `##c7c2c2`
