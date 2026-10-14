# historial-contactos-titulares Specification

## Purpose

Permitir ver, desde la solapa Contactos de `abm/ConsultaMostradorServiciosSociales`, los contactos
(`MENSAJES_CLIENTES`) de los titulares anteriores de una solicitud, para no perder la trazabilidad
cuando se cambia el titular, sin alterar la vista y la carga de mensajes del titular actual.

## Requirements

### Requirement: Sub-solapas de la solapa Contactos
La solapa `TAB_CONTACTOS` SHALL contener un contenedor de pestañas con dos sub-solapas, en este
orden: "Titular actual" e "Historial de titulares". "Titular actual" SHALL estar activa por defecto.

#### Scenario: Ingreso a la solapa Contactos
- **WHEN** el usuario hace click en la solapa `TAB_CONTACTOS`
- **THEN** ve dos sub-solapas, "Titular actual" e "Historial de titulares", con "Titular actual"
  activa

### Requirement: Titular actual sin cambios de comportamiento
La sub-solapa "Titular actual" SHALL contener los controles `grillamensajes`,
`CONTROL_FORM_10079298`, `ddlCatMensaje`, `txtMensaje` y `CONTROL_FORM_100801125` (Cargar), y SHALL
comportarse igual que la solapa Contactos antes del cambio: al hacer click en `TAB_CONTACTOS` con
`txtcodclie` informado se cargan en `grillamensajes` los mensajes del titular actual (vía
`PROC_GET_MENSAJES_CLIENTES_EXT`, o `FIRST100_PROC_GET_MENSAJES_CLIENTES_EXT` con `PRJ_ODONTOS`),
con los mismos colores por categoría, y al cargar un mensaje con `CONTROL_FORM_100801125` se graba
con `PROC_GRABAR_MENSAJE_EVENTO` y la grilla se refresca.

#### Scenario: Carga de mensajes del titular actual
- **WHEN** hay una solicitud seleccionada con `txtcodclie` informado y el usuario hace click en
  `TAB_CONTACTOS`
- **THEN** `grillamensajes` muestra los `MENSAJES_CLIENTES` de `txtcodclie`, con las filas
  "MENSAJE CRM" en marrón (`#9a5833`), "RECLAMO ATC" en amarillo, "MENSAJES" en rosa y
  "UNIFICACION" en verde, igual que antes del cambio

#### Scenario: Alta de un mensaje
- **WHEN** el usuario elige una categoría en `ddlCatMensaje`, escribe en `txtMensaje` y hace click en
  `CONTROL_FORM_100801125`
- **THEN** el mensaje se graba para el titular actual vía `PROC_GRABAR_MENSAJE_EVENTO`, `txtMensaje`
  se vacía y `grillamensajes` se recarga mostrando el mensaje nuevo

### Requirement: Historial de contactos de los titulares anteriores de la solicitud
La sub-solapa "Historial de titulares" SHALL mostrar, en una grilla de solo lectura, los
`MENSAJES_CLIENTES` de los titulares anteriores de la solicitud `TXTCOD_CONFIG`. Un cliente es titular
anterior si figura en `HIST_CONFIG_CUOTA_PER_CLI` para ese `COD_CONFIGURACION` con un
`COD_CATEGORIA_AFILIADO` cuya categoría en `CAT_AFILIADO` tiene `PARENTESCO = 'Titular'`, y hoy NO es
titular de esa solicitud en `CONFIG_CUOTA_PER_CLIENTES` (mismo criterio de `PARENTESCO`). Los mensajes
del titular actual SHALL NOT aparecer en esta grilla (se ven en "Titular actual"). Los datos SHALL
obtenerse de `PROC_GET_MENSAJES_SOLICITUD_EXT` y mostrarse ordenados por `FECHA_HORA` descendente, con
columnas Fecha/Hora, Titular (nombre del cliente), Mensaje, Usuario y Categoría. Se muestran todos los
mensajes de esos clientes, sin filtrar por período de titularidad ni por solicitud.

#### Scenario: Solicitud con cambio de titular
- **WHEN** la solicitud `TXTCOD_CONFIG` tuvo como titular al cliente A y hoy tiene como titular al
  cliente B, ambos con mensajes en `MENSAJES_CLIENTES`, y el usuario hace click en la sub-solapa
  "Historial de titulares"
- **THEN** la grilla muestra solo los mensajes de A, ordenados por `FECHA_HORA` descendente, con el
  nombre de A en la columna Titular, y ningún mensaje de B

#### Scenario: Varios titulares anteriores
- **WHEN** la solicitud tuvo como titulares a los clientes A y C antes del titular actual B
- **THEN** la grilla muestra los mensajes de A y de C mezclados, ordenados por `FECHA_HORA`
  descendente, con el nombre de cada uno en la columna Titular

