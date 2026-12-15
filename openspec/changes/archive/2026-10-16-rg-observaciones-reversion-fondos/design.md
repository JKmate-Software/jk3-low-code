## Context

Ver `proposal.md` (Why). Estado actual verificado contra DESARROLLO:

- `PROC_SET_REVERTIR_MOV_FONDO_JK3` ya declara `POBSERVACIONES BLOB SUB_TYPE TEXT` y el webservice
  homónimo ya lo mapea (`@POBSERVACIONES`), pero el cuerpo no lo usa. El cheque reinsertado se graba
  con `COALESCE(CQ.OBSERVACIONES||' - ', '')||' Reinsertado al Revertir'`.
- `MOVIMIENTOS_FONDOS.OBSERVACIONES` y `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` existen (dominio
  `T_TEXTO`, BLOB texto); `CHEQUES`/`SEMI_CHEQUES.OBSERVACIONES` también son BLOB texto.
- En `FORM_SCRIPTS` de `RevertirMovimientosFondos`, `POBSERVACIONES` solo se arma dentro del
  `if (existePrecompilador('PRJ_MEXICO'))`. `txtObservaciones` es visible siempre.
- `ver_movimientos_fondos` carga con `getMovimientoFondosXCodigo` y `consultas_reversiones` con
  `PROC_MOVIMIENTOS_REVERSION`; ambos webservices hacen `SELECT * FROM <SP>(...)`, así que un campo
  de salida nuevo llega al JS sin tocar el webservice.
- `ver_movimientos_fondos` y `consultas_reversiones` no están montados en esta instancia.

## Goals / Non-Goals

**Goals:**
- Una sola fuente de la observación: `MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento de reversión,
  leída por las dos consultas.
- Cero cambio de comportamiento cuando no hay observación (llamadores internos con NULL).

**Non-Goals:**
- Cambiar firmas de SPs o parámetros de webservices.
- Refactorizar `PROC_SET_REVERTIR_MOV_FONDO_JK3` a público/privado (`PRV_*`) según convención: es un
  SP existente con tres consumidores; se toca solo lo necesario.

## Decisions

1. **Normalizar la observación al inicio del SP**: `IF (TRIM(COALESCE(:POBSERVACIONES, '')) = '')
   THEN POBSERVACIONES = NULL;`. Así "vacío" y "solo espacios" se comportan como "sin observación"
   en las tres escrituras. Alternativa descartada: normalizar solo en JS; los llamadores internos y
   cualquier otro cliente quedarían sin cubrir.
2. **Cheque reinsertado**: `CASE WHEN :POBSERVACIONES IS NULL THEN <expresión actual> ELSE
   COALESCE(NULLIF(TRIM(CQ.OBSERVACIONES), '')||' - ', '')||:POBSERVACIONES END`. La rama NULL queda
   textual igual a hoy (incluido el espacio inicial de `' Reinsertado al Revertir'`); en la rama con
   texto, una observación previa vacía no deja un `' - '` colgando.
3. **Mismo valor en `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES`**: se agrega la columna al `INSERT ...
   SELECT` existente del bloque `ANULAR_CHEQUE = 1`, usando el parámetro ya normalizado.
4. **Consultas devuelven el BLOB tal cual** (`OBSERVACIONES BLOB SUB_TYPE TEXT` al final de
   `RETURNS`), sin `CAST` a `VARCHAR`: no trunca observaciones largas y es el tipo preferido para
   texto largo. Agregar al final evita correr posiciones de los campos existentes.
5. **JS de reversión**: se saca el envío de `POBSERVACIONES` del bloque `PRJ_MEXICO` y se arma fuera
   de él, con `.trim()` y omitiendo el campo si queda vacío (convención: nunca `null` explícito). El
   código viejo se comenta con fecha, no se borra.
6. **UI**: en `ver_movimientos_fondos`, control nuevo tipo 6 (texto de solo lectura, igual que el
   resto de `*_RESULT`) `OBSERVACIONES_RESULT`, `RESPONSIVE: col-md-12`, `ORDEN` 14 (después de
   `btnVerPDF`), dentro de `CONTROL_FORM_100843955`. En `consultas_reversiones`, columna
   `OBSERVACIONES` visible en `grillita` con `POSICION` 12 / `ORDEN` 17 (después de "Sucursal"; la
   oculta `COD_MOVIMIENTO_FONDO` no cuenta visualmente).
7. **Script de columnas idempotente** (`EXECUTE BLOCK` + `EXECUTE STATEMENT`, consultando
   `RDB$RELATION_FIELDS`): en DESARROLLO no hace nada; queda para la base de Tepic, donde no se
   confirmó si las columnas existen. Va primero porque los SPs las referencian.

## Risks / Trade-offs

- [El webservice serializa mal un campo BLOB de salida] → verificar en la task de prueba que
  `getMovimientoFondosXCodigo` y `PROC_MOVIMIENTOS_REVERSION` devuelven el texto (no un objeto ni
  vacío); si fallara, cambiar a `VARCHAR(2000)` con `CAST` en el SP antes de seguir.
- [Base de Tepic sin dominio `T_TEXTO`] → el script 01 fallaría en el primer `ALTER`; es un dominio
  del producto, pero si falta se corre a mano con `BLOB SUB_TYPE TEXT`.
- [Reversiones anteriores sin observación] → quedan vacías en ambas consultas; es el comportamiento
  esperado (criterio de aceptación).
- [`no_usar_revertir_movimientos_fondos` recibe un campo más] → legado, `SELECT *`, riesgo bajo; no
  se toca.

## Migration Plan

1. Aplicar los scripts en orden (01 → 02 → los dos `PROC_GET`/`PROC_MOVIMIENTOS`) vía `jkmate-apply`.
2. Cambios de JS y estructura + compilación de los tres formularios.
3. Rollback: re-aplicar el DDL anterior de los tres SPs (`extract_ddl` antes de aplicar); las
   columnas nuevas, si el script 01 las creó, pueden quedar (sin uso).
