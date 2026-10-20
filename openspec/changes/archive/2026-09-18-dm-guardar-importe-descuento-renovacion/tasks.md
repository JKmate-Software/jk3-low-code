## 1. Escribir el script de base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/generacion_servicios_sociales/pendientes/alter-config-cuota-per-renova-importe-descuento.sql`
      con:
      - `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ADD IMPORTE_DESCUENTO NUMERIC(18,2) DEFAULT 0 NOT
        NULL;`
      - `CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONFIG_USU (...)`: el cuerpo actual (ver
        `dependencias/webservices/PROC_RENOVAR_CONFIG_USU.md` de este formulario) más el cálculo
        de `IMPORTE_DESCUENTO` descripto en `design.md` (`SELECT SUM(CASE WHEN
        D.TIPO_DESCUENTO = 'Porcentaje' THEN :IMPORTE * (D.DESCUENTO/100) ELSE D.DESCUENTO END)
        FROM DESCUENTOS_FIJOS_CUOTAS_PERIOD D WHERE D.COD_CONFIGURACION = :COD_CONFIGURACION`,
        con fallback a 0 si `NULL`), agregando `IMPORTE_DESCUENTO` a la lista de columnas/valores
        del `UPDATE OR INSERT INTO CONFIG_CUOTA_PER_RENOVA(...)` ya existente. Verificar que el
        script quedó escrito releyendo el archivo.
- [x] 1.2 Mostrarle el contenido completo del script (tal como quedó escrito en ese momento) al
      desarrollador y pedir confirmación explícita para ejecutarlo — no asumir aprobación previa
      del change en general.
- [x] 1.3 Con la confirmación en mano, ejecutar el script vía `query_database` (o pedirle al
      desarrollador que lo corra manualmente si no es posible desde el agente) y verificar:
      `extract_ddl` sobre `CONFIG_CUOTA_PER_RENOVA` muestra la columna `IMPORTE_DESCUENTO`, y sobre
      `PROC_RENOVAR_CONFIG_USU` muestra el cuerpo actualizado.
- [x] 1.4 Mover el script a
      `db-scripts/generacion_servicios_sociales/aplicados/AAAAMMDD-alter-config-cuota-per-renova-importe-descuento.sql`
      (prefijo de fecha del día de la ejecución confirmada) recién después de 1.3 — nunca antes.

## 2. Testing

- [x] 2.1 Testing con `query_database` (verificación funcional directa, ya que el cambio es
      enteramente de BD sin control de formulario involucrado): ejecutar
      `EXECUTE PROCEDURE PROC_RENOVAR_CONFIG_USU(:COD_CONFIGURACION, :COD_USUARIO)` contra una
      configuración de prueba que tenga al menos una fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con
      `TIPO_DESCUENTO = 'Porcentaje'` y confirmar que `CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO`
      queda con el valor esperado (`IMPORTE * DESCUENTO / 100`, sumado si hay más de una fila).
- [x] 2.2 Repetir contra una configuración sin ninguna fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` y
      confirmar que `IMPORTE_DESCUENTO` queda en 0 (no `NULL`).
- [x] 2.3 Verificación manual: confirmar con el desarrollador (captura del resultado de las
      queries de 2.1/2.2, o descripción explícita) que los valores calculados coinciden con lo que
      hoy muestra `txtDescuentosAplicados` en el formulario para las mismas configuraciones de
      prueba — no hay forma de automatizar esta comparación cruzada JS-vs-SQL con Playwright.
