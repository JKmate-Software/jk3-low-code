# Spec Delta

## Purpose

Registra cada evento que llega del webhook de Meta con su evento, pagina y estado de procesamiento, para poder auditar y reprocesar lo recibido.

## ADDED Requirements

### Requirement: Datos del evento recibido
`META_WEBHOOK_LOG` SHALL tener las columnas `COD_EVENTO`, `PAGE_ID` y `ESTADO`, ademas de las existentes `ID`, `FECHA`, `FIRMA` y `PAYLOAD`. `FECHA` es la fecha de recepcion.

#### Scenario: Evento de una pagina
- **WHEN** se inserta una fila con `COD_EVENTO`, `PAGE_ID` y `PAYLOAD`
- **THEN** queda con `FECHA` igual a la hora del servidor y `ESTADO = 'RECIBIDO'`

### Requirement: Estados validos del evento
`META_WEBHOOK_LOG.ESTADO` SHALL aceptar solo `RECIBIDO`, `PROCESADO` o `ERROR`, con `RECIBIDO` por defecto.

#### Scenario: Estado invalido
- **WHEN** se actualiza `ESTADO` con `PENDIENTE`
- **THEN** la base rechaza el cambio por la restriccion de valores

#### Scenario: Evento procesado
- **WHEN** se actualiza `ESTADO` a `PROCESADO`
- **THEN** el cambio se acepta

### Requirement: La verificacion del webhook sigue funcionando
`PROC_META_VERIFICAR` SHALL seguir registrando en `META_WEBHOOK_LOG` sin cambios en su codigo ni en su resultado.

#### Scenario: Verificacion
- **WHEN** se ejecuta `PROC_META_VERIFICAR` con `subscribe`, el token correcto y un desafio
- **THEN** devuelve el desafio y agrega una fila con `FIRMA = 'VERIFICACION'` y `ESTADO = 'RECIBIDO'`
