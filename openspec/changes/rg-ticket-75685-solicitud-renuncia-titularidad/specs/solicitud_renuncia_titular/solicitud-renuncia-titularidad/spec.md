## Purpose

Permite generar, registrar y archivar la Solicitud de renuncia de titularidad de una sepultura, con el
formato del cliente, y enviarla por mail al titular que renuncia, como paso previo y documentado a la
baja de ese titular.

## ADDED Requirements

### Requirement: Búsqueda de contratos vigentes por propuesta
El formulario `abm/solicitud_renuncia_titular` SHALL buscar, a partir del N° de propuesta ingresado
(`PROPUESTA.LEGAJO`), los contratos con venta confirmada de esa propuesta mediante
`PROC_LIST_CONTRATOS_RENUNCIA`. Un contrato con venta confirmada es una fila de `CONTRATOS` con
`COD_PROPUESTA` de la propuesta, `FECHA_BAJA` nula y `ANULADO = 0`. Entran también los contratos
viejos, que no tienen pre-contrato. Para cada contrato devuelve: sepultura (`PARCELA.LEGAJO`), nivel
(`PARCELA.NIVELES`), manzana (`MANZANA.NOMBRE`), sector (`ZONAS_PARQUES.DESCRIPCION`) y fecha de
adquisición (`CONTRATOS.FECHA`).

#### Scenario: Propuesta con contrato vigente
- **WHEN** el operador ingresa un N° de propuesta que tiene un contrato vigente y presiona `BTN_BUSCAR`
- **THEN** la grilla `GRILLA_CONTRATOS` muestra ese contrato con sepultura, nivel, manzana, sector y fecha de adquisición

#### Scenario: Contrato viejo sin pre-contrato
- **WHEN** la propuesta corresponde a un contrato cargado antes del circuito de propuestas web (sin fila en `PRE_CONTRATOS_ARTICULOS`)
- **THEN** `PROC_LIST_CONTRATOS_RENUNCIA` lo devuelve igual y se puede generar la solicitud

#### Scenario: Propuesta sin venta confirmada
- **WHEN** la propuesta no existe o no tiene contratos vigentes
- **THEN** se informa con `BSAlert` que la propuesta no tiene una venta confirmada, y la grilla queda vacía

### Requirement: Selección de titulares vigentes
Al elegir un contrato en `GRILLA_CONTRATOS`, la grilla multiselección `GRILLA_TITULARES` SHALL
listar, mediante `PROC_LIST_TITULARES_RENUNCIA`, los titulares vigentes de ese contrato: filas de
`CONTRATOS_CLIENTES` con `FECHA_BAJA` nula. Cada titular se muestra con apellido y nombre, DNI,
carácter (`CARACTER_TITULARES.NOMBRE`) y e-mail.

#### Scenario: Contrato con varios titulares
- **WHEN** el operador selecciona un contrato con tres titulares vigentes y uno dado de baja
- **THEN** `GRILLA_TITULARES` muestra solo los tres vigentes, cada uno con su carácter

#### Scenario: Generar sin titulares seleccionados
- **WHEN** el operador presiona `BTN_GENERAR` sin titulares seleccionados
- **THEN** se informa con `BSAlert` que debe seleccionar al menos un titular, y no se registra nada

### Requirement: Registro de una solicitud por titular
`BTN_GENERAR` SHALL registrar una solicitud por cada titular seleccionado mediante
`PROC_INS_SOLICITUD_RENUNCIA`. Cada solicitud es una fila de `SOLICITUDES_RENUNCIA_TITULAR` con:
número propio (`NRO_SOLICITUD`, del generador `GEN_SOLICITUDES_RENUNCIA_TIT`), contrato, propuesta,
cliente, carácter, fecha y hora, y usuario. El SP rechaza con `RESULTADO = 0` un titular que no esté
vigente en el contrato.

#### Scenario: Dos titulares seleccionados
- **WHEN** el operador selecciona dos titulares y presiona `BTN_GENERAR`
- **THEN** se crean dos filas en `SOLICITUDES_RENUNCIA_TITULAR`, cada una con su propio `NRO_SOLICITUD`

