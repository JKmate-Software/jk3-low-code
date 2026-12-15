## 1. Base de datos

- [x] 1.1 Escribir el script del SP `PROC_LIST_COBROS_MANTENIMIENTO` (parámetros `FECHA_DESDE
      DATE`, `FECHA_HASTA DATE`, `FILTRO_SUCURSAL INTEGER` opcional, `FILTRO_COBRADOR INTEGER`
      opcional; sin contrato `RESULTADO`/`MENSAJE_ERROR`, según el precedente real de SPs de
      listado de esta base), basado en la estructura/lógica de `CONS_TODOS_DEUDAS_FECHA` (sin
      modificar ese SP), en
      `db-scripts/cobranza_mantenimiento/pendientes/crear_proc_list_cobros_mantenimiento.sql` -- no
      ejecutarlo directo contra la base, queda pendiente de confirmación explícita del
      desarrollador (ver `db-scripts/README.md`). El `RETURNS` debe incluir también, por encima de
      las columnas por fila, las de encabezado `PERIODO`/`SUCURSAL`/`COBRADOR` y las versiones
      formateadas `IMPORTE_FMT`/`DESCUENTO_FMT`/`TOTAL_FMT` (vía `FORMATO_IMPORTES_CON_SEP`, ver
      `design.md`). Verificar leyendo el join completo
      `MOVIMIENTOS_FONDOS` → `CUOTAS_PERIODICAS` → `CONFIG_CUOTAS_PERIODICAS` →
      `MEDIOS_COBROS` → `ZONA_COBRANZA` → `COBRADORES` contra el modelo validado en `design.md`.
- [x] 1.2 Una vez que el desarrollador confirme y (si el agente puede) se ejecute el script, mover
      el archivo a `db-scripts/cobranza_mantenimiento/aplicados/` con prefijo de fecha `AAAAMMDD-`,
      y verificar el SP contra `extract_ddl`/`query_database` en la base real.
- [x] 1.3 Escribir el script `ALTER PROCEDURE PROC_LIST_COBROS_MANTENIMIENTO` en
      `db-scripts/cobranza_mantenimiento/pendientes/alter_proc_list_cobros_mantenimiento_gestion_cobrador.sql`
      que:
      - agrega la salida `GESTION_COBRADOR VARCHAR(2)` ('SI'/'NO' según exista una fila en
        `DATOS_CAMPANIAS` con `GESTIONADO = 1` para el `COD_CONFIGURACION` del contrato);
      - saca del `RETURNS` las columnas numéricas `IMPORTE`/`DESCUENTO`/`TOTAL` (pasan a ser
        `DECLARE VARIABLE` internas, dejando solo `IMPORTE_FMT`/`DESCUENTO_FMT`/`TOTAL_FMT`);
      - agrega `TOTALIZADO_IMPORTE_FMT`/`TOTALIZADO_DESCUENTO_FMT`/`TOTALIZADO_TOTAL_FMT` (suma
        formateada de todas las filas del resultado filtrado, vía un `SELECT SUM(...)` agregado
        antes del `FOR` externo, mismo patrón de repetición por fila que
        `PERIODO`/`SUCURSAL`/`COBRADOR`) --
      ver `design.md` para el detalle completo. No ejecutarlo directo, queda pendiente de
      confirmación explícita del desarrollador. Una vez confirmado y aplicado, mover a
      `aplicados/` con prefijo de fecha y verificar con `extract_ddl`.

## 2. Formulario `abm/cobranza_mantenimiento`

- [x] 2.1 Antes de crear nada, leer `dependencias/dependencias.json` y revisar `form.json` del
      formulario `111741702-cobranza_mantenimiento` para confirmar que no existe ya un control o
      botón de nombre/propósito similar a lo que se va a agregar.
- [x] 2.2 Crear los controles de filtro (Periodo -- Fecha Desde/Hasta --, Sucursal opcional,
      Cobrador opcional) con `crear_control`, respetando anchos vía `RESPONSIVE` (clases
      Bootstrap), y verificar en `form.json` que cada uno aparece con el `ID` y las propiedades
      esperadas.
- [x] 2.3 Crear el botón que dispara la generación del reporte con `crear_control`, y su evento
      `onClick` con `crear_evento_control` -- el JS debe leer los valores de los filtros (jQuery,
      `$("#ID").val()`) e invocar el reporte `reporteCobranzaMantenimientoTepic` vía la API de
      reportes (`ReporteJKMT`/`ReportesJKMT`, verificar grafía real contra el objeto cargado en
      runtime antes de usarla). El webservice/reporte que este evento invoca no existe todavía
      (lo crea el desarrollador manualmente, fuera de este change) -- documentar esto en un
      comentario del evento, no bloquea la tarea.
- [x] 2.4 Compilar y previsualizar con `compilar_y_previsualizar`, esperar `exitoso: true`, y
      verificar leyendo en frío `form.json`/`form.html` del formulario (buscar los `ID` puntuales
      de los controles nuevos, no listar todo el árbol).
- [x] 2.5 Actualizar `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` de
      `FLTR_COBRANZA_MTTO_SUCURSAL` para consumir `PROC_GET_SUCURSALES` (`CODIGO`/`DESCRIPCION`) y
      de `FLTR_COBRANZA_MTTO_COBRADOR` para consumir `PROC_GET_COBRADORES` (`COD_COBRADOR`/
      `NOMBRE`), en reemplazo del `DATASET` SQL ad-hoc con fila sintética `(Todas)`/`(Todos)` (ver
      `design.md`). Compilar y verificar en frío que ambos combos quedan bien configurados.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear/actualizar `playwright/specs/cobranza_mantenimiento.spec.js` cubriendo: los
      controles de filtro nuevos están presentes y aceptan valores (Periodo obligatorio, Sucursal
      y Cobrador opcionales), y el botón nuevo existe y es clickeable. No cubrir el resultado del
      reporte en sí (el webservice/reporte no existen todavía en esta instancia).
- [x] 3.2 Correr la suite y verificar que los casos quedan en verde contra la instancia de
      DESARROLLO.

## 4. Cierre con el cliente

- [x] 4.1 Confirmar con el cliente el origen de los 3 campos fuera de alcance ("No. Propuesta" con
      formato alfanumérico, "Folio Manual", "Gestión Cobrador") o documentar la decisión de
      omitirlos del reporte -- requisito explícito del criterio de aceptación de la tarea JKmate
      #5968 antes de cerrarla como terminada. Resuelto: el cliente de Tepic respondió los 3 (ver
      `design.md` -- Decisiones); "Gestión Cobrador" pasó a ser un requirement nuevo (ver task 1.3).
- [x] 4.2 Recordarle al desarrollador que, una vez que cree manualmente el webservice sobre
      `PROC_LIST_COBROS_MANTENIMIENTO` y el Reporte Web `reporteCobranzaMantenimientoTepic`, debe
      declarar el webservice en `dependencias/dependencias.json` del formulario
      `111741702-cobranza_mantenimiento` (regla de "Dependencias faltantes" de `CLAUDE.md`).
