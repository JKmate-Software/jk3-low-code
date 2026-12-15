# liberador-mantencion-propuesta Specification

## Purpose

Permite que una venta de un plan liberador de mantención hecha desde el CRM quede vinculada a la
propuesta cuya cuota de mantención se libera, para que al aprobar el precontrato esa cuota se dé de baja.

## Requirements

### Requirement: Detección de plan liberador de mantención
El formulario `abm/crm_plan_de_prevision_costo` SHALL considerar liberador de mantención al plan
(`PLANES_MOV`, `ID_INTER`) cuyo tipo de contrato tenga `TIPOS_CONTRATOS.ES_LIBERADOR_MANTENCION = 1`,
leído desde la columna `ES_LIBERADOR_MANTENCION` del webservice `ws_crm_obterner_datos_del_plan`. Un
valor nulo o 0 SHALL tratarse como no liberador.

#### Scenario: Plan liberador muestra el bloque de selección
- **WHEN** se abre el formulario con un `ID_INTER` cuyo `COD_TIPO_CONTRATO` tiene `ES_LIBERADOR_MANTENCION = 1`
- **THEN** el bloque `#divPltPropuesta` se muestra con el botón "Elegir propuesta"

#### Scenario: Plan no liberador no cambia
- **WHEN** se abre el formulario con un plan cuyo tipo de contrato tiene `ES_LIBERADOR_MANTENCION` nulo o 0 y `PLANES_MOV.ES_AMPLIACION` distinto de 1
- **THEN** `#divPltPropuesta` permanece oculto y el flujo es el mismo que antes del cambio

#### Scenario: Plan de ampliación no cambia
- **WHEN** se abre el formulario con un plan con `PLANES_MOV.ES_AMPLIACION = 1`
- **THEN** la modal `modalBuscadorPropuesta` sigue buscando con `browserBuscadorPropuestasCRM` y la validación de lugares disponibles, como antes del cambio

### Requirement: Buscador de propuestas para liberador
Para un plan liberador, el botón `btnBuscarPropuesta` de `modalBuscadorPropuesta` SHALL abrir el browser
`BROW_PROC_LIST_PROPUESTAS_LIB_CRM` (procedure `PROC_LIST_PROPUESTAS_LIB_CRM`), filtrado por
`filtro_propuesta` (legajo de propuesta) y `filtro_documento` (documento del cliente de la cuota). El
browser SHALL listar solo propuestas con `PROPUESTA.FECHA_BAJA` nula, con al menos un contrato activo en
`CONTRATOS_PARCELAS` y exactamente una fila de `CONFIG_CUOTAS_PERIODICAS` con `FECHA_BAJA` nula, una fila
por propuesta. No SHALL aplicar validación de lugares disponibles.

#### Scenario: Propuesta con una mantención activa
- **WHEN** una propuesta activa con contrato de parcela tiene una sola `CONFIG_CUOTAS_PERIODICAS` activa
- **THEN** aparece en el browser con su legajo (`PROPUESTA`), parcela (`PARCELA`), cliente de la cuota (`CLIENTE`) y `COD_CONFIGURACION`

#### Scenario: Propuesta sin mantención activa
- **WHEN** una propuesta no tiene ninguna `CONFIG_CUOTAS_PERIODICAS` con `FECHA_BAJA` nula
- **THEN** no aparece en el browser

#### Scenario: Propuesta con más de una mantención activa
- **WHEN** una propuesta tiene dos o más `CONFIG_CUOTAS_PERIODICAS` con `FECHA_BAJA` nula (p. ej. legajo 1013716 en Valles Unidos)
- **THEN** no aparece en el browser

#### Scenario: Propuesta sin contrato de parcela
- **WHEN** una propuesta tiene mantención activa pero ningún contrato activo con fila en `CONTRATOS_PARCELAS`
- **THEN** no aparece en el browser

### Requirement: Selección de la propuesta a liberar
Al elegir una fila del browser para un plan liberador, el formulario SHALL guardar `COD_PROPUESTA`,
mostrar en `#txt_nro_propuesta`, `#txt_legajo_parcela` y `#txt_propuesta_cliente` el legajo, la parcela y
el cliente, limpiar `filtro_propuesta` y `filtro_documento` y cerrar `modalBuscadorPropuesta`.

#### Scenario: Elegir una propuesta
- **WHEN** el vendedor elige una fila en `BROW_PROC_LIST_PROPUESTAS_LIB_CRM`
- **THEN** `#divPltPropuesta` muestra esa propuesta, parcela y cliente y la modal se cierra

