## 1. Escribir y aplicar el script de base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/generacion_servicios_sociales/pendientes/rename-importe-descuento-a-importe-base.sql`
      con:
      - `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ALTER COLUMN IMPORTE_DESCUENTO TO IMPORTE_BASE;`
      - `CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONFIG_USU (...)`: el cuerpo actual (ver
        `extract_ddl` sobre el procedure real, no una copia vieja) con estos dos ajustes puntuales
        (ver `design.md` - Decisions), sin tocar nada más del cuerpo:
        - Renombrar la variable local `IMPORTE_DESCUENTO` a `IMPORTE_BASE` (mismo tipo
          `NUMERIC(18,2)`).
        - Después del `IF (:IMPORTE_BASE IS NULL) THEN IMPORTE_BASE = 0;` (el mismo `IF` que ya
          existe, solo con la variable renombrada), agregar `IMPORTE_BASE = :IMPORTE +
          :IMPORTE_BASE;` antes del `UPDATE OR INSERT INTO CONFIG_CUOTA_PER_RENOVA(...)`.
        - En la lista de columnas/valores del `UPDATE OR INSERT` ya existente, la columna sigue en
          la misma posición, solo cambia el nombre (`IMPORTE_BASE` en vez de `IMPORTE_DESCUENTO`)
          y el valor que lleva (`:IMPORTE_BASE`, que ya es el bruto tras el paso anterior).
      - Verificar que el script quedó escrito releyendo el archivo.
- [x] 1.2 Mostrarle el contenido completo del script (tal como quedó escrito en ese momento) al
      desarrollador y pedir confirmación explícita para ejecutarlo — no asumir aprobación previa
      del change en general.
- [x] 1.3 Con la confirmación en mano, ejecutar el script vía `query_database` (o pedirle al
      desarrollador que lo corra manualmente si no es posible desde el agente) y verificar:
      `extract_ddl` sobre `CONFIG_CUOTA_PER_RENOVA` muestra la columna `IMPORTE_BASE` (ya no
      `IMPORTE_DESCUENTO`), y sobre `PROC_RENOVAR_CONFIG_USU` muestra el cuerpo actualizado con la
      variable renombrada y la suma nueva. El desarrollador ejecutó el script manualmente con su
      propia herramienta; el primer intento devolvió el error esperado de dependencia de Firebird
      documentado en el propio script (motivo del reescalado a 3 pasos). Verificado en frío contra
      `RDB$PROCEDURES.RDB$PROCEDURE_SOURCE` (no solo `extract_ddl`, que en una primera lectura trajo
      un log de la herramienta del desarrollador pegado como comentario — una relectura directa
      contra la tabla de sistema confirmó que el código fuente real está limpio, sin ese texto):
      tabla y procedure quedaron exactamente como se esperaba.
- [x] 1.4 Mover el script a
      `db-scripts/generacion_servicios_sociales/aplicados/20260918-rename-importe-descuento-a-importe-base.sql`
      recién después de 1.3 — hecho.

## 2. Testing

- [x] 2.1 Testing con `query_database` (verificación funcional directa, ya que el cambio es
      enteramente de BD sin control de formulario involucrado ni salida visible en UI/reporte):
      ejecutar `EXECUTE PROCEDURE PROC_RENOVAR_CONFIG_USU(:COD_CONFIGURACION, :COD_USUARIO)`
      contra una configuración de prueba que tenga al menos una fila en
      `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con `TIPO_DESCUENTO = 'Porcentaje'` y confirmar que
      `CONFIG_CUOTA_PER_RENOVA.IMPORTE_BASE` queda con el valor esperado
      (`CONFIG_CUOTAS_PERIODICAS.IMPORTE + SUM(descuentos)`, no solo la suma de descuentos).
      No se ejecutó en esta instancia — el desarrollador lo probó en otro entorno de desarrollo y
      confirmó que el resultado fue el esperado.
- [x] 2.2 Repetir contra una configuración sin ninguna fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` y
      confirmar que `IMPORTE_BASE` queda igual a `CONFIG_CUOTAS_PERIODICAS.IMPORTE` (no en 0).
      Mismo testing en el otro entorno, confirmado por el desarrollador.
- [x] 2.3 No se actualiza ningún spec de `playwright/specs/` para este change: el spec existente de
      `generacion_servicios_sociales.spec.js` que clickea `btnRenovacion` solo verifica el mensaje
      mostrado, no el valor de `IMPORTE_BASE` en base — no hay nada observable por UI que este
      cambio modifique.
- [x] 2.4 Verificación manual: confirmar con el desarrollador (captura del resultado de las
      queries de 2.1/2.2, o descripción explícita) que los valores calculados de `IMPORTE_BASE`
      son los esperados para las mismas configuraciones de prueba. Confirmado explícitamente por
      el desarrollador ("confirmo que el testing manual sí quedó") tras probarlo en otro entorno de
      desarrollo.
