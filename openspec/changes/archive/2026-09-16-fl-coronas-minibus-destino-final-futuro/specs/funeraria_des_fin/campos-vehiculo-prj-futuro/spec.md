## Purpose

Permite registrar, en el ABM Funeraria Destino Final, la cantidad de coronas florales y si se
utiliza minibus para el traslado del servicio, exclusivamente para clientes con el precompilador
`PRJ_FUTURO` activo.

## ADDED Requirements

### Requirement: Visibilidad de los campos de coronas y minibus según cliente
El formulario `100384967-funeraria_des_fin` SHALL mostrar los controles "Cantidad de Coronas" y
"Utiliza Minibus" — anidados dentro del panel existente "Cortejo y Agenda de Vehículos"
(`CONTROL_FORM_10039383`) — únicamente cuando `existePrecompilador("PRJ_FUTURO")` sea verdadero.
Para el resto de los clientes, `CONTROL_FORM_10039383` (y con él, los 2 controles nuevos) SHALL
permanecer oculto, igual que hoy. Cuando `CONTROL_FORM_10039383` se muestra para `PRJ_FUTURO`, su
contenido preexistente (`CONTROL_FORM_1123468`: panel Vehículos, Kilometraje, Cortejo, Agenda
Coches) SHALL permanecer oculto, de forma que el panel solo exhiba los 2 campos nuevos para esos
clientes. **Corrección post-implementación (verificado contra el código real de
`FORM_ONLOAD.js`):** `CONTROL_FORM_10039383` está oculto de forma incondicional por una línea
preexistente (línea 3, fuera de cualquier bloque de precompilador, no tocada por este change) — es
decir, Vehículos/Kilometraje/Cortejo/Agenda Coches NUNCA fueron visibles a través de este
contenedor para ningún cliente, ni antes ni después de este change. El único lugar que lo muestra
es el bloque `PRJ_FUTURO`. El resultado neto SHALL ser: oculto para todos los clientes salvo
`PRJ_FUTURO` (que ve únicamente los 2 campos nuevos) — comportamiento sin cambios respecto a antes
de este change, ya que la ocultación incondicional preexistente no se modifica.

#### Scenario: Cliente PRJ_FUTURO ve los campos nuevos y no ve el contenido preexistente del panel
- **WHEN** se carga `FORM_ONLOAD` del formulario `funeraria_des_fin` con `existePrecompilador("PRJ_FUTURO")` verdadero
- **THEN** `CONTROL_FORM_10039383` ("Cortejo y Agenda de Vehículos") queda visible, mostrando "Cantidad de Coronas" y "Utiliza Minibus"
- **AND** `CONTROL_FORM_1123468` (panel Vehículos, Kilometraje, Cortejo, Agenda Coches) permanece oculto dentro de ese mismo panel

#### Scenario: Cliente sin PRJ_FUTURO no ve los campos nuevos
- **WHEN** se carga `FORM_ONLOAD` del formulario `funeraria_des_fin` con `existePrecompilador("PRJ_FUTURO")` falso
- **THEN** `CONTROL_FORM_10039383` permanece oculto (ocultación incondicional preexistente, línea 3 de `FORM_ONLOAD.js`), ocultando con él "Cantidad de Coronas" y "Utiliza Minibus"
- **AND** el contenido preexistente del panel (`CONTROL_FORM_1123468`: Vehículos, Kilometraje, Cortejo, Agenda Coches) permanece oculto igual que antes de este change — nunca fue visible a través de este contenedor para clientes sin `PRJ_FUTURO`

### Requirement: Persistencia de cantidad de coronas y uso de minibus
Al guardar el destino final de un servicio con `existePrecompilador("PRJ_FUTURO")` verdadero, el
sistema SHALL persistir el valor cargado en "Cantidad de Coronas" en
`SERVICIO_SEPELIO.CANTIDAD_CORONAS` y el valor de "Utiliza Minibus" en
`SERVICIO_SEPELIO.UTILIZA_MINIBUS`, a través del procedure `PROC_INGRESAR_DATOS_SERV_CALLE`.

#### Scenario: Guardado exitoso vía Insertar_Dest_Final_Futuro
- **WHEN** un cliente `PRJ_FUTURO` carga un número en "Cantidad de Coronas" y tilda "Utiliza Minibus", y guarda
- **THEN** `FORM_SCRIPTS` invoca el webservice `Insertar_Dest_Final_Futuro` incluyendo `CANTIDAD_CORONAS` y `UTILIZA_MINIBUS` entre los parámetros
- **AND** `PROC_INGRESAR_DATOS_SERV_CALLE` actualiza `SERVICIO_SEPELIO.CANTIDAD_CORONAS` y `SERVICIO_SEPELIO.UTILIZA_MINIBUS` para el `COD_SERVICIO_SEPELIO` correspondiente

#### Scenario: Campos existentes del panel Vehículos no cambian
- **WHEN** se guarda el destino final de un servicio, con o sin `PRJ_FUTURO`
- **THEN** los campos preexistentes (`CARROZA`, `PORTA`, `REMIS`, `FURGON_SANITARIO`, `CANTIDAD_ACOMPANANTES`) se siguen actualizando exactamente igual que antes de este change
