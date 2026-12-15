**Ticket JKmate:** #75495 -- Aviso en pantalla al buscar un cliente con observación en Consulta Mostrador

## Why

En Consulta Mostrador Servicios Sociales (`abm/ConsultaMostradorServiciosSociales`), las observaciones que se cargan en la pestaña Contactos no avisan nada cuando se vuelve a buscar al cliente. El usuario tiene que entrar a Contactos para verlas.

En la base de Oasis (OASIS64), Consulta General de Cliente ya muestra un aviso con la observación vigente y permite desactivarlo. El cliente (Organización Martínez, ticket #75495) pide lo mismo en Servicios Sociales.

En su base de Servicios Sociales (OMSASERSOC) ya marcaron la categoría `23 OBSERVACION` con "Informa alerta" (`CAT_MENSAJE.INFORMA_ALERTA = 1`) y tiene 25 mensajes activos. Hoy ninguno se ve desde Consulta Mostrador.

## What Changes

- **Aviso al elegir un cliente:** cuando se elige un cliente en el browser de `BuscaDatos`, el formulario consulta la alerta de contacto vigente con el webservice existente `ObtenerAlertaMensaje`.
  - Si el cliente tiene una, muestra un aviso con el texto de la observación.
  - Vale para todas las búsquedas, incluida la búsqueda por código externo, porque todas terminan en `BuscaDatos`.
- **Botón "Desactivar alerta":** se agrega en la pestaña Contactos > Titular actual.
  - Es visible solo cuando el cliente cargado tiene una alerta vigente.
  - Desactiva esa alerta con el webservice existente `PROC_SET_DESAC_ALERT_MEN_CLI`, que registra el usuario y la fecha.
  - Es el mismo mecanismo que ya usa Consulta General de Cliente en OASIS64.
- **Estado del botón tras cargar un contacto:** al cargar un contacto nuevo, el botón se actualiza. No se vuelve a mostrar el aviso emergente.
- **SP faltante en DESARROLLO:** se crea `PROC_SET_DESAC_ALERT_MEN_CLI`, copiado sin cambios de la base del cliente.
  - El webservice 11185170 ya existe en DESARROLLO pero el SP no, así que hoy el webservice falla.
  - En las bases del cliente (OASIS64 y OMSASERSOC) el SP ya existe.

## Capabilities

### New Capabilities
- `consulta_mostrador_servicios_sociales/alerta-contacto-cliente`: aviso de la alerta de contacto vigente al cargar un cliente en Consulta Mostrador y desactivación de esa alerta desde la pestaña Contactos.

### Modified Capabilities
_Ninguna._ `alerta-saldo-favor` no cambia: el aviso nuevo se dispara en el mismo punto, pero es independiente.

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/`, proceso `1000010134`, `abm/ConsultaMostradorServiciosSociales`. El estado VCS es SOLICITUD APROBADA: hay que tomarlo antes de implementar.
  - `FORM_SCRIPTS` (evento 173613):
    - función nueva para consultar y mostrar la alerta;
    - llamada desde el callback de `BuscaDatos`;
    - actualización del estado del botón tras `CargarMensaje()`;
    - limpieza del estado al iniciar una búsqueda nueva.
  - Control nuevo: botón `btnDesactivarAlerta` (BUTTON, `COD_TIPO_CONTROL` 25) dentro de `TAB_CONTACTOS_ACTUAL` (1117412344), junto a "Cargar" (`CONTROL_FORM_100801125`).
- **Tools MCP:**
  - `crear_control` para el botón;
  - `crear_evento_control` con el evento `click` (tipo 2, admitido por el tipo 25) para el clic;
  - edición del `.js` de `FORM_SCRIPTS` existente;
  - `linkear_webservice_formulario` para los dos webservices;
  - `compilar_y_previsualizar`.
- **Base de datos:**
  - sin cambios de esquema;
  - un SP nuevo en DESARROLLO, `PROC_SET_DESAC_ALERT_MEN_CLI`, con script en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_SET_DESAC_ALERT_MEN_CLI.sql`;
  - no se modifica ningún SP ni webservice existente, así que no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas** a declarar en `dependencias/dependencias.json`, linkeándolas con confirmación:
  - `ObtenerAlertaMensaje` (11185147);
  - `PROC_SET_DESAC_ALERT_MEN_CLI` (11185170).
- **Despliegue al cliente (OMSASERSOC):**
  - el SP y los dos webservices ya existen allá;
  - el formulario de esa base está en una versión anterior a la de DESARROLLO (evento 24036 contra 173613); al desplegar sube también lo acumulado en DESARROLLO.
- **Configuración:** no requiere cambios. Las alertas dependen de que la categoría tenga "Informa alerta" en el ABM Categoría de Mensaje (1111111540).
