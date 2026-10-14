# cambiar_lugar_receptaculo/cambio-receptaculo-inhumacion Specification

## Purpose

Permite, en `abm/cambiar_lugar_receptaculo` (111741458), elegir qué inhumación de una parcela se
modifica, ver sus datos reales y cambiarle el receptáculo y/o el lugar, incluso manteniéndola en
los mismos lugares que ya ocupa.

## Requirements

### Requirement: Selector de inhumado
El formulario SHALL mostrar un SELECT AJAX `selInhumacion` ("Inhumado") en el bloque de cabecera
(DIV `CONTROL_FORM_1117411646`), antes de `nroInhumacion`, con DATASET
`SELECT COD_INHUMACION, NOMBRE_INHUMADO FROM PROC_GET_INHUMACIONES_X_PARCELA(@COD_PARCELA_ENTRADA, NULL)`, valor `COD_INHUMACION` y
texto `NOMBRE_INHUMADO` (`CAMPO_FILTRO` `COD_PARCELA_ENTRADA`). Tras cada búsqueda del frame (`BuscadorPropuestas_Callback`) su filtro
`COD_PARCELA_ENTRADA` SHALL apuntar a la parcela buscada, de modo que solo ofrezca las inhumaciones
activas (`EXHUMO = 0`) de esa parcela, y la selección previa SHALL descartarse.

#### Scenario: Búsqueda por Propuesta con varios inhumados
- **WHEN** el usuario busca por Propuesta con legajo 25908 (parcela 80871)
- **THEN** al desplegar `selInhumacion` se listan PONCE DE LEON JULIA CARMEN y PENISI JUAN, sin
  ninguno seleccionado, y `COD_INHUMACION_HIDDEN` queda vacío

#### Scenario: Búsqueda por Nombre Inhumado
- **WHEN** el usuario busca por Nombre Inhumado "PENISI" y el frame devuelve `COD_INHUMACION`
- **THEN** `selInhumacion` queda preseleccionado con la inhumación de PENISI JUAN y se cargan sus
  datos

#### Scenario: Parcela con una sola inhumación activa
- **WHEN** la parcela buscada tiene exactamente una inhumación con `EXHUMO = 0`
- **THEN** `selInhumacion` la selecciona automáticamente y se cargan sus datos

#### Scenario: Parcela sin inhumaciones activas
- **WHEN** `getInhumacionesXParcela` no devuelve filas
- **THEN** se muestra `BSAlert("La parcela seleccionada no tiene inhumaciones")` y el selector
  queda sin selección

### Requirement: Datos cargados corresponden a la inhumación seleccionada
Al seleccionarse una inhumación en `selInhumacion` (por el usuario, preselección o autoselección,
todas vía su evento `ONSELECTITEM`),
el formulario SHALL fijar `COD_INHUMACION_HIDDEN` con su `COD_INHUMACION` y cargar, tomados de esa
misma inhumación: `nroInhumacion`, `nomInhumado`, `selReceptaculo`, `selNivel`/`selPos` (desde
`PROC_GET_LUGAR_INHUMACION_X_INH`) y el mapa de la parcela (`crearLugarParcela`) marcando
"Esta Inhumacion" en sus lugares. Nunca SHALL usarse los datos de otra inhumación de la parcela.

#### Scenario: Cabecera y receptáculo de Penisi
- **WHEN** se selecciona PENISI JUAN en la parcela 80871
- **THEN** la cabecera muestra 7994 / PENISI JUAN, `selReceptaculo` muestra el receptáculo de
  Penisi (no ATAUD 3) y `selNivel`/`selPos` muestran 3 / 5

#### Scenario: Cambio de inhumado seleccionado
- **WHEN** con Penisi cargado el usuario elige PONCE DE LEON JULIA CARMEN en `selInhumacion`
- **THEN** cabecera, receptáculo, nivel/posición y mapa pasan a ser los de Ponce

