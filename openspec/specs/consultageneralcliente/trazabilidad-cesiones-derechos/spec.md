# consultageneralcliente/trazabilidad-cesiones-derechos Specification

## Purpose

Mostrar en la consulta general de clientes la cadena de cesiones de derechos de los contratos en los que el
cliente consultado fue cedente o receptor, para saber de quién vino un contrato, a quién se cedió, cuándo y
por qué motivo.

## Requirements

### Requirement: Grilla de cesiones de derechos del cliente consultado
El formulario `abm/consultageneralcliente` SHALL mostrar la grilla `GRILLA_CESIONES` en un panel "Cesiones de
derechos" ubicado inmediatamente debajo del panel `10020273` "Propuesta, Parcelas" (que contiene
`GRILLAHOJA2`), con las columnas Contrato (`COD_CONTRATO`), Trámite (`NRO_TRAMITE`), Fecha cesión
(`FECHA_CESION`), Cedente (`CEDENTE`), Receptor (`RECEPTOR`), Rol (`ROL`) y Motivo (`MOTIVO`), cargada desde el
webservice `PROC_GET_CESIONES_X_CLIENTE` cada vez que `MostrarTablas()` consulta un cliente.

#### Scenario: Cliente sin cesiones
- **WHEN** se consulta un cliente que no fue cedente ni receptor en ningún trámite de cesión
- **THEN** `GRILLA_CESIONES` queda vacía y el formulario no muestra ningún error

#### Scenario: Cambio de cliente consultado
- **WHEN** se consulta un cliente con cesiones y después otro cliente
- **THEN** `GRILLA_CESIONES` se vacía (`limpiarGrillas()`) antes de mostrar las cesiones del segundo cliente

#### Scenario: Nueva búsqueda sin seleccionar cliente
- **WHEN** después de consultar un cliente con cesiones se lanza una búsqueda nueva (`FuncionBuscar`,
  `BuscarPropuesta`, `BuscarporParcela`, `BuscarporNomTit` o `BuscarporNomInhu`), aunque sea con el valor vacío
- **THEN** se vacían todas las grillas de `limpiarGrillas()` (incluida `GRILLA_CESIONES`) y los datos del
  cliente (panel "Datos Cliente", `SALDO` y `COD_CLIENTE`), sin mostrar datos del cliente anterior

### Requirement: Identificación de una cesión por motivo
Un trámite SHALL considerarse cesión de derechos si sus filas de `HIST_CONTRATOS_CLIENTES` tienen un
`COD_MOTIVO_CAMBIO_TITULAR` cuyo `MOTIVOS_CAMBIOS_TITULARES.ES_TRANFERENCIA_CONTRATO` = 1, sin importar el
valor de `CAMBIOS_TITULARES.ES_CAMBIO_TITULAR`. La columna Motivo SHALL mostrar `MOTIVOS_CAMBIOS_TITULARES.MOTIVO`.

#### Scenario: Motivo de transferencia
- **WHEN** un trámite del contrato tiene motivo CESION VOLUNTARIA o JUICIO INTESTAMENTARIO (ambos con
  `ES_TRANFERENCIA_CONTRATO` = 1)
- **THEN** el trámite aparece en `GRILLA_CESIONES` con ese texto en la columna Motivo

#### Scenario: Motivo sin transferencia
- **WHEN** un trámite tiene motivo SOLICITUD DE CLIENTE (`ES_TRANFERENCIA_CONTRATO` = 0), aunque
  `CAMBIOS_TITULARES.ES_CAMBIO_TITULAR` = 1
- **THEN** el trámite no aparece en `GRILLA_CESIONES`

#### Scenario: Motivo de transferencia sin marca de cambio de titular
- **WHEN** un trámite tiene motivo con `ES_TRANFERENCIA_CONTRATO` = 1 y `CAMBIOS_TITULARES.ES_CAMBIO_TITULAR` = 0
- **THEN** el trámite aparece en `GRILLA_CESIONES`

### Requirement: Cedente y receptor de cada cesión
Para cada trámite de cesión y contrato, el carácter de cada fila de `HIST_CONTRATOS_CLIENTES` SHALL leerse de
`CARACTER_TITULARES.TIPO_CARACTER` (vía `COD_CARACTER_TITULAR`), y `ORDEN` SHALL NOT intervenir en la
identificación:

- El cedente SHALL ser el cliente de la fila Eliminación o Modificación con `TIPO_CARACTER = 'Titular'` (esas
  filas guardan el carácter anterior al trámite).
- El receptor SHALL ser el cliente de la fila Inserción con `TIPO_CARACTER = 'Titular'`, con
  `RECEPTOR_INFERIDO` = 0.
- Si no hay Inserción con carácter Titular, el receptor SHALL ser el cliente con fila Modificación en el trámite
  (distinto del cedente) cuyo carácter posterior al trámite es Titular, con `RECEPTOR_INFERIDO` = 1. El carácter
  posterior SHALL tomarse de la primera fila Eliminación o Modificación de ese cliente en el mismo contrato en un
  trámite posterior (de cualquier motivo) o, si no tiene ninguna, de `CONTRATOS_CLIENTES`. Si ningún cliente cumple, el receptor queda
  vacío.
- Un trámite sin fila de cedente con carácter Titular SHALL NOT considerarse cesión y no aparece en
  `GRILLA_CESIONES`.

