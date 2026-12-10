## Context

El motivo está en proposal.md (Why) y los requisitos en `specs/consulta_mostrador_servicios_sociales/alerta-contacto-cliente/spec.md`.

Estado actual en DESARROLLO (formulario `1000010134`, `FORM_SCRIPTS` evento 173613):
- `BuscaDatos(parametros)` abre `CONSULTA_CO_TITULAR_FILTRO_JK3`. Al elegir una fila llama a `llenarcampos(fila)`, `CargarParametros()` y `validarSaldoFavorCliente(fila.COD_CLIENTE)`, y después aplica la lógica de protegido. Ese es el único punto por el que pasan todas las búsquedas, incluida `buscarPorCodigoExterno`.
- La pestaña Contactos > Titular actual (`TAB_CONTACTOS_ACTUAL`, 1117412344) tiene, en orden:
  - `ddlCatMensaje` (2);
  - `txtMensaje` (3);
  - el botón "Cargar" `CONTROL_FORM_100801125` (4, `col-md-2`);
  - un HTMLBOX (5);
  - `grillamensajes` (6, SELGRID sin selección).
- `cargarMensajeCliente(codclie)` llena la grilla con `PROC_GET_MENSAJES_CLIENTES_EXT`. El usuario logueado está en `User_Data.COD_USUARIO`.

Lo que ya existe y se reutiliza sin cambios:
- **`ObtenerAlertaMensaje` (11185147):** `DATASET_SQL`. Devuelve una fila (`ROWS 1`) con `COD_MENSAJE_CLIENTE`, `MENSAJE`, `FECHA_HORA`, `COD_CATEGORIA_MENSAJE`, `CATEGORIA`, `COD_USUARIO` y `ALIAS`. Ya lo usa Consulta General de Cliente (`1002011519`) en OASIS64 y OMSASERSOC.
- **`PROC_SET_DESAC_ALERT_MEN_CLI` (11185170):** webservice sobre el SP del mismo nombre, que devuelve `RESULTADO`. El webservice está en DESARROLLO, pero el SP solo está en las bases del cliente.

## Goals / Non-Goals

**Goals:**
- Reproducir en Consulta Mostrador el comportamiento de Consulta General de Cliente (OASIS64): mostrar el aviso y permitir desactivarlo, reutilizando sus webservices.
- Tener `PROC_SET_DESAC_ALERT_MEN_CLI` en DESARROLLO para poder probar.

**Non-Goals:**
- Mostrar todas las alertas vigentes a la vez: se muestra la más reciente, como en Consulta General.
- Desactivar alertas puntuales eligiendo una fila de `grillamensajes`: la grilla sigue sin selección.
- Cambiar `ObtenerAlertaMensaje`, `PROC_CLIENTE_MENS_INFOR_ALERTA` u otros objetos compartidos.
- Agregar el botón de desactivar a Consulta General de Cliente en OMSASERSOC: no lo tiene, pero está fuera de este ticket.

## Decisions

### 1. Webservice de consulta: `ObtenerAlertaMensaje` en vez de `PROC_CLIENTE_MENS_INFOR_ALERTA`
- **Por qué este:**
  - Devuelve `COD_MENSAJE_CLIENTE`, que hace falta para desactivar; el SP alternativo solo devuelve `MENSAJE`.
  - Respeta `LEIDO`, que es lo que marca la desactivación.
  - Es el que usa la pantalla que el cliente toma como referencia.
- **Alternativa descartada:** `PROC_CLIENTE_MENS_INFOR_ALERTA` (usado en Ficha de Visaciones). No trae el código del mensaje y no filtra por `LEIDO`.
- **Nota:** el webservice es `DATASET_SQL`, con SQL directo, lo que va contra BD-01. Se reutiliza tal cual porque ya está desplegado y en uso en las bases del cliente; reescribirlo como SP queda fuera de alcance.

### 2. Llamada asincrónica, en el mismo punto que el aviso de saldo
- **Qué:** una función nueva, `consultarAlertaContacto(codCliente, mostrarAviso)`, declarada en `FORM_SCRIPTS`.
  - Usa `WebserviceJKMT.Ejecutar` asincrónico.
  - Guarda `COD_MENSAJE_CLIENTE` en una variable del formulario (`codMensajeAlertaVigente`).
  - Muestra u oculta `btnDesactivarAlerta` con `.parent().show()/.hide()`, porque `VISIBLE` no está implementada.
  - Muestra el aviso solo si `mostrarAviso` es verdadero.
- **Desde dónde se llama:**
  - en `BuscaDatos`, justo después de `validarSaldoFavorCliente(fila.COD_CLIENTE)`, con `mostrarAviso = true`;
  - después de grabar en `CargarMensaje()` y después de desactivar, con `false`.
- **Limpieza:** al entrar a `BuscaDatos` se borra `codMensajeAlertaVigente` y se oculta el botón.
- **Encadenado con el aviso de saldo (ajuste de implementación):** en la prueba con un cliente con saldo a favor y alerta, el aviso de saldo pisó al de alerta, porque `BSAlert` usa un único modal. Por eso `validarSaldoFavorCliente(codCliente, alFinalizar)` recibe ahora un callback opcional. Se ejecuta en cuatro casos:
  - al cerrar su `BSAlert` (`onaccept`);
  - después del `BSNotify`;
  - sin saldo;
  - ante un error.

  `BuscaDatos` llama a `consultarAlertaContacto(fila.COD_CLIENTE, true)` dentro de ese callback. El comportamiento del aviso de saldo (`alerta-saldo-favor`) no cambia.
