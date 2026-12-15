## 1. Base de datos — COBERTURA

- [x] 1.1 Aplicar `ALTER TABLE COBERTURA ADD COD_MONEDA` (+ FK a `MONEDAS`). Script completo en
      `db-scripts/coberturas_servicio/pendientes/alter-cobertura-moneda.sql`. Aditivo, sin rollback
      (ver encabezado del script).
      **Aplicado** en `db-scripts/coberturas_servicio/aplicados/20261103-alter-cobertura-moneda.sql`.

## 2. Base de datos — servicio de sepelio (funeraria_cob_paq)

- [x] 2.1 Aplicar `ALTER TABLE SERVICIO_SEPELIO_ENTIDADES ADD COD_MONEDA, COTIZACION` (+ FK a
      `MONEDAS`). Script completo en
      `db-scripts/funeraria_cob_paq/pendientes/alter-servicio-sepelio-entidades-moneda.sql`. Aditivo,
      sin rollback.
      **Aplicado** en
      `db-scripts/funeraria_cob_paq/aplicados/20261103-alter-servicio-sepelio-entidades-moneda.sql`.
- [x] 2.2 Modificar `PROC_INSERT_COBERTURA_X_CODIGO`: tras `SELECT SUM(A.MONTO)`, resolver
      `COBERTURA.COD_MONEDA` y, si no es `NULL` ni es la moneda corriente, pesificar con
      `PROC_COTIZAR_MONEDA` antes de insertar en `MONTO_CUBRE`, con `ROUND` condicionado por
      `TABLA_PRECOMPILADORES` (`PRJ_VALLE_UNIDOS`, `PRJ_IVAN_MARTINEZ`), y guardar
      `COD_MONEDA`/`COTIZACION` en la fila nueva. Script completo en
      `db-scripts/funeraria_cob_paq/pendientes/proc-insert-cobertura-x-codigo-pesificar.sql`; estado
      previo en
      `db-scripts/funeraria_cob_paq/rollback/proc-insert-cobertura-x-codigo-pesificar-rollback.sql`.
      Requiere 1.1 y 2.1 ya aplicados (referencia columnas nuevas).
      **Aplicado** en
      `db-scripts/funeraria_cob_paq/aplicados/20261103-proc-insert-cobertura-x-codigo-pesificar.sql`;
      estado previo en
      `db-scripts/funeraria_cob_paq/rollback/20261103-proc-insert-cobertura-x-codigo-pesificar-rollback.sql`.

## 3. Base de datos — llamadas (llamada_cob_paq)

- [x] 3.1 Aplicar `ALTER TABLE CALL_CENTER_COBERTURAS ADD COD_MONEDA, COTIZACION` (+ FK a `MONEDAS`).
      Script completo en
      `db-scripts/llamada_cob_paq/pendientes/alter-call-center-coberturas-moneda.sql`. Aditivo, sin
      rollback.
      **Aplicado** en
      `db-scripts/llamada_cob_paq/aplicados/20261103-alter-call-center-coberturas-moneda.sql`.
- [x] 3.2 Modificar `PROC_INS_COB_LLAMADA_COMPL`: mismo cambio que 2.2, en la rama
      `COD_ENTIDAD IS NOT NULL` (la rama sin entidad no se toca), sobre `CALL_CENTER_COBERTURAS`.
      Script completo en
      `db-scripts/llamada_cob_paq/pendientes/proc-ins-cob-llamada-compl-pesificar.sql`; estado previo
      en `db-scripts/llamada_cob_paq/rollback/proc-ins-cob-llamada-compl-pesificar-rollback.sql`.
      Requiere 1.1 y 3.1 ya aplicados.
      **Aplicado** en
      `db-scripts/llamada_cob_paq/aplicados/20261103-proc-ins-cob-llamada-compl-pesificar.sql`; estado
      previo en
      `db-scripts/llamada_cob_paq/rollback/20261103-proc-ins-cob-llamada-compl-pesificar-rollback.sql`.

## 4. Aplicación de los scripts de BD

- [x] 4.1 Pedir confirmación explícita del desarrollador antes de ejecutar los 5 scripts de
      `pendientes/`. Orden obligatorio: 1.1 antes de 2.2 y 3.2 (referencian `COBERTURA.COD_MONEDA`);
      2.1 antes de 2.2; 3.1 antes de 3.2. 2.1/3.1 pueden ir en cualquier momento relativo entre sí.
      Tras aplicarlos, mover cada archivo a su `aplicados/` con prefijo de fecha (y su rollback, si
      corresponde, con el mismo prefijo).
      **Resultado:** confirmado y aplicado en DESARROLLO (2026-11-03) con `firebird-desarrollo`, los 5
      scripts sin errores, en orden 1.1→2.1→2.2→3.1→3.2. Todos movidos a `aplicados/` (y sus rollback
      a `rollback/` con el mismo prefijo de fecha).

## 5. Estructura — abm/coberturas_servicio

- [x] 5.1 Confirmar que `JK3-ADA/Forms/1002011557-coberturas_servicio/` está tomado en este checkout
      (ya aparece en disco; verificar con `obtener_estado_formulario` antes de modificar).
      **Confirmado**: `obtener_estado_formulario` devolvió el form.json completo (PROCESO
      `abm/coberturas_servicio`, tabla `COBERTURA`).
