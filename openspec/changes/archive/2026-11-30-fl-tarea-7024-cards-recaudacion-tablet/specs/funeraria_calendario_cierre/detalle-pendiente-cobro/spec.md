# Spec Delta

## MODIFIED Requirements

### Requirement: Modal de detalle al hacer clic en "PENDIENTE DE COBRO"
El formulario `abm/funeraria_calendario_cierre` SHALL abrir una modal con una grilla de detalle al
hacer clic en el recuadro "PENDIENTE DE COBRO" (HTMLBOX `11258265`, `id="pendienteCobroBox"`, con
un elemento clickeable `id="pendienteCobroBtn"` fijo en su HTML estático, que envuelve toda la
tarjeta y toma su alto — el JS solo actualiza el texto del monto vía `#pendienteCobroValor`, nunca
reconstruye el markup). El botón "Consultar" (`1125848`) NO SHALL verse afectado por este change.

#### Scenario: Clic en el recuadro abre la modal
- **WHEN** el usuario hace clic en el recuadro "PENDIENTE DE COBRO"
- **THEN** se abre una modal nueva con una grilla (`DATAGRID`) de detalle
- **AND** la primera vez que se abre en esa carga de página, la grilla se carga ejecutando el
  nuevo webservice de detalle con la misma fecha de referencia vigente que usa
  `PROC_GET_RECAUDACION_SERV_SEP`

#### Scenario: Toque en el recuadro desde una tablet
- **WHEN** el usuario toca cualquier parte visible del recuadro "PENDIENTE DE COBRO" en una tablet o
  celular
- **THEN** se abre la modal de detalle, igual que con un clic en escritorio

#### Scenario: El botón "Consultar" no cambia su comportamiento
- **WHEN** el usuario hace clic en el botón "Consultar" (control `1125848`)
- **THEN** el evento `CONTROL_FORM_1125848_CLICK` sigue ejecutando únicamente
  `cargarGridServicios()`, igual que antes de este change

#### Scenario: Cerrar la modal no deja residuos
- **WHEN** el usuario cierra la modal de detalle
- **THEN** no quedan controles duplicados ni llamadas de carga de grilla pendientes para la
  siguiente apertura

#### Scenario: Reabrir la modal en la misma carga de página
- **WHEN** el usuario cierra la modal y vuelve a hacer clic en el recuadro "PENDIENTE DE COBRO"
  sin recargar la página
- **THEN** la modal se vuelve a abrir mostrando la grilla con los mismos datos ya cargados en la
  primera apertura (limitación conocida del motor de grillas al re-renderizar), sin quedar en
  estado de carga ni duplicar filas
