# variantes-por-instalacion Specification

## Purpose

Define cómo el alta de cuotas periódicas de mantenimiento adapta su comportamiento según la
instalación donde corre, concentrando esa decisión en un único punto del formulario en lugar de
repartir chequeos de precompilador por cada evento.

## Requirements

### Requirement: Punto único de configuración de variantes

El formulario SHALL resolver sus variantes de comportamiento en un único objeto `CFG_ALTA_CUOTAS`
definido en el evento `FORM_SCRIPTS`, con las claves `clienteSeparado`, `vendedorEditable`,
`propuestaOpcional` y `primeraCuotaMesSiguiente`. Ningún otro evento del formulario SHALL consultar
`existePrecompilador` directamente.

#### Scenario: Habilitar el comportamiento en otra instalación

- **WHEN** se necesita el mismo comportamiento en una instalación distinta de `PRJ_HONDURAS`
- **THEN** alcanza con modificar la resolución de las claves de `CFG_ALTA_CUOTAS` en `FORM_SCRIPTS`,
  sin tocar `FORM_ONLOAD`, `PLANTILLA_ONSELECTITEM` ni `BTN_GENERAR_CLICK`

#### Scenario: Instalación sin el precompilador

- **WHEN** el formulario carga en una instalación donde `existePrecompilador("PRJ_HONDURAS")` es
  falso
- **THEN** las tres claves de `CFG_ALTA_CUOTAS` quedan en falso y el formulario se comporta como
  antes de este change: sin browser de clientes, con vendedor precargado y de solo lectura, y
  exigiendo propuesta

### Requirement: Ingreso de cliente separado

Cuando `CFG_ALTA_CUOTAS.clienteSeparado` es verdadero, el formulario SHALL exponer un browser de
clientes propio, independiente de la propuesta, y el cliente allí elegido SHALL prevalecer sobre el
titular de la propuesta. Cuando es falso, ese browser NO SHALL mostrarse.

#### Scenario: Browser de clientes visible

- **WHEN** `CFG_ALTA_CUOTAS.clienteSeparado` es verdadero y el formulario termina de cargar
- **THEN** `FORM_ONLOAD` deja visible el bloque de ingreso de cliente y el operador puede buscar por
  el browser `get_clientes_x_nombre_o_doc`

#### Scenario: Browser de clientes oculto

- **WHEN** `CFG_ALTA_CUOTAS.clienteSeparado` es falso y el formulario termina de cargar
- **THEN** `FORM_ONLOAD` mantiene oculto el bloque de ingreso de cliente y el cliente se deriva de la
  propuesta como hasta ahora

### Requirement: El cliente que paga no filtra la búsqueda de propuesta

El formulario distingue dos usos del cliente: el que el frame `FRAME_BUSCADOR_PROP` acepta para
**encontrar** una propuesta por su titular, y el que el operador ingresa en el bloque de cliente
para indicar **quién paga** el mantenimiento. El cliente ingresado en el bloque de cliente NO SHALL
propagarse como filtro a la búsqueda de propuesta.

#### Scenario: Propuestas de un titular distinto al cliente que paga

- **WHEN** el operador ingresó un cliente en el bloque de cliente y luego abre el buscador de
  propuesta
- **THEN** el frame lista propuestas sin restringirse a las de ese cliente, y el operador puede
  elegir una cuyos titulares sean otras personas

#### Scenario: Búsqueda de propuesta por titular

- **WHEN** el operador usa la búsqueda por cliente del propio frame
- **THEN** el frame devuelve una propuesta de ese titular, y ese titular es el cliente efectivo solo
  si no hay cliente ingresado en el bloque de cliente

### Requirement: Mes de la primera cuota

El mes que cubre la primera cuota SHALL depender de la instalación:

- Donde el precompilador `PRJ_HONDURAS` está activo, la primera cuota SHALL ser la del mes
  **siguiente** al de `FECHA_INICIO`.
- Donde no lo está, SHALL ser la del **mismo mes** de `FECHA_INICIO`, que es el comportamiento
  histórico.

La regla SHALL aplicarse en las dos capas y con el mismo resultado: `PROC_INSERT_CONFIG_MANT` al
grabar `CUOTAS_PERIODICAS`, y el formulario al mostrar `FECHA_PRIMER_CUOTA`. El SP SHALL resolver la
variante leyendo `TABLA_PRECOMPILADORES`, no recibiéndola como parámetro, para que no dependa de que
el llamador acierte.

#### Scenario: Instalación con PRJ_HONDURAS

- **WHEN** se genera un alta con `FECHA_INICIO` el 21/09/2026 en una instalación con `PRJ_HONDURAS`
- **THEN** `CUOTAS_PERIODICAS` queda con `FECHA_CUOTA` el 01/10/2026, `FECHA_HASTA` y
  `FECHA_VENCIMIENTO` el 31/10/2026, y `FECHA_PRIMER_CUOTA` mostró 01/10/2026

