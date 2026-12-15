## 1. Base de datos

- [x] 1.1 Redactar el script `ALTER PROCEDURE PROC_GET_ASIENTOS_X_ANULAR` que agrega el parámetro
  de salida `MODULO VARCHAR(10)` (entre `TOTAL` y `RESULTADO`), aplicando la Decisión 1 (subselect
  correlacionado idéntico en las 3 ramas del `UNION`) y la Decisión 2 (extender los dos
  `SELECT FIRST 1` de la rama general con `MODULO`/`MODULO_AUX`) de `design.md`, sin tocar el resto
  de la lógica del procedure. Guardarlo en
  `db-scripts/anulacionasientos/pendientes/agregar-modulo-asientos-x-anular.sql` — no ejecutarlo
  contra la base.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  aplicarlo. `query_database` está limitado a SOLO LECTURA (no admite DDL), así que el ALTER lo
  corre el desarrollador manualmente; recién cuando confirme que lo aplicó, mover el archivo a
  `db-scripts/anulacionasientos/aplicados/AAAAMMDD-agregar-modulo-asientos-x-anular.sql` (fecha real
  de aplicación). Confirmado y aplicado por el desarrollador el 2026-09-17 (tras 2 reintentos por
  lock conflict — "Object PROCEDURE PROC_GET_ASIENTOS_X_ANULAR is in use" — resuelto en el tercer
  intento). Archivo movido a
  `db-scripts/anulacionasientos/aplicados/20260917-agregar-modulo-asientos-x-anular.sql`.
- [x] 1.3 Tras la confirmación, verificar con `extract_ddl(type: "procedure", name:
  "PROC_GET_ASIENTOS_X_ANULAR")` que el `RETURNS` quedó con `MODULO VARCHAR(10)` en la posición
  esperada y que el resto de la firma (parámetros de entrada, columnas existentes) no cambió.
  Verificado: `RETURNS` incluye `MODULO VARCHAR(10)` entre `TOTAL` y `RESULTADO`, parámetros de
  entrada sin cambios, cuerpo con la lógica de las Decisiones 1 y 2 de `design.md` aplicada
  correctamente en las 2 ramas.

## 2. Estructura del formulario (grilla)

- [x] 2.1 Tomar el formulario `1000810197` (`abm/anulacionasientos`) en modo edición (hoy está en
  modo inspección/solo lectura) antes de modificar su estructura. Verificado: el formulario ya
  estaba tomado por un desarrollador (no en modo inspección) — `liberar_inspeccion_formulario`
  devolvió "El formulario esta tomado por un desarrollador, no en modo inspeccion", confirmando que
  ya está en modo edición.
- [x] 2.2 Agregar la columna `MODULO` a la grilla `gridasientos` (control `100081467`) con la tool
  MCP `agregar_columna_grilla`, con `DATASET: "MODULO"` y posicionada inmediatamente después de la
  columna `NRO_COMPROBANTE` (`Comprob.`). Verificar en la respuesta de la tool que la columna quedó
  creada con ese `DATASET`. Nota: la propiedad real del sistema es `CAMPO` (no `DATASET`, que era
  una forma coloquial de referirse a ella en la planificación) — se usó `CAMPO: "MODULO"` vía
  `modificar_columna_grilla`. Columna creada con `ordenColumna: 7`, `POSICION: 5` (después de
  `NRO_COMPROBANTE`, `POSICION: 4`); se recorrieron `DEBE` (ordenColumna 4) a `POSICION: 6` y
  `HABER` (ordenColumna 6) a `POSICION: 7` para no compartir posición con la columna nueva.
  Bloqueada inicialmente por un bug de plataforma (overflow numérico en
  `PROC_INS_COLUMNA_GRILLA` por el generador `GEN_DET_PROCESO_SISTEMA_CONTROL` fuera de rango);
  resuelto con un reset del generador confirmado y aplicado por el desarrollador.
- [x] 2.3 Ejecutar `compilar_y_previsualizar` sobre el formulario `1000810197` y esperar la
  respuesta con `exitoso: true` antes de continuar. Respuesta: `compiladoExitosamente: true`.