- **Alternativa descartada:** `CallWebService`, sincrónico. Bloquea la UI en la búsqueda, que es el camino más usado del formulario.

### 3. Formato del aviso
- **Qué:** se usa el mismo patrón `detectarBootstrapVersion()` que `validarSaldoFavorCliente`: `BSAlert` en Bootstrap 4 y `BSNotify(..., "info")` en el resto.
- **Texto:** "Debe revisar las observaciones: " + `MENSAJE`, igual que Consulta General, para que el usuario lo reconozca.
- **Alternativa considerada:** sumar categoría y usuario (`CATEGORIA`, `ALIAS`). Se descarta para mantener el mismo texto; se puede agregar después sin cambiar el comportamiento.

### 4. El botón desactiva la alerta vigente, no una fila elegida en la grilla
- **Qué:** el botón actúa sobre `codMensajeAlertaVigente`, que es la misma alerta que se acaba de mostrar.
- **Por qué:**
  - Evita activar la selección en `grillamensajes`, que hoy no la tiene y usa `pintarFilas()` y un DataTable con estilos forzados.
  - Evita validar si la fila elegida es una alerta.
  - Consulta General, en cambio, toma la fila seleccionada de su grilla sin validar que sea una alerta.
- **Después de desactivar:** se vuelve a consultar sin mostrar el aviso. Si hay otra alerta vigente, el botón queda para esa.
- **Control:** BUTTON (`COD_TIPO_CONTROL` 25), `ID` `btnDesactivarAlerta`, `TITULO` "Desactivar alerta", `RESPONSIVE` `col-md-2`, dentro de `TAB_CONTACTOS_ACTUAL` y después de "Cargar".
  - Se ubica con `mover_control` pasando siempre `nuevoContenedorPadreId`; ese parámetro deja el control antes del indicado.
  - El clic se maneja con `crear_evento_control`, evento `click` (tipo 2, admitido por el tipo 25 en `relaciones_controles`). El evento solo llama a `desactivarAlertaContacto()`, que se declara en `FORM_SCRIPTS`.

### 5. SP `PROC_SET_DESAC_ALERT_MEN_CLI` copiado sin cambios de la base del cliente
- **Por qué sin cambios:**
  - El webservice 11185170 y los formularios del cliente ya dependen de esa firma: `PCOD_CATEGORIA_MENSAJE INTEGER`, `PLEIDO SMALLINT`, `PCOD_USUARIO_CANCELO_ALARMA INTEGER`, que devuelve `RESULTADO INTEGER`.
  - Cambiarle el nombre, los parámetros o el contrato (por ejemplo, `RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`) haría divergir DESARROLLO de las bases del cliente y rompería Consulta General de OASIS64 al desplegar.
- **Origen:** el código sale de `RDB$PROCEDURE_SOURCE` y `RDB$PROCEDURE_PARAMETERS` de `omsasersoc-test`. Es igual al de `oasis-test`.
- **Script:** `CREATE OR ALTER`, idempotente. Como el SP no existe en DESARROLLO, no hay estado previo que respaldar en `rollback/`; el inverso, `DROP PROCEDURE`, va en el encabezado.
- **Hacia el cliente:** no hace falta subirlo al repositorio central de migraciones para este cliente, porque ya lo tiene. Si se adopta al archivar, el script resultante no cambia nada allá.

## Risks / Trade-offs

- **[Dos avisos seguidos en Bootstrap 4]** `BSAlert` de saldo y `BSAlert` de alerta pueden superponerse o pisarse.
  - Mitigación: verificar en el navegador con un cliente que tenga los dos.
  - Si un modal tapa al otro, encadenar el de alerta para después de cerrar el de saldo, o pasar el de alerta a `BSNotify`. No cambia el spec: el escenario exige que se vean los dos.
- **[El nombre del parámetro engaña]** `PCOD_CATEGORIA_MENSAJE` recibe `COD_MENSAJE_CLIENTE`.
  - Mitigación: comentario en el JS. No se renombra (Decisión 5).
- **[`LEIDO = 1` también lo usa el resto del sistema]** Desactivar la alerta marca el mensaje como leído, igual que en Consulta General de OASIS64. Es el comportamiento del SP existente y se acepta.
- **[El formulario del cliente está en una versión anterior]** OMSASERSOC tiene el evento 24036 (unos 60.000 caracteres) y DESARROLLO el 173613 (unos 70.000). Al desplegar sube todo lo acumulado.
  - Mitigación: dejar anotada la diferencia en la tarea de despliegue. No bloquea la implementación.
- **[Alertas viejas acumuladas]** En OMSASERSOC hay 25 mensajes `OBSERVACION` vigentes. A partir del despliegue, todos esos clientes van a mostrar el aviso hasta que alguien lo desactive. Es el comportamiento pedido; conviene avisarlo al cliente.

## Migration Plan

1. Aplicar en DESARROLLO `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_SET_DESAC_ALERT_MEN_CLI.sql`, con la confirmación de `jkmate-apply`.
2. Implementar en el formulario, compilar y probar en DESARROLLO.
3. Desplegar el formulario al cliente. Ahí no hacen falta scripts de BD: el SP y los webservices ya existen.
4. Rollback del formulario: volver a la versión anterior en el VCS. Rollback del SP en DESARROLLO: `DROP PROCEDURE PROC_SET_DESAC_ALERT_MEN_CLI`, como dice el encabezado del script.