- [x] 5.2 ~~Confirmar/linkear el webservice de catálogo de monedas~~ — corregido: un SELECT AJAX
      (`COD_TIPO_CONTROL` 17) lleva el SQL directo en la propiedad `DATASET` del control (base64), no
      pasa por `WebserviceJKMT`/linkeo de dependencias — mismo patrón que `entidad`, `tipo_cobertura`,
      `formato` y `perf_fact`, ya existentes en este formulario. No hace falta linkear nada.
- [x] 5.3 Crear el control SELECT AJAX de moneda (`crear_control`, `COD_TIPO_CONTROL` 17 por CTRL-01
      de `docs/convenciones/preferencias-formularios.md`) vinculado a `COBERTURA.COD_MONEDA`, con
      `DATASET` = `SELECT * FROM PROC_GET_MONEDAS` (base64), `CAMPO_CLAVE_DATASET` = `COD_MONEDA`,
      `CAMPO_DESC_DATASET` = `MONEDA`.
      **Creado**: control `moneda` (`COD_PROCESO_SISTEMA_CONTROL` 11258278), mismo contenedor padre
      que `entidad`/`tipo_cobertura`/`formato`/`perf_fact` (100201215). Nota: `crear_control`
      double-codificó el `DATASET` en base64 (recibe el SQL ya en base64 y lo vuelve a codificar); se
      corrigió con `modificar_control` pasando el SQL plano. Esa misma llamada además borró
      `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` pese a no estar en el payload (contradice su propia
      descripción de "solo cambia lo que se pasa"); se repusieron en una segunda llamada junto con
      `DATASET`. Verificado con `obtener_estado_formulario` que las tres propiedades quedaron
      correctas tras la segunda llamada.
- [x] 5.4 `compilar_y_previsualizar` y verificar en frío `form.json`/`form.html` (releer el archivo
      buscando el ID del control nuevo, no confiar en el estado previo).
      **Verificado**: `compilar_y_previsualizar` devolvió `exitoso: true` tras cada cambio;
      `obtener_estado_formulario` (lectura en frío) confirma el control 11258278 con `DATASET`
      single-base64 (`U0VMRUNUICogRlJPTSBQUk9DX0dFVF9NT05FREFT` = `SELECT * FROM PROC_GET_MONEDAS`),
      `CAMPO_CLAVE_DATASET=COD_MONEDA`, `CAMPO_DESC_DATASET=MONEDA`.

## 6. Verificación manual

Sin spec puntual de Playwright para este cambio: `abm/coberturas_servicio`,
`abm/funeraria_cob_paq` y `abm/llamada_cob_paq`, si ya están en `playwright/formularios.json`, quedan
cubiertos por el spec genérico de smoke (`_smoke.spec.js`) sin tocar nada; si no están, agregarlos al
manifiesto no es parte de este change salvo pedido explícito.

- [x] 6.1 Confirmar que el control de moneda nuevo en `abm/coberturas_servicio` guarda y recupera
      correctamente `COBERTURA.COD_MONEDA` (alta, edición, y dejarlo vacío = `NULL`).
      **Confirmado por el desarrollador** (2026-11-03): usado para configurar la cobertura de prueba
      de 6.3/6.4.
- [x] 6.2 Para una cobertura con entidad sin moneda configurada (`COD_MONEDA NULL`, caso de todas las
      coberturas existentes hoy), confirmar que el alta en `abm/funeraria_cob_paq` y
      `abm/llamada_cob_paq` da el mismo `MONTO_CUBRE` que antes de este change (control negativo, sin
      pesificación).
      **Confirmado por el desarrollador**: coberturas existentes sin moneda siguen igual.
- [x] 6.3 Configurar una cobertura de prueba con entidad y moneda extranjera, y confirmar que el alta
      en `abm/funeraria_cob_paq` pesifica `MONTO_CUBRE` y guarda `COD_MONEDA`/`COTIZACION` en
      `SERVICIO_SEPELIO_ENTIDADES`.
      **Confirmado por el desarrollador**: probado y quedó OK.
- [x] 6.4 Mismo control que 6.3 para `abm/llamada_cob_paq` / `CALL_CENTER_COBERTURAS`.
      **Confirmado por el desarrollador**: probado y quedó OK.
- [ ] 6.5 Si hay fila en `TABLA_PRECOMPILADORES` para `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ` en el
      entorno de prueba, confirmar que el monto pesificado queda redondeado; si no, confirmar que
      queda sin redondear (control negativo).
      **Parcial**: PLENITEST no tiene fila para esos proyectos — el desarrollador confirmó el caso
      sin redondeo (control negativo, cubierto por 6.3/6.4). La rama con `ROUND` (`PRJ_VALLE_UNIDOS`/
      `PRJ_IVAN_MARTINEZ`) queda sin verificar en esta sesión; requiere un entorno con esa fila en
      `TABLA_PRECOMPILADORES`.
- [x] 6.6 Confirmar que `abm/facturacion_serv_sepelio` y `abm/funeraria_art` (consumidores adicionales
      de `Insertar_Cob_Sep` detectados por `JKMT_DONDE_SE_USA`, fuera del alcance original de la
      exploración) no cambian de comportamiento para coberturas sin moneda configurada.
      **Confirmado por el desarrollador**: ninguno de los dos se vio afectado.
