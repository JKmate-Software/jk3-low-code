**Ticket JKmate:** #75335 -- Crear formulario alta masiva de solicitudes

## Why

Tras probar la reactivación masiva de solicitudes en testing, Plenitud pidió (ticket 75335, 2026-11-18) que cada
solicitud reactivada deje un registro en **Contactos** con la categoría de mensaje 2177 "REACTIVACION MASIVA DE
CONTRATOS", el usuario y la fecha y hora. Hoy la reactivación solo queda en las tablas de historial propias
(`REACTIVACIONES_*`), que no se ven desde la atención al cliente.

## What Changes

- **Macro nueva `CATM_REACM`** en `CONFIGURACION_GENERAL` (categoría de mensaje de la reactivación masiva), con el
  patrón de `CATM_MODCU`: referencia a `CAT_MENSAJE`, `VALOR_ENTERO` NULL por defecto. En Plenitud se configura en 2177
  (ya existe en producción y en `plenitud-test`).
- **Bloqueo si no está configurada**: si `CATM_REACM` está vacía o apunta a una categoría que no existe en
  `CAT_MENSAJE`, ni el análisis del archivo (`PROC_IMP_CSV_SEMI_REACT_MASIVA`) ni el proceso
  (`PROC_SET_REACTIVACION_MASIVA`) se ejecutan: devuelven `RESULTADO = 0` con un mensaje que nombra la macro, igual que
  hoy con `ESTREACORI` / `ESTREACDES`. A diferencia de `CATM_MODCU` (vacía = no registra), acá la macro vacía bloquea:
  decisión del desarrollador.
- **Un contacto por solicitud reactivada**: `PROC_SET_REACTIVACION_MASIVA` inserta en `MENSAJES_CLIENTES`, en la misma
  transacción de la reactivación, una fila por cada solicitud del lote: cliente = titular de la solicitud, la solicitud
  (`COD_CONFIGURACION`), la categoría de la macro, el usuario que procesa y la fecha y hora del lote, con el mensaje
  `SOLICITUD REACTIVADA DESDE REACTIVACION MASIVA - Lote <n> - Contrato <cod> - Archivo <nombre>`. Si falla el
  registro, el lote entero vuelve atrás. `CAT_MENSAJE` no cambia.
- Sin cambios de firma en ningún SP ni en el formulario: los mensajes de error ya se muestran con `MENSAJE_ERROR`.

## Capabilities

### New Capabilities
_Ninguna._

### Modified Capabilities
- `reactivacion_masiva_ss/reactivacion-masiva-solicitudes`: la macro `CATM_REACM` pasa a ser requisito del análisis y
  del proceso, y cada solicitud reactivada queda registrada como contacto del titular.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741719-reactivacion_masiva_ss/` (`abm/reactivacion_masiva_ss`). Sin
  cambios de controles ni de eventos.
- **Consumidores de los objetos modificados** (`JKMT_DONDE_SE_USA`, 2026-11-19):
  - `abm/reactivacion_masiva_ss` `FORM_SCRIPTS` (riesgo MEDIO): usa el webservice `PROC_SET_REACTIVACION_MASIVA`;
    cambia solo la lógica interna, misma firma.
  - `abm/reactivacion_masiva_ss` `FORM_SCRIPTS` (riesgo MEDIO): usa el webservice `PROC_IMP_CSV_SEMI_REACT_MASIVA`;
    agrega una validación de configuración, misma firma.
  - No hay otros consumidores.
- **Tools MCP**: ninguna para estructura. `compilar_y_previsualizar` no hace falta (no cambia el formulario).
- **Cambios de BD** (scripts en `db-scripts/reactivacion_masiva_ss/pendientes/`, con respaldo en `rollback/`):
  - `INSERT` de la macro `CATM_REACM` (idempotente).
  - Nueva versión de `PROC_IMP_CSV_SEMI_REACT_MASIVA` y de `PROC_SET_REACTIVACION_MASIVA` (`CREATE OR ALTER`).
  - Sin cambios de esquema en tablas.
  - Para `plenitud-test` (lo corre el desarrollador a mano, fuera del flujo de `pendientes/`): script con la macro
    configurada en 2177 y las dos versiones nuevas.
- **Datos que cambia en producción**: además de lo actual, `MENSAJES_CLIENTES` (una fila por solicitud reactivada). En
  Plenitud `TR_MENSAJES_CLIENTES_BI` impide borrar contactos: revertir un lote a mano los deja.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna (los dos webservices ya están linkeados).
