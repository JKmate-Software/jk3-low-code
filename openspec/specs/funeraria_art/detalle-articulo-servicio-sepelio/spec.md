# detalle-articulo-servicio-sepelio Specification

## Purpose

Define qué datos de un artículo ya cargado en un servicio de sepelio se pueden corregir desde la modal
de detalle (`modalDet`) de `abm/funeraria_art`, y que el guardado los persista en
`SERVICIO_SEPELIO_ARTICULOS`.

## Requirements

### Requirement: Guardar "Es mejora" desde la modal de detalle
Al guardar la modal `modalDet` (evento `CONTROL_FORM_10038712_CLICK`), el formulario SHALL enviar
`ES_MEJORA` = 1 si `chkMej` está marcado y 0 si no, y `PROC_SET_ART_SERV_SEP` SHALL grabar ese valor
en `SERVICIO_SEPELIO_ARTICULOS.ES_MEJORA` del artículo (`COD_SERVICIO_SEPELIO`, `ORDEN`,
`COD_ARTICULO`), junto con los datos que el guardado ya persistía. No aplica con `PRJ_ECUADOR`, que
guarda por `Actualizar_Art_Ser_SepW`.

#### Scenario: Marcar "Es mejora" en un artículo que no lo era
- **GIVEN** un artículo de `SERVICIO_SEPELIO_ARTICULOS` con `ES_MEJORA` = 0
- **WHEN** el usuario abre su detalle, marca `chkMej` y guarda con el botón del evento `CONTROL_FORM_10038712_CLICK`
- **THEN** `ES_MEJORA` queda en 1 y, al reabrir el detalle (`Get_Articulo_Sepelio_Det`), `chkMej` aparece marcado

#### Scenario: Desmarcar "Es mejora"
- **GIVEN** un artículo de `SERVICIO_SEPELIO_ARTICULOS` con `ES_MEJORA` = 1
- **WHEN** el usuario abre su detalle, desmarca `chkMej` y guarda
- **THEN** `ES_MEJORA` queda en 0 y, al reabrir el detalle, `chkMej` aparece desmarcado

#### Scenario: Los demás datos del detalle se siguen guardando
- **WHEN** el usuario cambia en `modalDet` la cantidad (`txtCan`), el monto (`txtMon`), el descuento (`txtDes`), el vendedor (`txtVen`) o la fecha de solicitud al parque (`txtFecSolPar`) junto con `chkMej`, y guarda
- **THEN** esos valores quedan grabados en `SERVICIO_SEPELIO_ARTICULOS` igual que antes del cambio, además de `ES_MEJORA`

### Requirement: Compatibilidad de PROC_SET_ART_SERV_SEP sin ES_MEJORA
`PROC_SET_ART_SERV_SEP` SHALL aceptar llamadas que no envíen `ES_MEJORA` (o lo envíen nulo) y, en ese
caso, SHALL dejar sin cambios el `ES_MEJORA` del artículo, actualizando el resto de los datos como
hasta ahora.

#### Scenario: Llamada con la firma anterior
- **GIVEN** un artículo con `ES_MEJORA` = 1
- **WHEN** se ejecuta `PROC_SET_ART_SERV_SEP` pasando solo los nueve parámetros anteriores (sin `ES_MEJORA`)
- **THEN** el procedure actualiza monto, descuento, cantidad, vendedor, fecha y hora de solicitud al parque, devuelve `RESULTADO` = 1 (filas actualizadas) y `ES_MEJORA` sigue en 1

### Requirement: Aviso al usuario si falla el guardado del detalle
Si la llamada a `Actualizar_Art_Ser_Sep` desde `CONTROL_FORM_10038712_CLICK` falla, el formulario SHALL
mostrar el error con `BSAlert` y mantener abierta la modal `modalDet`.

#### Scenario: Error del webservice al guardar
- **WHEN** el guardado de `modalDet` falla al ejecutar `Actualizar_Art_Ser_Sep`
- **THEN** se muestra un `BSAlert` con el detalle del error y `modalDet` sigue abierta
