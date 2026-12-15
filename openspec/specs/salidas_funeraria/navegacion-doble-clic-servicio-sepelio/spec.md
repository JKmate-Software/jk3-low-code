# navegacion-doble-clic-servicio-sepelio Specification

## Purpose

Permite abrir el detalle filtrado de un servicio de sepelio directamente desde la lista de salidas
del día de abm/salidasFuneraria, sin tener que buscarlo a mano en abm/consulta_serv_sepelio.

## Requirements

### Requirement: Doble clic en una fila de salidas abre el servicio de sepelio filtrado

En abm/salidasFuneraria (contenedor `#sfFilas`, filas `.sf-fila` pintadas por `sfPintarFilas`), un
doble clic sobre cualquier fila SHALL abrir en una pestaña nueva `/abm/consulta_serv_sepelio`
mostrando el servicio de sepelio de esa fila, ya filtrado con el mismo criterio que produce el botón
de `abm/funeraria_calendario_cierre` (`consultarServicio()`): consultar el webservice
`Get_Serv_Sep_Fecha` con el `COD_SERVICIO_SEPELIO` de la fila y guardar el array de filtros resultante
en sesión bajo la clave `FILTRO_SS` antes de abrir la pestaña.

#### Scenario: Doble clic sobre una fila del día actual

- **WHEN** el usuario hace doble clic sobre una `.sf-fila` de la lista de salidas del día actual
- **THEN** se ejecuta `Get_Serv_Sep_Fecha` con el `COD_SERVICIO_SEPELIO` de esa fila, se guarda el
  filtro resultante en sesión bajo `FILTRO_SS`, y recién en el callback de guardado se abre
  `/abm/consulta_serv_sepelio` en una pestaña nueva mostrando ese servicio

#### Scenario: Doble clic sobre una fila de un día navegado

- **WHEN** el usuario navegó a otro día con los botones anterior/siguiente (`#sfNavAnterior`/
  `#sfNavSiguiente`), lo que recrea las filas de `#sfFilas`, y hace doble clic sobre una de las
  filas recreadas
- **THEN** el comportamiento es el mismo que sobre una fila del día actual (el listener está
  delegado sobre `#sfFilas`, no atado a los nodos `.sf-fila` originales)

### Requirement: Error al no poder identificar el servicio de la fila

Si por cualquier motivo no se puede obtener el `COD_SERVICIO_SEPELIO` de la fila sobre la que se
hizo doble clic, o falla la consulta a `Get_Serv_Sep_Fecha`, el sistema SHALL notificar el error al
usuario vía `BSNotify` y NO SHALL abrir `/abm/consulta_serv_sepelio`.

#### Scenario: Fila sin código de servicio de sepelio

- **WHEN** el usuario hace doble clic sobre una fila cuyo data-attribute de
  `COD_SERVICIO_SEPELIO` está vacío o ausente
- **THEN** se notifica el error con `BSNotify` y no se abre `/abm/consulta_serv_sepelio`

#### Scenario: Falla la consulta a Get_Serv_Sep_Fecha

- **WHEN** el webservice `Get_Serv_Sep_Fecha` devuelve un error para el `COD_SERVICIO_SEPELIO` de
  la fila
- **THEN** se notifica el error con `BSNotify` y no se abre `/abm/consulta_serv_sepelio`
