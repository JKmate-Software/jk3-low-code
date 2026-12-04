# Spec Delta

## MODIFIED Requirements

### Requirement: Modal de detalle al hacer clic en "RECAUDACIÓN TOTAL DEL MES"
El formulario SHALL abrir la modal `modalDetalleRecaudMes` con la grilla `gridDetalleRecaudMes` al
hacer clic en el recuadro "RECAUDACIÓN TOTAL DEL MES" (HTMLBOX `11258235`, con un elemento
clickeable `id="recaudacionTotalMesBtn"` fijo en su `TEXTO` que envuelve toda la tarjeta y toma su
alto; el JS solo actualiza `#recaudacionTotalMesValor`).

#### Scenario: Clic en el recuadro abre la modal
- **WHEN** el usuario hace clic en `#recaudacionTotalMesBtn`
- **THEN** se abre la modal `modalDetalleRecaudMes` con la grilla `gridDetalleRecaudMes`
- **AND** la primera vez en esa carga de página, la grilla se llena ejecutando el webservice
  `PROC_GET_DET_RECAUD_SERV_SEP` con la misma fecha de referencia que usa
  `PROC_GET_RECAUDACION_SERV_SEP` (fecha del día)

#### Scenario: Toque en el recuadro desde una tablet
- **WHEN** el usuario toca cualquier parte visible del recuadro "RECAUDACIÓN TOTAL DEL MES" en una
  tablet o celular
- **THEN** se abre la modal `modalDetalleRecaudMes`, igual que con un clic en escritorio

#### Scenario: Reabrir la modal en la misma carga de página
- **WHEN** el usuario cierra la modal con la X y vuelve a hacer clic en `#recaudacionTotalMesBtn`
  sin recargar la página
- **THEN** la modal se vuelve a abrir con los datos de la primera apertura, sin quedar en estado de
  carga ni duplicar filas

#### Scenario: Error al consultar el detalle
- **WHEN** la ejecución de `PROC_GET_DET_RECAUD_SERV_SEP` falla o devuelve `RESULTADO` distinto de 1
- **THEN** se muestra un `BSAlert` con el error y la modal no se abre vacía

#### Scenario: Los otros recuadros no cambian
- **WHEN** el usuario hace clic en "PENDIENTE DE COBRO" (`#pendienteCobroBtn`) o en "Consultar"
  (control `1125848`)
- **THEN** se comportan igual que antes de este change, y "RECAUDACIÓN DEL DÍA" sigue sin ser
  clickeable