#### Scenario: Solicitud que nunca cambió de titular
- **WHEN** la solicitud tuvo siempre el mismo titular y el usuario hace click en "Historial de
  titulares"
- **THEN** la grilla queda vacía, sin error visible para el usuario

#### Scenario: Titular actual registrado también en el historial
- **WHEN** el titular actual B figura en `HIST_CONFIG_CUOTA_PER_CLI` con categoría de titular
- **THEN** sus mensajes igual no aparecen en "Historial de titulares"

#### Scenario: Ex titular que hoy es dependiente
- **WHEN** el cliente A fue titular de la solicitud y hoy figura en ella con una categoría cuyo
  `PARENTESCO` no es `'Titular'`
- **THEN** sus mensajes aparecen en "Historial de titulares" como titular anterior

#### Scenario: Cliente que nunca fue titular
- **WHEN** un cliente figura en la solicitud (actual o históricamente) solo con categorías cuyo
  `PARENTESCO` no es `'Titular'` (por ejemplo, un adherente)
- **THEN** sus mensajes no aparecen en "Historial de titulares"

#### Scenario: Titulares anteriores sin mensajes
- **WHEN** ninguno de los titulares anteriores de la solicitud tiene `MENSAJES_CLIENTES`
- **THEN** la grilla queda vacía, sin error visible para el usuario

#### Scenario: Colores por categoría
- **WHEN** la grilla de historial muestra filas de categoría "MENSAJE CRM", "RECLAMO ATC",
  "MENSAJES" o "UNIFICACION"
- **THEN** se pintan con los mismos colores que en `grillamensajes`

### Requirement: Carga bajo demanda de la grilla de historial
La grilla de "Historial de titulares" SHALL cargarse al hacer click en esa sub-solapa, limpiándola
antes, y solo si hay una solicitud efectivamente cargada (`txtcodclie` y `TXTCOD_CONFIG` informados; un
número tipeado en `TXTCOD_CONFIG` sin solicitud cargada no alcanza). Con el precompilador
`PRJ_ODONTOS` SHALL usar `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT` y traer como máximo 100 filas.

#### Scenario: Sin solicitud seleccionada
- **WHEN** no hay una solicitud cargada (`txtcodclie` vacío) y el usuario hace click en "Historial de
  titulares"
- **THEN** la grilla queda vacía y no se invoca ningún webservice

#### Scenario: Instalación con PRJ_ODONTOS
- **WHEN** existe el precompilador `PRJ_ODONTOS` y los titulares anteriores de la solicitud tienen más de 100
  mensajes
- **THEN** la grilla muestra los 100 más recientes

#### Scenario: Cambio de solicitud
- **WHEN** el usuario selecciona otra solicitud y vuelve a hacer click en "Historial de titulares"
- **THEN** la grilla muestra solo los mensajes de los titulares anteriores de la solicitud nueva

### Requirement: Historial de solo lectura
La sub-solapa "Historial de titulares" SHALL NOT ofrecer controles para cargar, editar ni eliminar
mensajes.

#### Scenario: Controles disponibles en el historial
- **WHEN** el usuario está en "Historial de titulares"
- **THEN** solo ve la grilla, sin selector de categoría, campo de mensaje ni botón Cargar

### Requirement: Objetos compartidos de mensajes sin cambios
`PROC_GET_MENSAJES_CLIENTES_EXT` y `PROC_GRABAR_MENSAJE_EVENTO` SHALL mantener su firma y su
comportamiento, de modo que los demás formularios que los usan no cambian.

#### Scenario: Otro formulario consulta mensajes de un cliente
- **WHEN** un formulario distinto de `abm/ConsultaMostradorServiciosSociales` invoca
  `PROC_GET_MENSAJES_CLIENTES_EXT` o `PROC_GRABAR_MENSAJE_EVENTO`
- **THEN** obtiene el mismo resultado que antes de este change

### Requirement: Búsqueda de titulares por solicitud indexada
La búsqueda de titulares históricos de una solicitud SHALL resolverse sobre
`HIST_CONFIG_CUOTA_PER_CLI` usando el índice `IDX_HIST_CFG_CUO_PER_CLI_CONFIG` sobre
`COD_CONFIGURACION`, sin recorrer la tabla completa.

#### Scenario: Plan de ejecución
- **WHEN** se ejecuta `PROC_GET_MENSAJES_SOLICITUD_EXT` para un `COD_CONFIGURACION`
- **THEN** el plan de ejecución muestra el acceso a `HIST_CONFIG_CUOTA_PER_CLI` vía
  `INDEX (IDX_HIST_CFG_CUO_PER_CLI_CONFIG)` y no `NATURAL`