### Requirement: Opciones de nivel y posición sin duplicados
`crearLugarParcela` SHALL vaciar `selNivel` y `selPos` antes de cargar las opciones de la parcela,
y el nivel/posición de la inhumación SHALL asignarse después de que esas opciones existan.

#### Scenario: Búsquedas repetidas
- **WHEN** el usuario busca la misma parcela tres veces seguidas
- **THEN** `selNivel` y `selPos` contienen cada valor una sola vez y muestran el nivel/posición de
  la inhumación seleccionada

### Requirement: Fijar considera libres los lugares de la propia inhumación
`BTNFIJAR_CLICK` SHALL enviar `P_COD_INHUMACION` = `COD_INHUMACION_HIDDEN` al webservice
`PROC_SET_SEMI_LUGARES`. `PROC_SET_SEMI_LUGARES`/`PRV_SET_SEMI_LUGARES` SHALL contar como libre
un lugar cuyo estado tenga `DISPONIBLE_INHUMAR = 1` o que tenga fila en `LUGAR_INHUMACION` para
`P_COD_INHUMACION`. Un lugar ocupado por otra inhumación SHALL seguir contando como no libre.
Con `P_COD_INHUMACION` nulo el comportamiento SHALL ser el actual.

#### Scenario: Mismo lugar, receptáculo más chico
- **WHEN** con Penisi seleccionado, receptáculo CENIZAS (1 lugar), nivel 3 / posición 5, se pulsa
  Fijar
- **THEN** `PROC_SET_SEMI_LUGARES` devuelve `RESULTADO = 1` y la posición 5 del nivel 3 se marca
  en el mapa, sin error

#### Scenario: Lugar ocupado por otra inhumación
- **WHEN** con Penisi seleccionado se intenta Fijar en nivel 3 / posición 4 (ocupada por Ponce)
- **THEN** se muestra `BSAlert` con "No se encontraron lugares disponibles para el receptáculo
  seleccionado."

### Requirement: Actualizar en el mismo lugar
`BTNACTUALIZAR_CLICK` SHALL dejar la inhumación con el nuevo receptáculo en los lugares fijados;
los lugares que ocupaba y no quedan fijados SHALL quedar con el estado `selEstadoDisp` y sin fila
en `LUGAR_INHUMACION` (comportamiento de `PROC_UPD_LUGAR_INHUMACION`, sin cambios). Tras
actualizar, el mapa, `selNivel`/`selPos` y el receptáculo cacheado del selector SHALL reflejar la
inhumación ya actualizada.

#### Scenario: Penisi a Cenizas en 3/5
- **WHEN** tras fijar CENIZAS en 3/5 para Penisi se pulsa Actualizar
- **THEN** `INHUMACION.COD_RECEPTACULO` de Penisi es CENIZAS y `LUGAR_INHUMACION` tiene una única
  fila (nivel 3, lugar 5) para esa inhumación

#### Scenario: De 2 lugares a 1 en la misma posición
- **WHEN** una inhumación que ocupa 2 lugares pasa a un receptáculo de 1 lugar fijado en su
  primera posición y se pulsa Actualizar
- **THEN** el lugar sobrante queda con el estado de `selEstadoDisp` y sin fila en
  `LUGAR_INHUMACION`

### Requirement: Limpiar datos
`LimpiarDatos_Callback` SHALL limpiar además la selección y el filtro `COD_PARCELA_ENTRADA` de
`selInhumacion` y `COD_INHUMACION_HIDDEN`, junto con lo que ya limpia hoy.

#### Scenario: Limpiar tras una búsqueda
- **WHEN** con un inhumado cargado el frame dispara `LimpiarDatos_Callback`
- **THEN** `selInhumacion` queda sin selección ni filtro de parcela, `COD_INHUMACION_HIDDEN`, cabecera, receptáculo,
  nivel/posición y mapa quedan vacíos
