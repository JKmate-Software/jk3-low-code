# consulta_mostrador_servicios_sociales/alerta-contacto-cliente Specification

## Purpose

Avisar al operador de Consulta Mostrador Servicios Sociales (`abm/ConsultaMostradorServiciosSociales`) que el cliente que acaba de cargar tiene una observación de contacto marcada como alerta (categoría con "Informa alerta"). También le permite desactivar esa alerta desde la pestaña Contactos para que no se repita.

## Requirements

### Requirement: Aviso de la alerta de contacto vigente al cargar un cliente
Cuando se elige una fila en el browser `CONSULTA_CO_TITULAR_FILTRO_JK3` dentro de `BuscaDatos`, el formulario SHALL consultar el webservice `ObtenerAlertaMensaje` con `COD_CLIENTE = fila.COD_CLIENTE`. Esa consulta SHALL hacerse junto a `validarSaldoFavorCliente(fila.COD_CLIENTE)`.

`ObtenerAlertaMensaje` devuelve el mensaje más reciente de `MENSAJES_CLIENTES` del cliente que cumple todo esto:
- su categoría tiene `CAT_MENSAJE.INFORMA_ALERTA = 1`;
- `LEIDO = 0`;
- `COD_USUARIO_CANCELO_ALARMA` y `FECHA_CANCELO_ALARMA` están vacíos.

Si devuelve una fila, el formulario SHALL mostrar el aviso "Debe revisar las observaciones: " seguido de `MENSAJE`. Es el mismo texto que muestra Consulta General de Cliente.

El aviso SHALL usar `BSAlert` en Bootstrap 4 y `BSNotify(..., "info")` en el resto de las versiones, según `detectarBootstrapVersion()`.

Si la fila elegida es un protegido (`ES_PROTEGIDO = 1`), `fila.COD_CLIENTE` es el titular de la configuración. La alerta SHALL corresponder a ese cliente, que es el mismo con el que se graban los contactos (`txtcodclie`).

#### Scenario: Cliente con una observación en categoría que informa alerta
- **WHEN** se elige en `CONSULTA_CO_TITULAR_FILTRO_JK3` un cliente que tiene en `MENSAJES_CLIENTES` un mensaje de categoría `23 OBSERVACION` (`INFORMA_ALERTA = 1`), con `LEIDO = 0` y sin cancelar
- **THEN** se muestra el aviso "Debe revisar las observaciones: <MENSAJE>" con el texto del mensaje más reciente que cumple esas condiciones

#### Scenario: Cliente con varias alertas vigentes
- **WHEN** el cliente tiene dos o más mensajes vigentes en categorías con `INFORMA_ALERTA = 1`
- **THEN** se muestra un único aviso, con el mensaje de `FECHA_HORA` más reciente

#### Scenario: Cliente sin alertas
- **WHEN** el cliente no tiene mensajes en categorías con `INFORMA_ALERTA = 1`, o todos están desactivados (`FECHA_CANCELO_ALARMA` informada o `LEIDO = 1`)
- **THEN** no se muestra ningún aviso de alerta de contacto y no se produce error en consola (no se indexa `resultados[0]` sin validar la longitud)

#### Scenario: Búsqueda por código externo
- **WHEN** el cliente se carga con la búsqueda por Código / Código Externo 2 (`buscarPorCodigoExterno`), que termina en `BuscaDatos`
- **THEN** el comportamiento es el mismo que con cualquier otra búsqueda: se consulta `ObtenerAlertaMensaje` y, si corresponde, se muestra el aviso

#### Scenario: Aviso de saldo a favor y de alerta en la misma búsqueda
- **WHEN** el cliente elegido tiene saldo a favor (`validarSaldoFavorCliente`) y además una alerta de contacto vigente
- **THEN** el operador puede leer los dos avisos: uno no oculta ni reemplaza al otro sin haber sido visto

### Requirement: Botón para desactivar la alerta de contacto vigente
La pestaña Contactos > Titular actual (`TAB_CONTACTOS_ACTUAL`) SHALL tener un botón `btnDesactivarAlerta` con el texto "Desactivar alerta".

El botón SHALL estar visible solo mientras el cliente cargado tenga una alerta de contacto vigente, según la última consulta a `ObtenerAlertaMensaje`. Al iniciar una búsqueda nueva, el botón SHALL ocultarse y SHALL olvidarse la alerta del cliente anterior.

Al hacer clic, el formulario SHALL invocar `PROC_SET_DESAC_ALERT_MEN_CLI` con estos parámetros:
- `PCOD_CATEGORIA_MENSAJE = COD_MENSAJE_CLIENTE` de la alerta vigente (el parámetro se llama así, pero recibe el código del mensaje);
- `PLEIDO = 1`;
- `PCOD_USUARIO_CANCELO_ALARMA = User_Data.COD_USUARIO`.

El SP marca el mensaje como leído y registra el usuario y la fecha de cancelación.

#### Scenario: Desactivar la alerta vigente
- **WHEN** el cliente cargado tiene una alerta vigente y el operador hace clic en "Desactivar alerta"
- **THEN** `PROC_SET_DESAC_ALERT_MEN_CLI` devuelve `RESULTADO = 1`
- **AND** se informa que la alerta fue desactivada
- **AND** en `MENSAJES_CLIENTES` ese mensaje queda con `LEIDO = 1`, `COD_USUARIO_CANCELO_ALARMA` igual al usuario logueado y `FECHA_CANCELO_ALARMA` informada
- **AND** al volver a buscar al cliente ese mensaje ya no genera aviso

#### Scenario: Quedan otras alertas después de desactivar
- **WHEN** después de desactivar una alerta el cliente todavía tiene otro mensaje vigente en una categoría con `INFORMA_ALERTA = 1`
- **THEN** el formulario vuelve a consultar `ObtenerAlertaMensaje` sin mostrar el aviso emergente
- **AND** el botón sigue visible y apunta a la nueva alerta vigente

#### Scenario: No quedan alertas después de desactivar
- **WHEN** después de desactivar una alerta `ObtenerAlertaMensaje` no devuelve filas
- **THEN** el botón `btnDesactivarAlerta` se oculta

#### Scenario: Cliente sin alerta vigente
- **WHEN** se carga un cliente sin alerta vigente, o todavía no se cargó ningún cliente
- **THEN** el botón `btnDesactivarAlerta` no está visible

#### Scenario: Falla al desactivar
- **WHEN** `PROC_SET_DESAC_ALERT_MEN_CLI` devuelve `RESULTADO` distinto de 1, o el webservice responde con error
- **THEN** se muestra el error con `BSAlert` (nunca `alert()`)
- **AND** el botón queda visible para reintentar

### Requirement: Estado del botón tras cargar un contacto
Después de grabar un contacto con `CargarMensaje()`, el formulario SHALL volver a consultar `ObtenerAlertaMensaje` para el cliente cargado y actualizar la visibilidad de `btnDesactivarAlerta`. En esa consulta no SHALL mostrar el aviso emergente: el operador acaba de escribir la observación.

#### Scenario: Se carga un contacto en una categoría que informa alerta
- **WHEN** el operador graba un contacto con categoría `23 OBSERVACION` (`INFORMA_ALERTA = 1`) para un cliente que no tenía alertas
- **THEN** no aparece el aviso emergente
- **AND** el botón "Desactivar alerta" pasa a estar visible

#### Scenario: Se carga un contacto en una categoría que no informa alerta
- **WHEN** el operador graba un contacto con una categoría con `INFORMA_ALERTA = 0`
- **THEN** la visibilidad del botón no cambia respecto de las alertas que ya tuviera el cliente
