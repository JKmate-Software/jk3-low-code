## 1. Base de datos (DESARROLLO)

- [x] 1.1 Extraer el estado actual antes de cambiar nada:
  - DDL vigente de `PROC_INS_MANT_CRIPTAS_MASIVO` (v4), con `extract_ddl` de `jk3-DESARROLLO`,
    envuelto en `SET TERM`, a `db-scripts/mantenimiento_criptas/rollback/PROC_INS_MANT_CRIPTAS_MASIVO-v5-rollback.sql`;
  - DDL vigente de `PRV_GET_CRIPTA_INI_MANT` (v2), igual, a
    `db-scripts/mantenimiento_criptas/rollback/PRV_GET_CRIPTA_INI_MANT-v3-rollback.sql`;
  - resultado del paso 1 (control previo) de `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`, como un
    `UPDATE ... SET USAR_PRECIOS_CATEGORIA = 0 WHERE COD_CONFIGURACION IN (...)` con esos códigos,
    a `db-scripts/mantenimiento_criptas/rollback/UPD_USAR_PRECIOS_CAT_MANT_MASIVO-rollback.sql`.

  Si el DDL extraído difiere de `aplicados/20261013-PROC_INS_MANT_CRIPTAS_MASIVO-v4.sql` o de
  `aplicados/20261001-PRV_GET_CRIPTA_INI_MANT-v2.sql` en algo más que espacios y comentarios,
  frenar y avisar: los pendientes parten de esas versiones.
- [x] 1.2 Aplicar `db-scripts/mantenimiento_criptas/pendientes/PRV_GET_CRIPTA_INI_MANT-v3.sql`
  (solo textos de `MOTIVO`, misma firma).
- [x] 1.3 Aplicar `db-scripts/mantenimiento_criptas/pendientes/PROC_INS_MANT_CRIPTAS_MASIVO-v5.sql`
  (`USAR_PRECIOS_CATEGORIA = 1`, misma firma).
- [x] 1.4 Aplicar `db-scripts/mantenimiento_criptas/pendientes/UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`:
  control previo, `UPDATE` y control posterior, que tiene que devolver 0 filas.

## 2. Formulario `abm/mantenimiento_criptas` (111741704)

- [x] 2.1 `modificar_control` de `PANEL_CRIPTAS`: `TITULO` = "Criptas y nichos a iniciar" (solo esa
  propiedad).
- [x] 2.2 `modificar_control` de `GRILLA_CRIPTAS`: `TITULO` = "Criptas y nichos" (solo esa
  propiedad; no tocar las de dataset).
- [x] 2.3 Editar `eventos/111741704-FORM_SCRIPTS.js`, solo textos y escribiendo el archivo completo:
  - "Es necesario buscar las criptas antes de aplicar el primer cargo." → "...las criptas o nichos...";
  - "No hay criptas construidas sin mantenimiento iniciado para los filtros indicados." → "No hay
    criptas o nichos construidos sin mantenimiento iniciado para los filtros indicados.";
  - "El primer cargo de la cripta " → "El primer cargo de la cripta o nicho ";
  - "Es necesario buscar las criptas antes de generar el mantenimiento." → "...las criptas o nichos...";
  - "Es necesario seleccionar al menos una cripta." → "...al menos una cripta o nicho.";
  - "Se va a iniciar el mantenimiento de N cripta(s)." → "...de N cripta(s) o nicho(s).".

  Releer el archivo en frío contra el original: solo cambian esas cadenas.
- [x] 2.4 `compilar_y_previsualizar` y, con `exitoso: true`, verificar en `form.json` los `TITULO`
  de `PANEL_CRIPTAS` y `GRILLA_CRIPTAS` y en `form.html` los textos nuevos de `FORM_SCRIPTS`.
  (2026-11-26: compilado OK. `form.json` tiene los dos `TITULO` nuevos. `form.html` no incluye el JS
  de los eventos, así que los 6 textos se verificaron en el evento releído después de compilar: 375
  líneas, igual que antes.)

## 3. Verificación