### Requirement: Selección obligatoria para liberador
Para un plan liberador, el botón `#siguiente` SHALL impedir avanzar mientras no haya una propuesta
elegida, mostrando un `BSAlert` que pida elegir la propuesta cuya mantención se libera. Con propuesta
elegida, SHALL enviar su código como `COD_PROPUESTA` en los datos del precontrato (`datosPreContrato`).

#### Scenario: Siguiente sin propuesta
- **WHEN** el plan es liberador y el vendedor presiona `#siguiente` sin haber elegido una propuesta
- **THEN** se muestra el aviso y no se ejecuta `crearPreContrato()`

#### Scenario: Siguiente con propuesta
- **WHEN** el plan es liberador, hay propuesta elegida y se cumplen las demás validaciones de `#siguiente`
- **THEN** `crearPreContrato()` guarda en la sesión `datosPreContrato` el `COD_PROPUESTA` elegido

### Requirement: Precontrato vinculado a la mantención a liberar
`PROC_CREAR_PRE_CONTRAT_DESC_MOV` SHALL, cuando el tipo de contrato del plan tenga
`ES_LIBERADOR_MANTENCION = 1` y reciba `COD_PROPUESTA`, grabar en cada fila de `PRE_CONTRATOS_ARTICULOS`
del precontrato `COD_PROPUESTA_RELACIONADA = COD_PROPUESTA` y `COD_CONFIG_CUOTA_PER_REL` = la única
`CONFIG_CUOTAS_PERIODICAS` activa de esa propuesta. Si la propuesta no tiene exactamente una cuota activa,
SHALL devolver `RESULTADO = 0` con un `MENSAJE` explicativo sin grabar el precontrato. Si el plan no es
liberador o no llega `COD_PROPUESTA`, SHALL comportarse como antes del cambio. La firma del procedure no
SHALL cambiar.

#### Scenario: Liberador con propuesta válida
- **WHEN** `PROC_CREAR_PRE_CONTRAT_DESC_MOV` recibe un `COD_PLAN_MOV` liberador y un `COD_PROPUESTA` con una sola cuota activa
- **THEN** `PRE_CONTRATOS.COD_PROPUESTA` queda con ese valor y cada fila de `PRE_CONTRATOS_ARTICULOS` tiene `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL` completos, con `RESULTADO = 1`

#### Scenario: Liberador con propuesta sin una única cuota activa
- **WHEN** recibe un plan liberador y un `COD_PROPUESTA` sin cuotas activas o con más de una
- **THEN** devuelve `RESULTADO = 0` y un `MENSAJE`, y no inserta ni modifica `PRE_CONTRATOS` ni `PRE_CONTRATOS_ARTICULOS`

#### Scenario: Plan no liberador
- **WHEN** recibe un plan cuyo tipo de contrato no es liberador (con o sin `COD_PROPUESTA`, p. ej. ampliación)
- **THEN** `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL` quedan nulos, como antes del cambio

### Requirement: Liberación al aprobar el precontrato
Al aprobarse en la auditoría de precontratos un precontrato liberador generado por este flujo,
`PROC_GRABAR_PROPUESTA` (sin cambios) SHALL dejar el contrato nuevo en la propuesta elegida y dar de baja
la cuota `COD_CONFIG_CUOTA_PER_REL`, con `FECHA_BAJA` = fecha del contrato y `COD_ESTADO_DEUDA` = valor de
la macro `EDOBAJALIB` de `CONFIGURACION_GENERAL`, sin generar una cuota de mantención nueva.

#### Scenario: Aprobación de un precontrato liberador
- **WHEN** se aprueba (`Grabar_Propuesta` / `PROC_GRABAR_PROPUESTA`) un precontrato liberador con propuesta elegida
- **THEN** el contrato nuevo tiene `COD_PROPUESTA` = la propuesta elegida y `COD_CONFIGURACION_RELA` = la cuota, y esa `CONFIG_CUOTAS_PERIODICAS` queda con `FECHA_BAJA` y el estado de `EDOBAJALIB`

### Requirement: Marcar tipos de contrato liberadores
El formulario `abm/tipos_contratos` SHALL mostrar en el panel "Configuracion" un check "Libera
Mantención" ligado a `TIPOS_CONTRATOS.ES_LIBERADOR_MANTENCION`, sin validaciones adicionales.

#### Scenario: Marcar un tipo como liberador
- **WHEN** se tilda "Libera Mantención" en un tipo de contrato y se graba
- **THEN** `ES_LIBERADOR_MANTENCION` queda en 1 y el check aparece tildado al volver a abrir el registro

#### Scenario: Tipo sin marcar
- **WHEN** se abre un tipo con `ES_LIBERADOR_MANTENCION` nulo o 0
- **THEN** el check aparece destildado y el tipo no es liberador