#### Scenario: Titular dado de baja mientras tanto
- **WHEN** uno de los titulares seleccionados ya tiene `FECHA_BAJA` en `CONTRATOS_CLIENTES` al momento de generar
- **THEN** `PROC_INS_SOLICITUD_RENUNCIA` devuelve `RESULTADO = 0` con el motivo, se muestra con `BSAlert`, y no se registra esa solicitud

### Requirement: Documento con el formato del cliente
El reporte `reporteSolicitudRenunciaTitular` SHALL reproducir el formato "Solicitud de renuncia
titularidad" de La Naturaleza, con los datos de `PROC_GET_SOLICITUD_RENUNCIA` y
`PROC_LIST_TIT_SOLIC_RENUNCIA`:
- solicitud N° y fecha;
- datos del solicitante, que es el titular que renuncia: apellido y nombre, DNI, domicilio,
  teléfono, localidad, provincia, C.P., e-mail y "actúa en calidad de" (su carácter);
- datos de la sepultura: sepultura, nivel, manzana, sector, propuesta N° y fecha de adquisición;
- los titulares vigentes del contrato al momento de generar la solicitud, un renglón por titular
  con apellido y nombre y DNI, sin límite de renglones;
- el texto legal y las firmas del formato original.

#### Scenario: Contrato con tres titulares vigentes
- **WHEN** se genera la solicitud de un contrato con tres titulares vigentes
- **THEN** el PDF muestra los tres en la sección de titulares, aunque el formato original tenga dos renglones

### Requirement: Archivo del PDF en Escaneos del contrato
Por cada solicitud registrada, el formulario SHALL generar el PDF del reporte y subirlo con
`WebapiJKMT.llamada` (controlador `archivos`, método `recibirarchivobase64`), igual que
`abm/crm_adjuntar_archivos`. Después registra la URL con `PROC_UPD_PDF_SOLIC_RENUNCIA`, que la
guarda en `SOLICITUDES_RENUNCIA_TITULAR.RUTA_PDF` y la inserta en `CONTRATOS_ESCANEOS` con el tipo de
documento "SOLICITUD RENUNCIA TITULARIDAD". Así, el PDF se ve y se abre desde Consulta General de
Cliente › Escaneos (`PROC_ESCANEOS_CLIENTES`) para cada titular del contrato.

#### Scenario: PDF archivado
- **WHEN** se genera una solicitud
- **THEN** existe una fila en `CONTRATOS_ESCANEOS` del contrato con la URL del PDF, y al abrir Consulta General de Cliente de cualquier titular del contrato, la solapa Escaneos la muestra y abre el PDF

#### Scenario: Falla la subida del PDF
- **WHEN** falla la llamada a `archivos/recibirarchivobase64`
- **THEN** se informa con `BSAlert` el N° de solicitud afectado; la solicitud queda registrada sin `RUTA_PDF`, y el operador puede reintentar la generación del PDF de esa solicitud desde el formulario

### Requirement: Envío por mail al titular que renuncia
`PROC_UPD_PDF_SOLIC_RENUNCIA` SHALL programar un evento en `EVENTOS_NOTIFICACIONES` con la plantilla
de evento `SOLRENUNCIATIT` solo si el titular que renuncia tiene e-mail (`CLIENTES.EMAIL`). El
evento lleva el parámetro `P_COD_SOLICITUD_RENUNCIA` en `PARAMS_EVENTOS_NOTIF` y el reporte
`reporteSolicitudRenunciaTitular` como adjunto. No se envía a los demás titulares.

#### Scenario: Titular con mail
- **WHEN** se genera la solicitud de un titular con e-mail cargado
- **THEN** queda un evento programado en `EVENTOS_NOTIFICACIONES` para esa solicitud, y el formulario informa que se enviará el mail

#### Scenario: Titular sin mail
- **WHEN** se genera la solicitud de un titular sin e-mail
- **THEN** la solicitud se registra y se archiva igual, no se programa ningún evento, y el formulario avisa que no se envió el mail porque el titular no tiene e-mail
