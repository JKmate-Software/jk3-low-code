## 1. Línea de base: capturar el "antes"

- [x] 1.1 Identificar una segunda cuenta de prueba con `CUENTAS_FONDOS.COD_CUENTA_FONDO` no nulo (la cuenta 200 lo tiene en `NULL` y por eso no ejercita los bloques 2 y 3 de `PROC_LIBRO_BANCOS`). Dejar anotado su `COD_CUENTA` y el usuario a usar.
- [x] 1.2 Guardar el DDL actual de `PROC_GET_LIBROBANCOS` y `PROC_LIBRO_BANCOS` como script de rollback en `db-scripts/LibroBanco/pendientes/rollback-libro-banco-performance.sql`.
- [x] 1.3 Capturar el dataset completo de `PROC_GET_LIBROBANCOS` para los dos juegos de parámetros (cuenta 200 / 2026-09-01 a 2026-09-22 / tipo 1, y la cuenta 11334 / 2025-08-01 a 2026-01-31 / tipo 1). Volcado a archivo con `isql`, no a tablas temporales: crear una tabla es DDL contra la base y `CLAUDE.md` - "Seguridad de datos" no lo permite sin confirmación. La comparación columna por columna se hace después sobre esos archivos.
- [x] 1.4 Registrar los tiempos de base con `analyze-query-performance` para los tres casos del Context de `design.md`: el rango de 22 días, el rango de un solo día, y `PROC_LIBRO_BANCOS` suelto.
- [ ] 1.5 Emitir el reporte `CR_LibroBanco` con los mismos parámetros y guardar la salida para comparar después.

## 2. Saldo inicial sin recorrer el procedure (Decisión 1)

- [x] 2.1 Escribir la agregación set-based del saldo inicial sobre `MOVIMIENTOS_FONDOS` / `DET_MOVIMIENTOS_FONDOS`, replicando exactamente los filtros del bloque 1 de `PROC_LIBRO_BANCOS`: `DMF.COD_CUENTA = :COD_CUENTA_ENTRA`, `TT.TIPO_COMPROBANTE <> 'Transferencia de fondos'`, `TT.TIPO_COMPROBANTE <> 'Reversión de fondos'` y `MF.COD_MOVIMIENTO_REVERTIDO IS NULL`.
- [x] 2.2 Extender esa agregación para cubrir los bloques 2 y 3 (los que dependen de `COD_CUENTA_CHEQUES`), que solo aplican cuando la cuenta consultada tiene `COD_CUENTA_FONDO` no nulo.
- [x] 2.3 Usar el corte `MF.FECHA < :FECHA_DESDE_ENTRA` (exclusivo), corrigiendo el solapamiento que hoy cuenta los movimientos del primer día en el saldo inicial y otra vez en el detalle (`design.md` - Decisión 1, revisión 2026-09-22). Verificar contra la cuenta 200 que las 11 filas del 2026-09-01 ya **no** entran en el saldo inicial y aparecen solo en el detalle.
- [x] 2.4 Validar que el `SALDOINICIAL` así calculado da -20.793.049,51 para la cuenta 200 con corte 2026-09-01 (872,82 por debajo del valor actual, diferencia aceptada por el desarrollador el 2026-09-22), y dejar registrado el valor equivalente para la cuenta 11334.

## 3. Acotar el detalle por fecha (Decisión 2)

- [x] 3.1 Agregar a `PROC_LIBRO_BANCOS` los parámetros de entrada nullables `FECHA_DESDE_INGRESO` / `FECHA_HASTA_INGRESO`. **No** hace falta `SALDO_INICIAL_INGRESO`: por `design.md` - Decisión 4 el acumulado se hace en `PROC_GET_LIBROBANCOS` después del `ORDER BY`, así que la columna `SALDO` de `PROC_LIBRO_BANCOS` queda ignorada por el wrapper y su `saldo = 0` inicial se deja como está.
- [x] 3.2 Aplicar el acotamiento de fecha en el `WHERE` del bloque 1 con un predicado que cubra los dos orígenes posibles de la columna `FECHA` de salida: `MF.FECHA` dentro del rango **OR** existencia de un cheque asociado al movimiento con `FECHA_COBRO` dentro del rango. No filtrar solo por `MF.FECHA`: hay 188 filas (de 78.158 en la cuenta 200) donde la `FECHA` emitida difiere de `FECHA_MOV`, con desvíos de hasta 3.080 días.
- [x] 3.3 Aplicar el mismo acotamiento a los bloques 2 y 3 de `PROC_LIBRO_BANCOS`, teniendo en cuenta que ahí la `FECHA` sale de `CHEQUES.FECHA_COBRO`.
- [x] 3.4 Ajustar `PROC_GET_LIBROBANCOS` para que pase las fechas a `PROC_LIBRO_BANCOS`, eliminar el `FOR SELECT SUM(...)` que hoy dispara la segunda invocación completa, y acumular `SALDO = :SALDO + COALESCE(:DEBE,0) - COALESCE(:HABER,0)` dentro del `DO` del `FOR` del detalle, arrancando en `:SALDOINICIAL` (`design.md` - Decisión 4). Mantener el `WHERE P.FECHA BETWEEN ...` externo como red de seguridad: con el filtro empujado adentro ya no descarta casi nada, pero garantiza el recorte exacto si algún caso se escapa del predicado de 3.2.
- [x] 3.7 Aplicar el mismo tratamiento a las dos ramas del `IF (:TIPO_CONCEPTO_ENTRA = 1)`, que son idénticas salvo el literal `CONCEP_MOVI`.
- [x] 3.5 Verificar que la firma pública de `PROC_GET_LIBROBANCOS` no cambió: mismos 5 parámetros de entrada y mismas 31 columnas de salida, en el mismo orden.
- [x] 3.6 Medir el `SELECT` base del bloque 1 ya acotado con `analyze-query-performance`. Si el `OR` del predicado de 3.2 degrada el plan a natural scan, reformularlo como `UNION ALL` de las dos condiciones con `DISTINCT` sobre `COD_MOVIMIENTO_FONDO`, según `design.md` - Risks.

