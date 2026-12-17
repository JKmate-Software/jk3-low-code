**Tarea JKmate:** #7294 -- [Ticket: 72649] ESTADO DE DEUDA
**Ticket JKmate:** #72649 -- ESTADO DE DEUDA

# Proposal

## Why

`fl-ticket-72649-estados-deuda-por-dias` (archivado, migración `codScript` 144) dejó el recálculo
masivo `PROC_ACT_EST_DEU_X_DIAS`, que corre todas las solicitudes en una sola transacción. En una
base grande eso es una transacción larga: si falla una solicitud se deshace toda la corrida, y
mientras corre bloquea `CONFIG_CUOTAS_PERIODICAS`. Honduras ya lo resolvió con un `.bat` que genera
una línea `EXECUTE PROCEDURE ...(cod); COMMIT;` por solicitud y la ejecuta con isql, dejando un log.
Queremos ese mismo esquema como solución general para todos los clientes, empezando por Zunda.
La política de deuda cambia mucho de un cliente a otro, así que la parte común es el `.bat` y cada
cliente aporta su propio generador.

El recálculo por solicitud que hoy existe, `PRV_ACT_EST_DEU_CONFIG_DIAS`, es privado y por
convención solo lo llama otro SP. Para que lo invoque un script de isql hace falta un SP público.

## What Changes

- SP público nuevo y ejecutable `PROC_ACT_EST_DEU_DIAS_X_CODCF(P_COD_CONFIGURACION)`:
  - valida el parámetro;
  - delega en `PRV_ACT_EST_DEU_CONFIG_DIAS`;
  - devuelve `ACTUALIZADA`, `RESULTADO` y `MENSAJE_ERROR`;
  - es el que llama cada línea del script de Zunda.
- `docs/despliegues/tareas-programadas/` (nuevo, versionado):
  - `actualizar-estados-deuda.bat`: genérico. Recibe la base y el `.sql` generador del cliente, y
    corre isql dos veces: la primera genera el script de ejecución y la segunda lo ejecuta, con un
    COMMIT por solicitud. Deja el log y termina con un código de salida distinto según el resultado
    (OK, errores, no pudo generar).
  - `generar-estados-deuda-x-dias.sql`: generador de los clientes que usan estados por días de
    atraso, como Zunda. Usa el filtro de `PROC_ACT_EST_DEU_X_DIAS`.
  - `generar-estados-deuda-honduras.sql`: generador de Honduras, que llama a
    `PROC_ACT_EST_DEU_CUOPER_X_CODCF` y queda como ejemplo de un cliente con política propia.
  - `README.md`: instalación en el server del cliente (variables `ISC_USER`/`ISC_PASSWORD`, ruta
    de isql, `schtasks` nocturno, logs y su limpieza, cómo sumar el generador de un cliente nuevo).
- El paso 6 de `docs/despliegues/zunda/fl-72649-README.md` pasa a apuntar a esa carpeta.
  - La primera corrida manual (paso 5) sigue con `PROC_ACT_EST_DEU_X_DIAS`, que no cambia.

## Capabilities

### New Capabilities

_Ninguna._

### Modified Capabilities

- `estados_deudas/estado-deuda-por-dias-vencidos`: se agregan dos requisitos. Uno es el recálculo
  de una solicitud invocable desde afuera (`PROC_ACT_EST_DEU_DIAS_X_CODCF`). El otro es la corrida
  programada con un commit por solicitud y log. Los requisitos existentes no cambian.

## Impact

- **Código / formulario afectado**: ninguno. `abm/estados_deudas` no cambia. Documentación nueva en
  `docs/despliegues/tareas-programadas/` y ajuste de `docs/despliegues/zunda/fl-72649-README.md`.
- **Tools MCP para el cambio estructural**: ninguna (sin cambios de formulario).
- **Cambios de BD**: un SP nuevo, `PROC_ACT_EST_DEU_DIAS_X_CODCF`, en
  `db-scripts/estados_deudas/pendientes/fl-72649-06-proc-act-est-deu-dias-x-codcf.sql`. No se
  modifica ningún objeto existente: `PRV_ACT_EST_DEU_CONFIG_DIAS` y `PROC_ACT_EST_DEU_X_DIAS` quedan
  como están. Va en una migración nueva, que se aplica en Zunda después de la 144.
- **Dependencias nuevas en `dependencias.json`**: ninguna. El SP no se expone como webservice.
- **Servers de clientes**: la instalación de la tarea programada la hace el desarrollador. El agente
  no ejecuta nada en la base ni en el server de un cliente.