#### Scenario: Instalación sin PRJ_HONDURAS

- **WHEN** se genera un alta con `FECHA_INICIO` el 21/09/2026 en una instalación sin `PRJ_HONDURAS`
- **THEN** `CUOTAS_PERIODICAS` queda con `FECHA_CUOTA` el 01/09/2026, `FECHA_HASTA` y
  `FECHA_VENCIMIENTO` el 30/09/2026, y `FECHA_PRIMER_CUOTA` mostró 01/09/2026

#### Scenario: El operador cambia la fecha de inicio

- **WHEN** el operador cambia `FECHA_INICIO` a una fecha de otro mes
- **THEN** `FECHA_PRIMER_CUOTA` se recalcula con la misma regla sobre la fecha nueva

### Requirement: Vendedor editable

El vendedor SHALL elegirse en un combo `COD_VENDEDOR` alimentado por el webservice
`PROC_GET_VENDEDORES_ACT`, que lista solo los vendedores activos. Cuando
`CFG_ALTA_CUOTAS.vendedorEditable` es verdadero el combo SHALL quedar vacío y habilitado; cuando es
falso SHALL precargarse desde la propuesta y quedar deshabilitado.

#### Scenario: Vendedor elegido por el operador

- **WHEN** `CFG_ALTA_CUOTAS.vendedorEditable` es verdadero y el operador selecciona una propuesta
- **THEN** el combo `COD_VENDEDOR` queda vacío y habilitado, y el operador elige entre los
  vendedores activos

#### Scenario: Vendedor heredado de la propuesta

- **WHEN** `CFG_ALTA_CUOTAS.vendedorEditable` es falso y el operador selecciona una propuesta
- **THEN** el combo `COD_VENDEDOR` queda posicionado en el vendedor que devuelve
  `PROC_GET_CONTRATO_X_PROPUESTA` y deshabilitado

#### Scenario: Alta sin vendedor

- **WHEN** `CFG_ALTA_CUOTAS.vendedorEditable` es verdadero y el operador confirma sin elegir vendedor
- **THEN** el alta se completa y `CONFIG_CUOTAS_PERIODICAS.COD_VENDEDOR` queda NULL

#### Scenario: Vendedor con código cero

- **WHEN** el operador elige en el combo el vendedor `OFICINA`, cuyo `COD_VENDEDOR` es `0`
- **THEN** `CONFIG_CUOTAS_PERIODICAS.COD_VENDEDOR` queda en `0`: el formulario NO SHALL tratar el
  `0` como ausencia de vendedor

### Requirement: Alta sin propuesta

Cuando `CFG_ALTA_CUOTAS.propuestaOpcional` es verdadero, el formulario SHALL permitir completar el
alta sin propuesta, con el cliente ingresado como única referencia. Cuando es falso, la propuesta
SHALL seguir siendo obligatoria.

#### Scenario: Alta solo con cliente

- **WHEN** `CFG_ALTA_CUOTAS.propuestaOpcional` es verdadero, el operador ingresa un cliente, elige
  plantilla, categoría y medio de cobro, y confirma con `BTN_GENERAR` sin haber elegido propuesta
- **THEN** `PROC_INSERT_CONFIG_MANT` se invoca con `COD_PROPUESTA` en NULL y la fila de
  `CONFIG_CUOTAS_PERIODICAS` queda con `COD_PROPUESTA` NULL

#### Scenario: Campos de propuesta vacíos

- **WHEN** se completa un alta sin propuesta
- **THEN** los controles informativos `FECHA`, `ESTADO_PROPUESTA`, `TIPO_PROPUESTA`,
  `DESCRIPCION_CONTRATO`, `VALOR_PARCELA`, `CUALIDAD`, `CONDICION_VENTA` y `parcela` quedan vacíos
  sin impedir el alta

#### Scenario: Propuesta obligatoria

- **WHEN** `CFG_ALTA_CUOTAS.propuestaOpcional` es falso y se selecciona un registro sin propuesta
  asociada
- **THEN** `FRAME_BUSCADOR_PROP_Callback` muestra `BSAlert("El registro no cuenta con una propuesta
  asociada.")` y no continúa

### Requirement: Dependencia entre variantes

La configuración SHALL garantizar que `propuestaOpcional` no quede activa sin `clienteSeparado`,
porque sin propuesta y sin cliente ingresable no existe cliente efectivo y el alta sería imposible.

#### Scenario: Combinación inválida de flags

- **WHEN** una instalación resuelve `CFG_ALTA_CUOTAS.propuestaOpcional` en verdadero y
  `CFG_ALTA_CUOTAS.clienteSeparado` en falso
- **THEN** el formulario trata `propuestaOpcional` como falso y sigue exigiendo propuesta, en lugar
  de habilitar un camino sin cliente posible
