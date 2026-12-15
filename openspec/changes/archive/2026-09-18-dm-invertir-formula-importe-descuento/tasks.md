## 1. Escribir y aplicar el script de base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/generacion_servicios_sociales/pendientes/revertir-nombre-importe-descuento-formula-neta.sql`
      con 3 statements (ver `design.md` - Decisions, mismo patrón que el change anterior porque
      Firebird rechaza el rename directo mientras el procedure siga referenciando la columna
      vieja):
      1. `CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONFIG_USU (...)` transitorio: el cuerpo real
         actual (ver `extract_ddl`/`RDB$PROCEDURES` sobre el procedure real, no una copia vieja)
         SIN `IMPORTE_BASE` en la lista de columnas/valores del `UPDATE OR INSERT INTO
         CONFIG_CUOTA_PER_RENOVA(...)` — libera la dependencia sobre la columna.
      2. `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ALTER COLUMN IMPORTE_BASE TO IMPORTE_DESCUENTO;`
      3. `CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONFIG_USU (...)` final: variable local
         renombrada de `IMPORTE_BASE` a `IMPORTE_DESCUENTO`, y la línea `IMPORTE_BASE = :IMPORTE +
         :IMPORTE_BASE;` reemplazada por `IMPORTE_DESCUENTO = :IMPORTE - :IMPORTE_DESCUENTO;`
         (resta en vez de suma). La columna en el `UPDATE OR INSERT` vuelve a la lista con el
         nombre `IMPORTE_DESCUENTO` y el valor `:IMPORTE_DESCUENTO`.
      Verificar que el script quedó escrito releyendo el archivo.
- [x] 1.2 Mostrarle el contenido completo del script (tal como quedó escrito en ese momento) al
      desarrollador y pedir confirmación explícita para ejecutarlo — no asumir aprobación previa
      del change en general.
- [x] 1.3 Con la confirmación en mano, ejecutar el script vía `query_database` (o pedirle al
      desarrollador que lo corra manualmente si no es posible desde el agente) y verificar en
      frío contra `RDB$PROCEDURES.RDB$PROCEDURE_SOURCE` y `RDB$RELATION_FIELDS`/`RDB$FIELDS` de
      `CONFIG_CUOTA_PER_RENOVA`: el desarrollador ejecutó el script manualmente; confirmado — la
      columna es `IMPORTE_DESCUENTO` (`NUMERIC(18,2) DEFAULT 0`, ya no `IMPORTE_BASE`), y el
      procedure tiene el cuerpo final con la variable `IMPORTE_DESCUENTO` y la resta
      `:IMPORTE - :IMPORTE_DESCUENTO` (no la suma). Sin artefactos raros esta vez en el código
      fuente.
- [x] 1.4 Mover el script a
      `db-scripts/generacion_servicios_sociales/aplicados/20260918-revertir-nombre-importe-descuento-formula-neta.sql`
      recién después de 1.3 — hecho.

## 2. Testing

- [x] 2.1 Testing con `query_database` (verificación funcional directa, sin control de formulario
      involucrado ni salida visible en UI/reporte): ejecutar
      `EXECUTE PROCEDURE PROC_RENOVAR_CONFIG_USU(:COD_CONFIGURACION, :COD_USUARIO)` contra una
      configuración de prueba que tenga al menos una fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con
      `TIPO_DESCUENTO = 'Porcentaje'` y confirmar que `CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO`
      queda con el valor esperado (`CONFIG_CUOTAS_PERIODICAS.IMPORTE - SUM(descuentos)`). No se
      ejecutó en esta instancia — el desarrollador lo prueba en otro entorno de desarrollo.
- [x] 2.2 Repetir contra una configuración sin ninguna fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` y
      confirmar que `IMPORTE_DESCUENTO` queda igual a `CONFIG_CUOTAS_PERIODICAS.IMPORTE` (no en 0,
      no resta nada). Mismo testing en el otro entorno.
- [x] 2.3 No se actualiza ningún spec de `playwright/specs/` para este change: el spec existente de
      `generacion_servicios_sociales.spec.js` que clickea `btnRenovacion` solo verifica el mensaje
      mostrado, no el valor de `IMPORTE_DESCUENTO` en base — no hay nada observable por UI que este
      cambio modifique.
- [x] 2.4 Verificación manual: confirmar con el desarrollador (captura del resultado de las
      queries de 2.1/2.2, o descripción explícita) que los valores calculados de
      `IMPORTE_DESCUENTO` son los esperados para las mismas configuraciones de prueba. Confirmado
      explícitamente por el desarrollador ("confirmo que el testing manual también quedó bien")
      tras probarlo en el otro entorno de desarrollo.
