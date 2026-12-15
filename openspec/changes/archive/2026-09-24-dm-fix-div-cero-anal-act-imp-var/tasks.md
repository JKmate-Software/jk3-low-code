## 1. Script de BD (pendiente de confirmación)

- [x] 1.1 Obtener el DDL vigente de `PROC_GET_ANAL_ACT_IMP_VAR` con `extract_ddl` (lectura fresca, no la
      copia usada en la exploración) y confirmar que la fórmula de `PORC_VARIACION_GRAL` sigue igual
      en ambas ramas del `IF (:TIPO_DESCUENTO = 'Importe')`. Verificación: el DDL leído coincide con el
      descrito en `design.md` (Context); si difiere, parar y avisar al desarrollador.
- [x] 1.2 Escribir el script en
      `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/fix_div_cero_anal_act_imp_var.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_ANAL_ACT_IMP_VAR` que:
      - mantenga la firma idéntica (mismos parámetros de entrada y columnas `RETURNS`, mismos tipos;
        no agregar `RESULTADO`/`MENSAJE_ERROR`);
      - deje en cada rama del `IF` solo el cálculo de `IMPORTE_DESCUENTO`, `IMPORTE_DESCUENTO_NUEVO`,
        `IMPORTE_CON_DESC` e `IMPORTE_NUEVO_DESC`;
      - calcule `PORC_VARIACION_GRAL` una sola vez después del `IF`: si `IMPORTE_CON_DESC = 0` →
        `0` / `1000` / `-1000` según `IMPORTE_NUEVO_DESC` sea `= 0` / `> 0` / `< 0`; si no, la fórmula
        actual `(IMPORTE_NUEVO_DESC / IMPORTE_CON_DESC - 1) * 100`;
      - agregue/actualice el comentario de encabezado (`Nombre` / `Descripción` / `Última modificación`);
      - incluya al final, comentado, el DDL original obtenido en 1.1 como rollback.
      Verificación: releer el archivo y confirmar que no queda ninguna otra división por
      `IMPORTE_CON_DESC` fuera de la protección.
- [x] 1.3 Presentar el script al desarrollador y **esperar su confirmación explícita** antes de
      aplicarlo en DESARROLLO. No ejecutarlo sin esa confirmación. Tras aplicarlo (por el agente o
      manualmente por el desarrollador, según corresponda), mover el archivo a
      `db-scripts/actualizacionImporteSolicitudesPlanes/aplicados/AAAAMMDD-fix_div_cero_anal_act_imp_var.sql`.
      Verificación: `extract_ddl` de `PROC_GET_ANAL_ACT_IMP_VAR` devuelve la versión nueva.

## 2. Verificación de lógica en BD

- [x] 2.1 Con `query_database` (solo `SELECT`), buscar en DESARROLLO al menos una `COD_CONFIGURACION` real
      que haga `IMPORTE_CON_DESC = 0` (importe 0 sin descuento vigente, descuento del 100%, o descuento
      `'Importe'` igual al importe) para usarla en el testing. Si no existe ninguna, anotarlo y
      depender de la verificación manual del punto 4.
      **Relevado (2026-09-24)**: `CONFIG_CUOTAS_PERIODICAS.IMPORTE = 0` y sin filas en
      `DESCUENTOS_FIJOS_CUOTAS_PERIOD` (entran por la rama porcentual con `DESCUENTO = 0`):
      `COD_CONFIGURACION` 5043823, 3814074, 4228480, 4228479, 4228468. No hay descuentos vigentes del
      100% ni de tipo `'Importe'` >= importe. Queda por confirmar en 2.2 que el proceso de carga deja
      `SUM(T.IMPORTE) = 0` para alguna de ellas en `TEMP_VARIABLES_SERV_SOC`.
- ~~2.2~~ **Omitida por decisión del desarrollador (2026-09-24)** — sin sesión cargada en
      `TEMP_VARIABLES_SERV_SOC` para probar; se cubre con la verificación en el cliente (4.1).
      Original: Con `query_database`, ejecutar `SELECT` sobre `PROC_GET_ANAL_ACT_IMP_VAR` con una `SESION`
      que el proceso de carga haya dejado en `TEMP_VARIABLES_SERV_SOC` (generada desde el formulario)
      e incluya la configuración de 2.1. Verificación: la consulta no falla y esa fila devuelve
      `PORC_VARIACION_GRAL` = `0`, `1000` o `-1000` según el spec; las demás filas mantienen la
      fórmula normal.

## 3. Testing automatizado (Playwright)

- ~~3.1~~ **Omitida por decisión del desarrollador (2026-09-24)** — se deja solo la verificación
      en el cliente (4.1). Original: En `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`, agregar un caso que presione
      `btnAnalisis` con un rango `DESDE_CONFIG`..`HASTA_CONFIG` que incluya la configuración relevada en
      2.1 junto con configuraciones normales, y verifique que `GRILLA_ANALISIS` se llena sin mostrar
      error y que la columna `PORC_VARIACION_GRAL` de esa fila muestra el valor convencional esperado.
      Si en 2.1 no se encontró un caso real, dejar el test documentado como pendiente de datos.

## 4. Verificación manual (entorno del cliente)

- [x] 4.1 Una vez desplegado el script en el cliente, el desarrollador repite el análisis que hoy da
      error de división por cero (mismo rango y fecha de aniversario) y confirma, con captura o
      descripción explícita, que `modalAnalisis` muestra la grilla completa sin error. Requiere su
      confirmación explícita; no se marca completa sin ella.
      **Confirmado por el desarrollador (2026-09-24)**: verificado en el cliente, "funciona perfecto".
