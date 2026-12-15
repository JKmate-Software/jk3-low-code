**Tarea JKmate:** #6656 -- Modificar Cuotas Periódicas: registrar cada modificación como contacto MOD CAMBIO CUOTA
**Ticket JKmate:** #74809 -- Ajuste form Modificación cuotas

## Why

Ninguna de las acciones de `abm/ModificarCuota` (Modificar Cuotas Periódicas, 1111210252) deja rastro: Plenitud registra a mano estos cambios como contactos con la categoría "MOD CAMBIO CUOTA" (2057 en su base, ya hay 55 cargados así) y pide que el sistema lo haga solo, con observación, usuario, fecha y categoría. El cliente los consulta en la solapa Contactos de Consulta Mostrador Servicios Sociales ("Titular actual"). En el ticket la menciona como "Generación de Servicios Sociales", pero ese formulario no tiene solapa Contactos.

## What Changes

- Macro nueva `CATM_MODCU` en `CONFIGURACION_GENERAL` (categoría de mensaje para modificación de cuotas periódicas), con el mismo patrón que `CATM_BAJAC` de `PROC_BAJA_CONTRATOS_JK3` (plenitud-test): referencia a `CAT_MENSAJE` y `VALOR_ENTERO` NULL por defecto. Si la macro está vacía no se registra nada, así que el comportamiento queda igual en los clientes que no la configuren.
- SP nuevo `PROC_INS_CONTACTO_MOD_CUOTA(P_COD_CONFIGURACION, P_COD_USUARIO, P_DETALLE)`:
  - inserta un registro en `MENSAJES_CLIENTES` con el cliente de la afiliación (`CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`), la categoría de la macro, el usuario, `CURRENT_TIMESTAMP`, `COD_CONFIGURACION` y el mensaje `CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS - <detalle>`;
  - si la macro está vacía, no inserta y devuelve OK.
- Webservice `PROC_INS_CONTACTO_MOD_CUOTA`, linkeado al formulario.
- `FORM_SCRIPTS` de ModificarCuota: después de que termine bien cada acción que modifica la afiliación, registra un contacto con la acción y su detalle. Las acciones son:
  - anular cuota(s), eliminar cuotas, partir cuota, sobre cuota, generar cuotas;
  - actualizar datos de vencimiento, cambiar el responsable de pago, suspendido hasta;
  - alta y baja de descuentos y de gastos.
- Una acción masiva genera un solo contacto. La anulación de varias cuotas lista solo las que se anularon bien.
- Si la acción se hizo pero falla el registro del contacto, se avisa al usuario.
- No hay cambios **BREAKING**: no se modifica ningún SP existente ni Consulta Mostrador.

## Capabilities

### New Capabilities
- `modificar_cuota/registro-contactos-modificacion-cuotas`: registro automático, como contacto del cliente, de cada modificación exitosa hecha en Modificar Cuotas Periódicas, condicionado a la categoría configurada en `CATM_MODCU`.

### Modified Capabilities
_(ninguna: no hay specs existentes de este formulario, y la visualización en Consulta Mostrador no cambia)_

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/1111210252-ModificarCuota/` (`abm/ModificarCuota`), evento `FORM_SCRIPTS` (código de evento 1030): helper nuevo para registrar el contacto y llamadas desde `AnularCuota`, `EliminarCuotas`, `DividirCuota`, `GenSobreCuota`, `AgregarCuotas`, `Btn_ActVencimiento`, `updateCliente`, `GuardarDescuento`, `eliminarcuotas`, `GuardarGastos` y `eliminargastos`.
- `btnGuardarFechaSus` (evento click de control, inline): llamada al helper después de `wsSetSuspendidoHasta`.
- Los contactos se ven, sin cambios, en `abm/ConsultaMostradorServiciosSociales` > Contactos > "Titular actual" (`PROC_GET_MENSAJES_CLIENTES_EXT`).

**Tools MCP (cambio estructural)**
- `crear_webservice_desde_procedure` (`PROC_INS_CONTACTO_MOD_CUOTA`, linkeado a 1111210252).
- `crear_evento_formulario` / `crear_evento_control` con el código completo (o edición del `.js` en `eventos/` si el formulario está montado), y `compilar_y_previsualizar`.
- Sin controles nuevos.

**Base de datos** (scripts en `db-scripts/ModificarCuota/pendientes/`; se aplican solo con confirmación explícita del desarrollador)
- `INSERT` de la macro `CATM_MODCU` en `CONFIGURACION_GENERAL` (idempotente, `VALOR_ENTERO` NULL).
- `CREATE OR ALTER PROCEDURE PROC_INS_CONTACTO_MOD_CUOTA` (nuevo).
- Sin cambios de esquema en tablas. No se modifica ningún objeto existente, así que no aplica `JKMT_DONDE_SE_USA` ni hace falta rollback.
- Configuración en Plenitud (fuera de los scripts): `CATM_MODCU` con valor 2057 ("MOD CAMBIO CUOTA"), cargado desde la configuración general.

**Dependencias nuevas a declarar en `dependencias.json`**
- Webservice `PROC_INS_CONTACTO_MOD_CUOTA`.