## 4. Script de base de datos

- [x] 4.1 Escribir el script con el `CREATE OR ALTER PROCEDURE` de ambos procedures en `db-scripts/LibroBanco/pendientes/alterar-proc-libro-bancos-acotar-por-fecha.sql`. **No ejecutarlo contra la base**: queda pendiente de confirmación explícita del desarrollador (`db-scripts/README.md`).
- [ ] 4.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de cualquier ejecución. Si el agente puede ejecutarlo, lo hace recién tras esa confirmación; si no, se lo pide al desarrollador y espera que avise que lo aplicó.
- [ ] 4.3 Una vez aplicado y confirmado, mover el archivo a `db-scripts/LibroBanco/aplicados/` con prefijo de fecha (`AAAAMMDD-alterar-proc-libro-bancos-acotar-por-fecha.sql`).
- [x] 4.4 No se requiere ningún índice nuevo: `FK_CHEQUES_MOVIMIENTOS2`, `FK_DET_MOVIMIENTOS_FONDOS2`, `PK_MOVIMIENTOS_FONDOS` e `IDX_MOVIMIENTOS_FONDOS_FECHA` ya existen. Confirmar que sigue siendo así después de medir en 3.6; si hiciera falta uno, va como script aparte en `pendientes/` con el mismo protocolo.

## 5. Verificación de equivalencia del dataset

- [ ] 5.1 Capturar el dataset "después" a archivo para los mismos dos juegos de parámetros de 1.3, con el mismo procedimiento.
- [ ] 5.2 Comparar "antes" contra "después" columna por columna sobre las **29** columnas distintas de `SALDO` y `SALDOINICIAL`, no solo la cantidad de filas, con foco en `FECHA`, `FECHA_MOV`, `SALDO_MOV`, `DEBE` y `HABER`. La comparación debe dar diferencia vacía en los dos sentidos.
- [ ] 5.6 Verificar aparte las dos columnas que cambian a propósito (`design.md` - Decisión 4): que `SALDO` de cada fila sea el de la anterior más `DEBE - HABER`, que el de la primera sea `SALDOINICIAL + DEBE - HABER`, y que `SALDOINICIAL` coincida con el valor validado en 2.4.
- [ ] 5.3 Verificar que el orden de las filas se mantiene, no solo su contenido.
- [ ] 5.4 Hacer la comparación en una ventana sin operación concurrente, o dejar constancia de las altas ocurridas entre ambas capturas: ya se observó que dos conteos del mismo rango con minutos de diferencia dieron 124 y 125 filas.
- [ ] 5.5 Emitir `CR_LibroBanco` con los parámetros de 1.5 y comparar contra la salida guardada.

## 6. Verificación de rendimiento

- [ ] 6.1 Medir `PROC_GET_LIBROBANCOS(200, 1000040, '2026-09-01', '2026-09-22', 1)` y confirmar que responde por debajo de 1 segundo.
- [ ] 6.2 Medir el mismo juego con rango de un solo día (`2026-09-22` a `2026-09-22`) y confirmar que responde más rápido que el rango de 22 días — hoy tarda lo mismo o más.
- [ ] 6.3 Medir sobre la cuenta de prueba con `COD_CUENTA_FONDO` no nulo, que ejercita los bloques 2 y 3, y confirmar que también escala con el rango.
- [ ] 6.4 Confirmar que `PROC_LIBRO_BANCOS` se recorre una sola vez por invocación de `PROC_GET_LIBROBANCOS`.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Actualizar `playwright/specs/librobanco.spec.js` con un caso que abra el formulario, seleccione la cuenta bancaria de prueba, cargue un rango de fechas acotado, dispare la consulta y verifique que la grilla `GRID_LIBRO_BANCO` se llena dentro de un timeout acorde al objetivo de rendimiento (en vez del timeout holgado que hoy tolera los 26 s).
- [x] 7.2 Agregar al mismo spec la verificación de que el control `txtsaldoinicial` queda con el saldo inicial devuelto por el webservice y no en `0`.
- [ ] 7.3 Ejecutar el spec contra la instancia local y dejar constancia del resultado. Recordar: nunca correr `npm install` dentro de `playwright/` (ver `playwright/README.md`).

## 8. Verificación manual

- [ ] 8.1 Confirmación del desarrollador de que el formulario `abm/LibroBanco` responde con una demora perceptiblemente menor sobre una cuenta con histórico largo, preferentemente con captura. Es lo único que Playwright no cubre del todo: la percepción de la mejora sobre datos reales de producción, con volúmenes que la instancia local puede no reproducir.