La fecha de cesión SHALL ser la menor `FECHA_MODIFICACION` del trámite.

#### Scenario: Receptor insertado en ORDEN 1
- **WHEN** se consulta el contrato 7499 de Tepic, trámite 294 (250315 Eliminación con carácter Titular, 250318
  Inserción con carácter Titular en `ORDEN` 1, 250321/250322/250323 Inserción con otro carácter)
- **THEN** la fila del trámite 294 muestra Cedente 250315, Receptor 250318 y `RECEPTOR_INFERIDO` = 0

#### Scenario: Receptor insertado en ORDEN 2
- **WHEN** se consulta el contrato 44614 de Tepic, trámite 190 (25798 Eliminación con carácter Titular, 43372
  Inserción con carácter Titular en `ORDEN` 2, 123698 Modificación)
- **THEN** la fila del trámite 190 muestra Cedente 25798, Receptor 43372 y `RECEPTOR_INFERIDO` = 0, aunque la
  Inserción no esté en `ORDEN` 1

#### Scenario: Eliminación fuera de ORDEN 1
- **WHEN** un trámite tiene además filas de clientes sin carácter Titular (trámite 293 del contrato 7499: 59325
  Eliminación en `ORDEN` 255)
- **THEN** esas filas no se toman como cedente ni como receptor (trámite 293: Cedente 1254, Receptor 250315)

#### Scenario: Cotitular que pasa a titular
- **WHEN** se consulta el contrato 44613 de Tepic, trámite 191 (25798 Eliminación con carácter Titular; 43372 y
  123698 Modificación con su carácter anterior; sin Inserción con carácter Titular; hoy 43372 es el Titular del
  contrato)
- **THEN** la fila del trámite 191 muestra Cedente 25798, Receptor 43372 y `RECEPTOR_INFERIDO` = 1

#### Scenario: Titular que pasa a cotitular
- **WHEN** en un trámite de cesión el titular anterior sigue en el contrato con otro carácter (fila Modificación
  con carácter Titular) y otro cliente se inserta como Titular
- **THEN** el cedente es el cliente de esa fila Modificación y el receptor el insertado como Titular

#### Scenario: Trámite sin cambio de titular
- **WHEN** un trámite con motivo de transferencia no tiene ninguna fila Eliminación o Modificación con carácter
  Titular (solo cambió cotitulares o beneficiarios)
- **THEN** el trámite no aparece en `GRILLA_CESIONES` para ningún cliente consultado

#### Scenario: Receptor no identificable
- **WHEN** un trámite tiene cedente con carácter Titular pero ni Inserción con carácter Titular ni un cliente
  modificado cuyo carácter posterior sea Titular
- **THEN** el trámite aparece con el Receptor vacío

### Requirement: Contratos y rol del cliente consultado
`GRILLA_CESIONES` SHALL mostrar, para cada contrato en el que el cliente consultado fue cedente o receptor de al
menos una cesión, todas las cesiones de ese contrato en orden cronológico, con Rol "Cedente", "Receptor" o "-"
según el papel del cliente consultado en cada eslabón. Los contratos se buscan en `HIST_CONTRATOS_CLIENTES`, sin
importar el `ORDEN` de la fila del cliente.

#### Scenario: Cliente que cedió un contrato
- **WHEN** se consulta el cliente 25798 de Tepic, que ya no figura en `CONTRATOS_CLIENTES` de los contratos
  44613 y 44614
- **THEN** `GRILLA_CESIONES` muestra los trámites 191 y 190 con Rol "Cedente", aunque esos contratos no
  aparezcan en `GRILLAHOJA2`

#### Scenario: Cliente receptor fuera de ORDEN 1
- **WHEN** se consulta el cliente 43372 de Tepic
- **THEN** `GRILLA_CESIONES` muestra los trámites 191 y 190 con Rol "Receptor"

#### Scenario: Contrato cedido varias veces
- **WHEN** se consulta el cliente 250315 de Tepic (receptor en el trámite 293 y cedente en el 294 del contrato
  7499)
- **THEN** `GRILLA_CESIONES` muestra los trámites 293 y 294 en orden cronológico, con Rol "Receptor" y
  "Cedente" respectivamente

#### Scenario: Eslabón ajeno al cliente
- **WHEN** se consulta el cliente 250318 de Tepic (receptor en el trámite 294 del contrato 7499)
- **THEN** `GRILLA_CESIONES` muestra también el trámite 293 de ese contrato, con Rol "-"

#### Scenario: Cliente que solo fue modificado en el trámite
- **WHEN** se consulta el cliente 123698 de Tepic (Modificación en `ORDEN` 3 en los trámites 190 y 191, no es
  cedente ni receptor)
- **THEN** `GRILLA_CESIONES` no muestra los contratos 44613 ni 44614

### Requirement: Grilla de contratos sin cambios
`GRILLAHOJA2`, el webservice `contratosClientesPar` y `PROC_CONTRATOS_CLIENTES_PAR` SHALL seguir devolviendo
y mostrando exactamente lo mismo que antes del cambio, en este y en los demás formularios que los usan.

#### Scenario: Consulta de un cliente con contratos
- **WHEN** se consulta en `abm/consultageneralcliente` un cliente con contratos vigentes
- **THEN** `GRILLAHOJA2` muestra las mismas filas y columnas que antes del cambio