- [x] 2.4 Releer `form.json` y `form.html` en frío (búsqueda puntual del `ID` de la columna nueva,
  no `obtener_estado_formulario`) y confirmar que la columna `MODULO` aparece en `form.json` con el
  `DATASET` correcto y se renderiza como columna de la tabla en `form.html`. Confirmado en
  `form.json` (`CAMPO: "MODULO"`, `ID: "CONTROL_GRID_100081467_7"`, `POSICION: 5`, `ORDEN: 7`,
  entre `NRO_COMPROBANTE` y `DEBE`) y en `form.html` (columna "Modulo" presente). Verificación
  visual adicional del desarrollador: la columna aparece correctamente en la posición esperada,
  vacía (esperado — el procedure de la tarea 1 todavía no devuelve el campo).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/anulacionasientos.spec.js` con un caso que cargue
  `abm/anulacionasientos`, dispare la búsqueda de asientos sin número de comprobante
  (`BACTUALIZAR_CLICK`) y verifique que la grilla `gridasientos` incluye la columna `Modulo`
  visible después de `Comprob.`. Implementado y verificado contra DESARROLLO (asiento real
  CODIGO 1421, ejercicio 2019): columna `MODULO` confirmada por `data-CAMPO` del `thead`, en la
  posición inmediatamente después de `NRO_COMPROBANTE` y antes de `DEBE`.
- [x] 3.2 Agregar un caso que, para un asiento de datos de prueba conocido originado en un
  movimiento de fondos, verifique que la celda `Modulo` de esa fila muestra el valor esperado
  (ej. `MOD_FONDOS`), y para un asiento manual (sin origen en ninguna de las dos tablas) verifique
  que la celda queda vacía. Implementado con datos reales de DESARROLLO: asiento CODIGO 1421
  (`MOD_VENTAS`, vía `MOVIMIENTOS_FONDOS`) y asiento CODIGO 1 ("Apertura - EJERCICIO 2019", sin
  registro en `MOVIMIENTOS_FONDOS` ni `ASIENTOS_MODULOS`, celda vacía). Verificado en corrida real.
- [x] 3.3 Agregar un caso que dispare la búsqueda con un número de comprobante que tenga asientos
  en más de una fuente (fondos/comprobantes de proveedores/comprobantes por talonario) y verifique
  que la cantidad de filas devueltas es la misma que antes del cambio (sin duplicados introducidos
  por la columna nueva). Nota: no existen en DESARROLLO datos donde el MISMO asiento tenga
  registros simultáneos en `MOVIMIENTOS_FONDOS` y `ASIENTOS_MODULOS` (verificado por consulta),
  así que se usó en su lugar un caso real equivalente que ejercita la misma protección de la
  Decisión 1 de `design.md`: el asiento CODIGO 1421 (COD_ASIENTO_CONTABLE 6540) tiene 2 filas
  físicas en `MOVIMIENTOS_FONDOS` para el mismo comprobante/total (mismo `MODULO` en ambas), que
  ya se deduplicaban a 1 fila antes de este cambio — el test confirma que la columna `MODULO`
  nueva no rompe esa deduplicación (`toHaveCount(1)`). Verificado en corrida real contra
  DESARROLLO.

## 4. Verificación manual

- [x] 4.1 Con el script de la tarea 1 ya aplicado en el ambiente de pruebas, ejecutar manualmente el
  caso borde del criterio de aceptación (asiento con registro en `MOVIMIENTOS_FONDOS` pero con
  `NRO_COMPROBANTE` `NULL` en ese registro) y confirmar con el desarrollador (captura de pantalla o
  descripción explícita de la fila observada) que la columna `Modulo` muestra el módulo de fondos y
  no el de `ASIENTOS_MODULOS`. Confirmado por el desarrollador con captura: asiento CODIGO 1382
  ("COBRO FAC CTDO-Fondos", ejercicio 2015), `Nro comprobante` vacío (NULL en
  `MOVIMIENTOS_FONDOS`), `Modulo` muestra `MOD_VENTAS` correctamente.
- [x] 4.2 Confirmar con el desarrollador que la anulación de un lote de asientos seleccionados desde
  la grilla (con la columna `Modulo` ya visible) sigue funcionando igual que antes del cambio.
  Confirmado por el desarrollador: seleccionó 3 filas (ejercicio 2015, códigos 1-3) y presionó
  "Anular" — el flujo llegó a la validación de negocio preexistente "El ejercicio no está activo"
  (`PROC_ANULAR_ASIENTOS_JK3`, no tocada por este change), igual que se esperaría sin la columna
  `Modulo`. No se forzó una anulación real exitosa (destructiva sobre datos reales) — el
  desarrollador aceptó esta verificación como suficiente.