- [x] 3.1 En DESARROLLO, invocar `PROC_INS_MANT_CRIPTAS_MASIVO` dentro de una transacción que
  después se revierte, con una línea válida. Comprobar que la configuración queda con
  `USAR_PRECIOS_CATEGORIA = 1` y el resto como en la v4 (`FECHA_INICIO`, `IMPORTE`,
  `PRIMER_CUOTA`, cuota 1, `CONFIG_CUOTAS_PER_FECHAIMPORTE`). Si DESARROLLO no tiene un caso
  válido (en el primer change, solo 1 parcela con obra finalizada tenía contrato), dejarlo
  anotado para la prueba en Tepic.
  (2026-11-26: PENDIENTE PARA TEPIC. En DESARROLLO no hay un caso que se pueda generar: la plantilla
  anual 444 da `PRECIO_ANUAL = 0`, sin precio en su lista, y la prueba necesita escribir y revertir,
  cosa que `query_database` no permite. Verificado por fuente: la v5 aplicada tiene
  `1 /* USAR_PRECIOS_CATEGORIA */` y ya no tiene el 0.)
  (2026-11-26: el desarrollador corrió los scripts en la copia local JardinesTepic (127.0.0.1). El
  control previo dio 0 filas y no se generó ningún alta de prueba. Faltan la prueba del alta y la
  corrida en Tepic producción, donde `tepic-or-test` tenía 2 configuraciones a corregir.)
  (2026-11-26: PROBADO por el desarrollador en la copia local JardinesTepic, con el formulario
  viejo de Tepic, que llama al mismo webservice. Se generó un alta de una línea (contrato 134591),
  resumen "Procesadas: 1, Excluidas: 0". Configuración 130874: `USAR_PRECIOS_CATEGORIA = 1`,
  `FECHA_INICIO` 01/01/2023, `IMPORTE` 1575 = cuota 1 de 1575, `PRIMER_CUOTA` 01/01/2024 y
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` (01/01/2024, 1575). Se usó una fecha de 2023 porque en esa copia
  la lista 3 vence el 31/12/2023.)
- [x] 3.2 `SELECT * FROM PRV_GET_CRIPTA_INI_MANT(<plantilla>, <fecha>, <parcela sin obra finalizada>, NULL)`
  devuelve el motivo "La cripta o nicho no tiene la obra finalizada.".
  (2026-11-26: OK. Además, con la plantilla anual 444 da `PLANTILLA_VALIDA = 1`, así que el literal
  'Año' quedó bien.)
- [x] 3.3 Smoke de Playwright del formulario (`playwright/specs/_smoke.spec.js`): abre y sus
  controles responden.

## 5. Búsqueda en Tepic (agregado el 2026-12-01, aprobado por Andres Pelaez)

- [x] 5.1 Respaldo de la v4 vigente de `PROC_LIST_CRIPTAS_INI_MANT` en
  `db-scripts/mantenimiento_criptas/rollback/PROC_LIST_CRIPTAS_INI_MANT-v5-rollback.sql`.
- [x] 5.2 Aplicar `db-scripts/mantenimiento_criptas/pendientes/PROC_LIST_CRIPTAS_INI_MANT-v5.sql` en
  DESARROLLO.
  (2026-12-02: aplicado por el agente con `firebird-desarrollo`, con el parámetro `change`.
  Verificado: "Ultima modificacion: 2026-12-01", sin el filtro de fechas de construcción.)
- [x] 5.3 En Tepic, a mano: aplicar la v5 y buscar desde la pantalla JORDAN, MODULO I y sin manzana,
  con plantilla Mantenimiento, fecha 01/06/2023 y sin números. Tiene que aparecer la grilla, sin
  generar. Si falla, volver a la v4 con el respaldo.
  (2026-12-02: en tepic-test (`JARDINESTEPICTEST.FDB`) el desarrollador corrió INS v5, LIST v5 y
  PRV v3; la base tenía la PRV v1. Verificado con `firebird-clientes`, en solo lectura. Los 12 casos
  por pantalla dieron OK: JORDAN con 386 filas, rango B-12, exclusiones A-6 (con mantenimiento) y
  ALAMO C-37 (contrato cancelado), nichos MODULO I y II, lista vencida con 2026, aplicar en serie,
  "Sin primer cargo" y generación de B-12. Configuración 130874: `USAR_PRECIOS_CATEGORIA = 1`,
  inicio 01/06/2023, importe 919, `PRIMER_CUOTA` 01/01/2024, historial (01/01/2024, 1575), cuota 1
  de 919 sin comprobante, 1 artículo y 1 aviso. Queda como dato de prueba en tepic-test.)
  (2026-12-02: PRODUCCIÓN (`JardinesTepic.fdb`, web JK3PROD, confirmado por Andres Pelaez). Están
  los tres SP: INS v5, LIST v5 y PRV v3. Andres recicló el IIS de JK3PROD, y la búsqueda por
  pantalla (JORDAN, 01/06/2023) devuelve 390 entradas con B-12, igual que el SP directo. No se
  generó nada en producción. Pendiente del cliente, fuera del change: la lista de precios 3 vence
  el 31/12/2023 y con fechas actuales la plantilla se rechaza. La configura el cliente, según
  Andres.)
- [x] 5.4 Si la búsqueda sin números de ubicación sigue sin traer nada, evaluar el mismo tratamiento
  para `P_UBIC_NRO_*`.
  (2026-12-02: no hizo falta. Con la v5 la búsqueda sin números trae datos en tepic-test, así que
  los números omitidos no se convierten en 0.)

## 4. Tepic (manual, fuera de `db-scripts/`)

- [x] 4.1 Informar al desarrollador el orden para correrlo a mano en Tepic, sin mover nada a
  `aplicados/`:
  1. respaldo del control previo de `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`;
  2. `PRV_GET_CRIPTA_INI_MANT-v3.sql`;
  3. `PROC_INS_MANT_CRIPTAS_MASIVO-v5.sql`;
  4. `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`.

  El paso del formulario se pasa a Tepic por el circuito habitual de formularios.
