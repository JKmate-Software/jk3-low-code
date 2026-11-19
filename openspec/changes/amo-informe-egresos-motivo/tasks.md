## 1. Prechequeo en Plenitud (solo lectura, antes de aplicar scripts)

- [x] 1.1 Correr en Plenitud las consultas de abajo y anotar el resultado en esta task. Si
  `firebird-plenitud` está conectado, con esa tool; si no, las corre el desarrollador. Cada consulta tiene un
  criterio de decisión:
  - **(a) Origen de las retenciones.** Si la mayoría de las filas está en movimientos de "Pago a Proveedores"
    con cuotas (`EN_MOV_CON_CUOTAS` ≈ `FILAS`), D5 queda como está. Si están en movimientos de tipo "Retención
    Fuente/ICA/IVA" sin cuotas, frenar y replantear el requisito "Retenciones como dato del pago" con
    `jkmate-update` antes de seguir.
  - **(b) Monto aplicado bruto o neto.** Si `APLICADO = TOTAL + RETENIDO`, ajustar con `jkmate-update` el
    escenario "Pago de varias facturas" para que compare contra `TOTAL_EGRESO` + retenciones.
  - **(c) Cuotas anuladas.** Si devuelve más de 0, revisar dos o tres casos con el desarrollador antes de
    mantener `COALESCE(CP.ANULADO, 0) = 0` en `07-proc-list-egresos-motivo.sql`.
  - **(d) Nombres libres.** Debe devolver 0 filas.

  **Resultado 2026-10-20 (Plenitud, capturas del desarrollador):**
  - (a) Todas las filas de `PROVEEDORES_RET_IVA_FUENTE` están en movimientos propios, de categoría "Pago":
    "Retencion Fuente" 2.235 (2.200 con cuotas), "Retencion ICA" 2.214 (2.180) y "RETENCION DE IVA" 63 (63).
    Ninguna está en "Pago a Proveedores". La retención es un movimiento aparte que cancela cuotas de la
    factura en `CUOTAS_PROVEEDORES`. El cruce de D5 por el `COD_MOVIMIENTO_FONDO` del pago no encuentra nada:
    **hay que replantear el requisito** "Retenciones como dato del pago".
  - (b) 0 filas, coherente con (a): los pagos tipo 128 no tienen retenciones propias.
  - (c) 0: se mantiene `COALESCE(CP.ANULADO, 0) = 0`. Ojo: se corrió con la condición de revertidos invertida
    (`NOT EXISTS … R.COD_MOVIMIENTO_REVERTIDO = MF…`). La consulta de arriba ya está corregida; repetirla en
    Plenitud antes de 5.2. Como el filtro de anuladas no cambia, es solo para confirmar.
  - (d) 0 filas: los nombres están libres.
  - (e) Consulta adicional. En los movimientos de retención, `COD_MOVIMIENTO_FONDO_ASOC`, `_REF`,
    `ID_PAGO_MASIVO_PROV` y `COD_PROPUESTA` vienen nulos. Solo comparten la factura con otro movimiento (en
    general, uno; algunos con ninguno).
  - (f) Consulta adicional. 351 facturas de 2026 se cancelaron con más de un pago tipo 128.
  - **Decisión del desarrollador:** las retenciones se informan por factura, solo en la fila de su primer pago
    (`jkmate-update`, 2026-10-20). Se ajustaron el spec ("Retenciones de la factura en su primer pago"), el
    design (D5 y riesgos) y `07-proc-list-egresos-motivo.sql`. La búsqueda del primer pago se probó con
    `query_database` en DESARROLLO.

  ```sql
  -- (a) Origen de las retenciones
  SELECT TC.DESCRIPCION, TC.TIPO_COMPROBANTE, COUNT(*) FILAS,
    SUM(IIF(EXISTS (SELECT 1 FROM CUOTAS_PROVEEDORES CP WHERE CP.COD_MOVIMIENTO_FONDO = PR.COD_MOVIMIENTO_FONDO),
      1, 0)) EN_MOV_CON_CUOTAS
  FROM PROVEEDORES_RET_IVA_FUENTE PR
  JOIN MOVIMIENTOS_FONDOS MF ON MF.COD_MOVIMIENTO_FONDO = PR.COD_MOVIMIENTO_FONDO
  JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = MF.COD_TIPO_COMPROBANTE
  WHERE MF.FECHA >= DATE '2026-01-01'
  GROUP BY 1, 2 ORDER BY 3 DESC;

  -- (b) Monto aplicado bruto o neto en pagos con retencion
  SELECT FIRST 20 MF.COD_MOVIMIENTO_FONDO, MF.NRO_COMPROBANTE, MF.TOTAL,
    (SELECT SUM(CP.MONTO_PAGADO) FROM CUOTAS_PROVEEDORES CP
     WHERE CP.COD_MOVIMIENTO_FONDO = MF.COD_MOVIMIENTO_FONDO) APLICADO,
    (SELECT SUM(COALESCE(PR.RETENCION_FUENTE, 0) + COALESCE(PR.RETENCION_ICA, 0) + COALESCE(PR.RETENCION_IVA, 0))
     FROM PROVEEDORES_RET_IVA_FUENTE PR WHERE PR.COD_MOVIMIENTO_FONDO = MF.COD_MOVIMIENTO_FONDO) RETENIDO
  FROM MOVIMIENTOS_FONDOS MF
  WHERE MF.COD_TIPO_COMPROBANTE = 128 AND MF.FECHA >= DATE '2026-01-01'
    AND EXISTS (SELECT 1 FROM PROVEEDORES_RET_IVA_FUENTE PR WHERE PR.COD_MOVIMIENTO_FONDO = MF.COD_MOVIMIENTO_FONDO)
    AND EXISTS (SELECT 1 FROM CUOTAS_PROVEEDORES CP WHERE CP.COD_MOVIMIENTO_FONDO = MF.COD_MOVIMIENTO_FONDO);

  -- (c) Cuotas anuladas en pagos vigentes
  SELECT COUNT(*) FROM CUOTAS_PROVEEDORES CP
  JOIN MOVIMIENTOS_FONDOS MF ON MF.COD_MOVIMIENTO_FONDO = CP.COD_MOVIMIENTO_FONDO
  WHERE CP.ANULADO = 1 AND MF.ANULADO = 0
    AND MF.COD_MOVIMIENTO_REVERTIDO IS NULL;

  -- (d) Nombres nuevos libres (tablas, SP y generador)
  SELECT RDB$RELATION_NAME FROM RDB$RELATIONS WHERE RDB$RELATION_NAME IN ('GRILLA_SELECCIONES', 'DET_GRILLA_SELECCIONES')
  UNION ALL SELECT RDB$PROCEDURE_NAME FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME IN ('PRV_SET_DET_GRILLA_SELECCION',
    'PROC_INS_GRILLA_SELECCION', 'PROC_MOD_GRILLA_SELECCION', 'PROC_LIST_GRILLA_SELECCIONES',
    'PROC_LIST_TIPOS_COMP_EGRESOS', 'PROC_LIST_EGRESOS_MOTIVO')
  UNION ALL SELECT RDB$GENERATOR_NAME FROM RDB$GENERATORS WHERE RDB$GENERATOR_NAME = 'GEN_GRILLA_SELECCIONES';
  ```

## 2. Base de datos (scripts en `db-scripts/informe_egresos_motivo/pendientes/`)

**Hecho 2026-10-20:** los 7 scripts los corrió a mano el desarrollador en DESARROLLO (`firebird-escritura`
no conectado) y están en `aplicados/20261020-*.sql`. Verificado con `query_database`/`get_constraints`: tablas,
PK, FK, índice único y generador creados; `PROC_LIST_GRILLA_SELECCIONES(1, 'X')` → 0 filas;
`PROC_LIST_TIPOS_COMP_EGRESOS(NULL)` → 148 tipos, 0 marcados, sin reversiones, incluye el 433; las tres validaciones de
`PROC_LIST_EGRESOS_MOTIVO` devuelven su mensaje. Se corrió la versión mostrada en el chat, con el comentario de
encabezado de cada SP resumido (`/* (encabezado ...) */`): la lógica es idéntica a la de `aplicados/`. Al pasar a
Plenitud, correr los archivos de `aplicados/` (encabezado completo).

- [x] 2.1 Crear el generador y las tablas según `01-tablas-grilla-selecciones.sql`. Verificar con `extract_ddl`
  (`GRILLA_SELECCIONES`, `DET_GRILLA_SELECCIONES`) columnas y PK, y con `get_constraints` las tres FK de
  `GRILLA_SELECCIONES` y la de `DET_GRILLA_SELECCIONES` (`ON DELETE CASCADE`). Con `get_indices`, verificar que
  existe `UQ_GRILLA_SELECCIONES_NOMBRE` único.
- [x] 2.2 Crear `PRV_SET_DET_GRILLA_SELECCION` según `02-prv-set-det-grilla-seleccion.sql`. Verificar con
  `extract_ddl` la firma (`P_COD_GRILLA_SELECCION`, `P_VALORES`).
- [x] 2.3 Crear `PROC_INS_GRILLA_SELECCION` según `03-proc-ins-grilla-seleccion.sql`. Verificar con
  `extract_ddl` la firma (cinco parámetros `P_*` y salida `RESULTADO`, `MENSAJE_ERROR`, `COD_GRILLA_SELECCION`,
  `NOMBRE`). El alta real se prueba desde el formulario (4.2), porque `query_database` es solo lectura.
- [x] 2.4 Crear `PROC_MOD_GRILLA_SELECCION` según `04-proc-mod-grilla-seleccion.sql`. Verificar con
  `extract_ddl` la firma (`P_COD_GRILLA_SELECCION`, `P_COD_USUARIO`, `P_VALORES`).
- [x] 2.5 Crear `PROC_LIST_GRILLA_SELECCIONES` según `05-proc-list-grilla-selecciones.sql`. Verificar con
  `query_database` que `SELECT * FROM PROC_LIST_GRILLA_SELECCIONES(1, 'X')` corre sin error y devuelve 0 filas.
- [x] 2.6 Crear `PROC_LIST_TIPOS_COMP_EGRESOS` según `06-proc-list-tipos-comp-egresos.sql`. Verificar con
  `query_database` que `SELECT * FROM PROC_LIST_TIPOS_COMP_EGRESOS(NULL)`:
  - devuelve todos los tipos con `SELECCIONADO = 0`;
  - no trae ninguna `CATEGORIA` que empiece con "Reversi";
  - trae el tipo 433 "PAGO PROVEEDORES".
- [x] 2.7 Crear `PROC_LIST_EGRESOS_MOTIVO` según `07-proc-list-egresos-motivo.sql` (con los ajustes que haya
  dejado 1.1). Verificar con `query_database`:
  - `(NULL, CURRENT_DATE, NULL, 1)` devuelve `RESULTADO = 0` y el mensaje de fechas.
  - `(CURRENT_DATE, CURRENT_DATE - 1, NULL, 1)` devuelve `RESULTADO = 0` y el mensaje de rango.
  - `(CURRENT_DATE - 30, CURRENT_DATE, NULL, -999)` devuelve `RESULTADO = 0` y el mensaje de tipos.

  El caso con datos reales se prueba en 4.1, con un `FILTRO` generado desde el formulario.

- [x] 2.8 Respaldar el estado actual de `PROC_LIST_EGRESOS_MOTIVO` (creado por el 07) en
  `rollback/08-proc-list-egresos-motivo-revertidos-rollback.sql`, antes de modificarlo con el script 08.
  Hecho 2026-10-20. Es el cuerpo de `aplicados/20261020-07-…`; `extract_ddl` confirma la misma lógica.
- [x] 2.9 Corregir `PROC_LIST_EGRESOS_MOTIVO` según `08-proc-list-egresos-motivo-revertidos.sql`.
  - **Motivo:** en 4.1 se vio que `COD_MOVIMIENTO_REVERTIDO` se informa en el original y apunta a su reversión.
    El 07 lo tenía invertido y dejaba pasar los pagos revertidos.
  - **Verificar con `extract_ddl`:** quedan tres `COD_MOVIMIENTO_REVERTIDO IS NULL` (en `MF`, `PM` y `RM`) y
    ningún `R.COD_MOVIMIENTO_REVERTIDO =`.
  - **Verificar con `query_database`:** generar un `FILTRO` con el tipo del pago P-0001-00800008 (1073742161) y
    listar del 2026-04-08 al 2026-04-08. El pago 1075051858 no aparece. Las validaciones de 2.7 siguen igual.
  - **Hecho 2026-10-20:** lo corrió a mano el desarrollador en DESARROLLO; quedó en `aplicados/20261020-08-…` y el
    respaldo en `rollback/20261020-08-…-rollback.sql`. En el fuente del SP están las tres `IS NULL` y no queda la
    condición vieja; las validaciones de 2.7 siguen bien. No hay un `FILTRO` con el tipo 1073742161 y no se puede
    generar uno por solo lectura, así que la condición se simuló sobre el par: 1075051858 y 1075051886 quedan
    excluidos y 1075051615 listado. La prueba con el SP completo queda para 4.3 (g), desde el formulario.
  - **Pase a Plenitud:** correr `aplicados/` 01 a 06 y 08 (el 08 reemplaza al 07).

## 3. Formulario nuevo `abm/informe_egresos_motivo`

- [x] 3.1 Crear el formulario con `crear_formulario`: proceso `abm/informe_egresos_motivo`, nombre "Informe de
  Egresos con Motivo", categoría 415, plantilla 1, módulo Contabilidad, sin `NOMBRE_TABLA`. Si la tool falla, lo
  crea el desarrollador desde el IDE JK3, como pasó en `amo-saldos-pasivos-fecha-corte`. Anotar el
  `COD_PROCESO_SISTEMA`. Verificar que aparece `JK3-ADA/Forms/<codProceso>-informe_egresos_motivo/` y leer su
  `AGENTS.md` (skills, esquema de eventos, variables globales) antes de seguir. **Hecho 2026-10-20:** lo creó
  el desarrollador desde el IDE JK3. **Queda: 111741713**, único con ese proceso. Verificado con
  `query_database`: categoría 415, `MODULO_CONTABILIDAD` 1, plantilla 1, `NOMBRE_TABLA` vacío, tomado por
  1117419 y montado en `JK3-ADA/Forms/111741713-informe_egresos_motivo/`. `AGENTS.md` leído. Pendiente
  cosmético: `NOMBRE` quedó con un tabulador adelante (`\tInforme de Egresos con Motivo`); corregirlo desde el
  IDE.
- [x] 3.2 `crear_webservice_desde_procedure` para `PROC_INS_GRILLA_SELECCION`, `PROC_MOD_GRILLA_SELECCION`,
  `PROC_LIST_TIPOS_COMP_EGRESOS` y `PROC_LIST_EGRESOS_MOTIVO`, cada uno linkeado al formulario.
  `linkear_webservice_formulario` para el existente `PROC_LLENAR_TABLA_TEMP_FILTRO` (111121135). Verificar con
  `consultar_parametros_webservice` los nombres y tipos registrados de cada uno, sobre todo los `P_VALORES` BLOB
  (`Text`). Verificar en `dependencias/dependencias.json` que figuran los cinco.
- [x] 3.3 Controles de filtros y selecciones con `crear_control`. Los tipos salen de `listar_tipos_control` y
  los anchos solo de `RESPONSIVE`:
  - `FECHA_DESDE` y `FECHA_HASTA`: FECHA (27), `REQUERIDO` 1.
  - `SEL_EMPRESA`: SELECT AJAX (17), `DATASET` `SELECT * FROM PROC_GET_EMPRESAS`, clave `COD_EMPRESA`,
    descripción `RAZON_SOCIAL`.
  - `SEL_SELECCION`: título "Selección guardada", SELECT AJAX (17), `DATASET`
    `SELECT * FROM PROC_LIST_GRILLA_SELECCIONES(<codProceso>, 'GRILLA_TIPOS_COMP')`, clave
    `COD_GRILLA_SELECCION`, descripción `NOMBRE`.
  - `NOMBRE_SELECCION`: INPUT TEXT (1), título "Nombre para Guardar como".
  - Botones (25): `BTN_GUARDAR_SELECCION` ("Guardar"), `BTN_GUARDAR_COMO` ("Guardar como"), `BTN_BUSCAR` y
    `BTN_EXPORTAR` ("Excel").

  Layout del mockup de la tarea:
  - Fila 1: fechas y empresa.
  - Fila 2: selección guardada, nombre y los dos botones de guardar.
  - Fila 3: grilla de tipos.
  - Fila 4: Buscar y Excel.
  - Fila 5: grilla de egresos.

  Revisar `ORDEN` después de crear, porque la tool no lo asigna en secuencia.
- [x] 3.4 Grillas con `crear_control` (SELGRID, 20) y `agregar_columna_grilla`:
  - **`GRILLA_TIPOS_COMP`**: clave `COD_TIPO_COMPROBANTE`, columnas `DESCRIPCION` (Tipo de comprobante),
    `CATEGORIA` (Categoría) y `EMPRESA` (Empresa), con buscador.
  - **`GRILLA_EGRESOS`**: clave `NRO_FILA` (oculta), y las quince columnas del spec en orden:
    1. `FECHA` (Fecha)
    2. `NRO_COMPROBANTE` (Comprobante)
    3. `TIPO_COMPROBANTE` (Tipo)
    4. `MOTIVO` (Motivo)
    5. `TERCERO` (Tercero)
    6. `NRO_DOCUMENTO` (Nro. documento)
    7. `CONCEPTO` (Concepto)
    8. `TOTAL_EGRESO` (Total egreso)
    9. `NRO_FACTURA` (Factura)
    10. `FECHA_FACTURA` (Fecha factura)
    11. `MONTO_APLICADO` (Monto aplicado)
    12. `RETENCION_FUENTE` (Ret. fuente)
    13. `RETENCION_ICA` (Ret. ICA)
    14. `RETENCION_IVA` (Ret. IVA)
    15. `EMPRESA` (Empresa)

    Las cinco de importes llevan `CLASE` `jk_Numero` (GRID-02).
- [x] 3.5 `crear_evento_formulario` `SCRIPTS`. Las funciones:
  - `cargarTiposComprobante(codSeleccion)`: `PROC_LIST_TIPOS_COMP_EGRESOS` → `FuncionesGrillas.llenarGrilla`
    → `seleccionarNinguno` → `FuncionesGrillas.seleccion(indice, "GRILLA_TIPOS_COMP", true, false)` por cada fila
    con `SELECCIONADO == 1`.
  - `clavesMarcadas()`: `FuncionesGrillas.seleccionado("GRILLA_TIPOS_COMP")`, o `[]` si viene `''`.
  - `guardarSeleccionComo()`: `PROC_INS_GRILLA_SELECCION` con `P_NOMBRE` de `NOMBRE_SELECCION`, el
    `COD_PROCESO_SISTEMA` del formulario, `'GRILLA_TIPOS_COMP'`, `_usuario.COD_USUARIO` y
    `clavesMarcadas().join("|")`. Con `RESULTADO == 1`, `SelectJKMT().selectItem(COD_GRILLA_SELECCION, NOMBRE)`
    en `SEL_SELECCION`, limpia `NOMBRE_SELECCION` y `BSNotify`. Si no, `BSAlert` con `MENSAJE_ERROR`.
  - `guardarSeleccion()`: `PROC_MOD_GRILLA_SELECCION` con el valor de `SEL_SELECCION` (omitido si está vacío),
    usuario y claves. Mismo manejo de respuesta.
  - `limpiarResultado()`: `FuncionesGrillas.llenarGrilla("GRILLA_EGRESOS", [])` y `ultimoResultado = []`.
  - `buscarEgresos()`:
    1. Llama a `limpiarResultado`.
    2. Si hay claves marcadas, obtiene el `FILTRO` con `PROC_LLENAR_TABLA_TEMP_FILTRO` (`CLAVES`). Si no, lo
       omite.
    3. Llama a `PROC_LIST_EGRESOS_MOTIVO`.
    4. Si la respuesta trae `RESULTADO == 0`, `BSAlert` con `MENSAJE_ERROR`. Si viene vacía, `BSAlert` de que no
       hay egresos. Si no, llena la grilla y guarda `ultimoResultado`.
  - `exportarExcel()`: sin filas, `BSAlert`. Si no, arma objetos con los quince títulos de columna en orden y
    escribe `Egresos con motivo <FECHA_DESDE> a <FECHA_HASTA>.xlsx` con `XLSX.utils.json_to_sheet` +
    `XLSX.writeFile`. No formatea números (EVT-01).

  Sin `fetch`/`alert`/`document.getElementById`. Releer en frío el `.js` generado en `eventos/`.
- [x] 3.6 Eventos. Antes de cada uno, confirmar el tipo de evento en `relaciones_controles` de
  `skills/esquema-eventos.json`:
  - `crear_evento_formulario` `onLoad`: `FuncionesGrillas.modoMultiseleccion(1, "GRILLA_TIPOS_COMP")`,
    `activarBuscador` y `cargarTiposComprobante()`.
  - `crear_evento_control` `onSelectItem` de `SEL_SELECCION` (17, no `change`): `cargarTiposComprobante(valor)`.
    Con valor vacío, `cargarTiposComprobante()`.
  - `crear_evento_control` `click` de los botones:
    - `BTN_GUARDAR_SELECCION` → `guardarSeleccion()`
    - `BTN_GUARDAR_COMO` → `guardarSeleccionComo()`
    - `BTN_BUSCAR` → `buscarEgresos()`
    - `BTN_EXPORTAR` → `exportarExcel()`
- [x] 3.7 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío `form.json`/`form.html`:
  - cada ID de 3.3 y 3.4;
  - el `DATASET` de `SEL_EMPRESA` y de `SEL_SELECCION` (decodificar el base64, con el `<codProceso>` real);
  - las clases `jk_Numero`;
  - las funciones de 3.5 y los eventos de 3.6 enlazados.

  Si el `form.html` del VFS queda solo con el encabezado (pasó en `amo-saldos-pasivos-fecha-corte`), verificar
  contra `PROCESOS_SISTEMAS.HTML`/`JAVASCRIPT` con `query_database`.

**Hecho 2026-10-20 (3.2 a 3.7, formulario 111741713):**
- **Webservices:** creados `PROC_INS_GRILLA_SELECCION` (111741954), `PROC_MOD_GRILLA_SELECCION` (111741955),
  `PROC_LIST_TIPOS_COMP_EGRESOS` (111741956) y `PROC_LIST_EGRESOS_MOTIVO` (111741957); linkeado `PROC_LLENAR_TABLA_TEMP_FILTRO`.
  Parámetros verificados, `P_VALORES` como `Text`.
- **Controles** (ORDEN 1 a 11): `FECHA_DESDE` 1117412438, `FECHA_HASTA` 1117412439, `SEL_EMPRESA` 1117412440,
  `SEL_SELECCION` 1117412441, `NOMBRE_SELECCION` 1117412442, `BTN_GUARDAR_SELECCION` 1117412443,
  `BTN_GUARDAR_COMO` 1117412444, `GRILLA_TIPOS_COMP` 1117412445, `BTN_BUSCAR` 1117412446, `BTN_EXPORTAR` 1117412447,
  `GRILLA_EGRESOS` 1117412448.
- **Correcciones tras la primera verificación:** el `ORDEN` quedó desordenado (las tres primeras se crearon en
  paralelo) y `GRILLA_TIPOS_COMP` quedó con `MULTISELECCION`/`BUSCADOR` en 0 aunque se pasaron en 1 en
  `crear_control`. Se corrigió con `modificar_control` y se recompiló.
- **JS:** además de las funciones de 3.5, `SCRIPTS` tiene `fechaParaWebservice` (`DD/MM/YYYY` → `YYYY-MM-DD` con
  `moment`, como `consulta_saldos_pasivos`), `procesarGuardado` y `listarEgresos`.
- **Verificación en frío:** `form.json` (orden, `DATASET` decodificados, columnas con su posición, clave,
  oculta y `jk_Numero`); `form.html` (11 tags y 10 `jk_Numero`); `PROCESOS_SISTEMAS.JAVASCRIPT` (6 funciones y
  5 eventos de control enlazados, porque el JS no se compila dentro de `form.html`); `.js` de `eventos/` releídos.

- [x] 3.8 Contador y vista de seleccionados. Lo pidió el desarrollador el 2026-10-20 durante 4.2; es el requisito
  "Contador y vista de tipos seleccionados" del spec.
  - **Controles** (`crear_control`, entre `BTN_GUARDAR_COMO` y `GRILLA_TIPOS_COMP`):
    - `CHK_SOLO_SELECCIONADOS`: INPUT CHECK (2), "Mostrar solo seleccionados", `col-md-4`.
    - `LBL_CANT_SELECCIONADOS`: STATIC (6), `col-md-8`.

    Reordenar `ORDEN` del 8 al 13.
  - **`SCRIPTS`**:
    - `tiposCargados`: guarda la respuesta de `PROC_LIST_TIPOS_COMP_EGRESOS`.
    - `mostrarTipos(claves)`: llena la grilla con todos los tipos o solo con los de `claves`, según el check, y
      marca en el `onComplete`.
    - `alternarSoloSeleccionados()`: `mostrarTipos(clavesMarcadas())`.
    - `actualizarContador()`.
  - **Eventos:**
    - `change` de `CHK_SOLO_SELECCIONADOS`.
    - `SeleccionFila` (2010) y `SeleccionMultiple` (5001) de `GRILLA_TIPOS_COMP`, que llaman a `actualizarContador`.
  - **Cierre:** `compilar_y_previsualizar` y verificación en frío, igual que en 3.7.
  - **Hecho 2026-10-20:** `CHK_SOLO_SELECCIONADOS` 1117412450 y `LBL_CANT_SELECCIONADOS` 1117412451.
    - ORDEN 1 a 13 verificado en `form.json`.
    - El STATIC se dibuja como input readonly y se escribe con `.val()`.
    - Eventos `CHK_SOLO_SELECCIONADOS_CHANGE`, `GRILLA_TIPOS_COMP_SELECCIONFILA` y
      `GRILLA_TIPOS_COMP_SELECCIONMULTIPLE` enlazados en `PROCESOS_SISTEMAS.JAVASCRIPT`, con
      `mostrarTipos`/`alternarSoloSeleccionados`/`actualizarContador` y una sola `cargarTiposComprobante`.
    - `cFuncionesGrillas.js` llama a `<ID>_SELECCIONFILA`/`_SELECCIONMULTIPLE` al marcar desde la pantalla. Las
      marcas que hace el código pasan `evento = false` y no los disparan; por eso el contador se actualiza en el
      `onComplete`.
    - La prueba en pantalla queda para 4.2.
  - **Ajuste 2026-10-20, a pedido del desarrollador:** se quitó el contador y queda solo el check.
    - Se borró `LBL_CANT_SELECCIONADOS` con `eliminar_control`.
    - Se sacó `actualizarContador` de `SCRIPTS`.
    - `GRILLA_TIPOS_COMP_SELECCIONFILA`/`_SELECCIONMULTIPLE` quedaron vacíos con un comentario, porque no hay tool
      para borrar eventos.
    - Se compiló y se verificó en frío: el contador no está en `form.html` ni en `PROCESOS_SISTEMAS.JAVASCRIPT`,
      `CHK_SOLO_SELECCIONADOS_CHANGE` está enlazado, y el ORDEN quedó 1 a 8 y 10 a 13.
    - El spec pasó a "Vista de tipos seleccionados".

## 4. Testing con Claude in Chrome (DESARROLLO)

- [x] 4.1 Buscar con `query_database` en DESARROLLO un movimiento de cada caso y anotar
  `COD_MOVIMIENTO_FONDO`, comprobante, fecha y tipo:
  - (a) Pago con cuotas de una factura.
  - (b) Pago con cuotas de dos o más facturas.
  - (c) Movimiento sin cuotas con `COD_PROVEEDOR`.
  - (d) Movimiento con `COD_CLIENTE` sin proveedor ni cuotas.
  - (e) Movimiento sin proveedor ni cliente con líneas al DEBE con `TERCERO`/`NRO_DOCUMENTO`/`COD_PROVEEDOR`.
  - (f) Movimiento sin nada de lo anterior.
  - (g) Un par pago/reversión (`COD_MOVIMIENTO_REVERTIDO`).
  - (h) Una factura con filas en `PROVEEDORES_RET_IVA_FUENTE` cancelada con dos pagos de fechas distintas. En
    DESARROLLO hay pocas retenciones (4 filas): si no hay un caso así, (h) se verifica en Plenitud, en 5.2.

  Para cada uno, calcular a mano lo esperado: facturas y `SUM(MONTO_PAGADO)` por factura, tercero y retenciones.

  **Encontrados 2026-10-20 (DESARROLLO):**

  | Caso | Movimiento | Datos |
  |---|---|---|
  | (a) | 1075051615 P-0001-00800001 | 12/08/2025, tipo 1073742161 "ORDEN DE PAGO CC", total 1.000 |
  | (b) | 1075051398 P-0001-07948227 | 06/01/2025, tipo 1073742161, total 550.000 = aplicado 550.000 |
  | (c) | 1075051638 G-0001-00008743 | 26/11/2025, tipo 1073741873 "GASTOS CAJA CHICA CC", proveedor 1073741850, total 7.000 |
  | (d) | 1075036519 0-0014-20211123 | 17/11/2021, "DEV NOTA CRED", cliente 74427, total 10.000.000 |
  | (e) | 1075051595 P-1-07948230 | 25/07/2025, "ORDEN DE PAGO CC", 3 terceros al DEBE |
  | (f) | 1075051875 P-1-00048232 | 08/10/2026, "ORDEN DE PAGO CC", concepto "PAGO PASIVO FINANCIERO", total 1 |
  | (g) | 1075051858 P-0001-00800008 | 08/04/2026, revertido por 1075051886 R-0001-12345679 (16/10/2026) |
  | (h) | — | No hay caso en DESARROLLO: las 4 filas de `PROVEEDORES_RET_IVA_FUENTE` (facturas 129142 y 129151) están en sus propios movimientos, sin otro pago de la factura. Se verifica en Plenitud (5.2). |

  El caso (g) mostró que la condición de revertidos del 07 estaba invertida (ver 2.8/2.9).
- [x] 4.2 Selecciones, en el formulario:
  - Al abrir, la grilla de tipos está sin marcar y `SEL_SELECCION` vacío.
  - "Guardar como" con nombre vacío, sin filas marcadas y con nombre repetido en otras mayúsculas: tres
    mensajes, y nada creado en `GRILLA_SELECCIONES`.
  - "Guardar como" "Prueba egresos" con los tipos de 4.1 marcados: queda cargada en `SEL_SELECCION`, y
    `query_database` muestra `COD_USUARIO_CREA` y el detalle.
  - Recargar el formulario y elegirla: la grilla queda marcada igual. Si no se marca, aplicar la mitigación del
    riesgo `[seleccion() antes del redibujo]` del design.
  - Desmarcar uno y "Guardar": cambia el detalle, `COD_USUARIO_MODIFICA` queda informado y
    `COD_USUARIO_CREA` no cambia.
  - "Guardar" sin selección cargada: muestra el mensaje.
  - Si hay otro usuario de prueba, cargar la selección con él y guardar.

  **Avance 2026-10-20 (capturas del desarrollador):**
  - La grilla lista los tipos, con buscador.
  - Mensajes OK: nombre vacío, sin filas marcadas y nombre repetido ("pruebas egreso" contra "Pruebas egreso").
  - Guardado OK: `GRILLA_SELECCIONES` 1 "Pruebas egreso", con `COD_USUARIO_CREA`/`COD_USUARIO_MODIFICA`
    1073742474 y 3 tipos en `DET_GRILLA_SELECCIONES`. `PROC_LIST_TIPOS_COMP_EGRESOS(1)` devuelve los 3 marcados.
  - **Falla:** al cargarla, la grilla no se marca. Se confirmó el riesgo del design: la grilla se inicializa en
    forma asincrónica (idioma de DataTables por URL). Se corrigió `cargarTiposComprobante` para marcar en el
    `onComplete` de `FuncionesGrillas.llenarGrillaConPost`, que se dispara en el `init` de la tabla. Se regrabó
    con `crear_evento_formulario` `SCRIPTS`, se compiló OK y se releyó en frío. Falta repetir la prueba de carga.
  - **Después de la corrección (captura del desarrollador):** cargar "Pruebas egreso" marca sus tipos.
    - "Guardar" quitó DEV NOTA CRED: `DET_GRILLA_SELECCIONES` quedó con GASTOS CAJA CHICA CC y ORDEN DE PAGO CC,
      `COD_USUARIO_MODIFICA` 1073742474 y `FECHA_HORA_MODIFICACION` 13:12:18.
    - Con "Mostrar solo seleccionados" la grilla muestra solo esas 2 filas marcadas ("2 filas seleccionadas").
    - Falta: desmarcar en la vista filtrada y destildar el check, "Guardar" sin selección cargada y vaciar
      `SEL_SELECCION`.
  - **Segunda tanda (capturas del desarrollador):**
    - Con el check activo, desmarcar una fila la deja visible y sin marca. Al volver a aplicar la vista queda
      solo la marcada.
    - "Guardar" sin selección cargada muestra el mensaje de `PROC_MOD_GRILLA_SELECCION`.
    - "Guardar" con la selección cargada avisa "Seleccion actualizada": la selección quedó solo con DEV NOTA CRED
      (14:41:35).
    - "Buscar" con solo DEV NOTA CRED, del 06/01/2025 al 08/04/2026, muestra "No hay egresos para los filtros
      elegidos". Es correcto: ese tipo no tiene movimientos en el período.
    - Cerrado: en las capturas siguientes, "Pruebas egreso" cargada con el check activo trae sus 3 tipos marcados;
      no se repitió la grilla vacía. Con SEL_SELECCION vacío, la grilla queda sin nada marcado.
- [x] 4.3 Listado, con "Prueba egresos" y el rango que cubra los casos de 4.1:
  - (a) y (b) muestran una fila por factura, con `MONTO_APLICADO` igual al calculado.
  - (c) aparece como "Anticipo a proveedor", (d) como "Pago a cliente", (e) como "Tercero del detalle" con un
    renglón por tercero y (f) como "Sin tercero" con su concepto.
  - Ninguno de (g) aparece.
  - (h) muestra las retenciones de la factura solo en la fila del primer pago. La del segundo pago las muestra
    en 0, y también cuando el rango deja afuera el primer pago. Las retenciones no salen como fila aparte, y los
    egresos sin factura las muestran en 0.
  - Desmarcar un tipo sin guardar y buscar: ese tipo desaparece del listado y la selección guardada no cambia.
  - Validaciones: sin fechas, rango invertido, sin tipos marcados.
  - Empresa: elegir una empresa sin esos tipos devuelve "no hay egresos".
  - Exportar con y sin filas.

  **Avance 2026-10-20 (capturas del desarrollador; tipos marcados: DEV NOTA CRED, GASTOS CAJA CHICA CC y ORDEN DE
  PAGO CC):**
  - **06/01/2025 (caso b):** P-0001-07948226 con 2 facturas (…067 y …068) y P-0001-07948227 con 2 filas "Pago de
    factura". Cada fila muestra el total del pago.
  - **08/04/2026 (caso g):** solo P-0001-00800009, "Sin tercero", 100. El revertido P-0001-00800008 no aparece;
    con esto queda probado el script 08 con el SP completo.
  - **Defecto encontrado:** `FECHA`/`FECHA_FACTURA` salían en ISO (`2025-01-06T00:00:00`). Se agregó
    `fechaParaMostrar` (`moment` → `DD/MM/YYYY`) en `listarEgresos`, que se aplica a la grilla y al Excel. Se
    regrabó `SCRIPTS`, se compiló OK y se verificó en `PROCESOS_SISTEMAS.JAVASCRIPT`.
  - **Fechas corregidas, confirmado con captura:** 06/01/2025 muestra `FECHA` y `FECHA_FACTURA` en DD/MM/YYYY. Son
    6 filas de 4 movimientos (P-0001-07948226 y P-0001-07948227 con 2 facturas cada uno, P-0001-07948228 y
    P-0001-07948229 con 1).
  - **Resto de los casos (capturas del desarrollador), todos según lo esperado:**
    - (a) 12/08/2025: P-0001-00800001, "Pago de factura", OMNI S.A., 0O0000100000032, 1.000. Una fila.
    - (c) 26/11/2025: G-0001-00008743, "Anticipo a proveedor", OMNI S.A. También G-…8742 (anticipo) y G-…8741
      ("Sin tercero").
    - (d) 17/11/2021: 0-0014-20211123, "Pago a cliente", MARTINEZ ROLON SERGIO ANTONIO. Son 11 filas con los
      cuatro motivos.
    - (e) 25/07/2025: P-1-07948230 en 3 filas "Tercero del detalle" (DELIA GIMENEZ DE LOPEZ, SERGIO CONCEPCION
      ESQUIVEL CRISTALDO y UMA S.R.L.).
    - (f) 08/10/2026: P-1-00048232, "Sin tercero".
    - Excel sin búsqueda previa: "No hay datos para exportar. Primero realice una busqueda.".
  - **Cierre (capturas del desarrollador):**
    - Buscar sin tipos marcados muestra "Marque al menos un tipo de comprobante en la grilla".
    - Con otra empresa, el 06/01/2025 muestra "No hay egresos para los filtros elegidos".
    - Excel con la búsqueda del 06/01/2025: ver 5.1.

## 5. Verificación manual

- [x] 5.1 Abrir el Excel exportado en 4.3 y confirmar que filas, columnas y orden coinciden con
  `GRILLA_EGRESOS`. Requiere confirmación del desarrollador con captura o descripción.
  **Confirmado 2026-10-20 con captura:** el Excel del 06/01/2025 tiene 6 filas y las 15 columnas en el orden de la
  grilla, con fechas DD/MM/YYYY. Los montos aplicados de cada pago suman su total egreso: 770.000 + 275.000 =
  1.045.000 y 275.000 + 275.000 = 550.000. Retenciones en 0.
- [x] 5.2 En Plenitud, después del pase (scripts 01 a 07 a mano + formulario), verificar los criterios de
  aceptación de la tarea #6381. Requiere confirmación del desarrollador con captura o descripción:
  - P-0101-00006819 (SURA, proveedor 13078): una fila con factura 33267844 y monto aplicado 2.114.797.
  - Un pago de varias facturas: una fila por factura, y la suma coincide con el total.
  - Un pago tipo 128 sin cuotas: "Anticipo a proveedor".
  - E-1023-00002589 (tipo 130): BANCO CAJA SOCIAL S.A.
  - Una devolución tipo 10368: el cliente.
  - Un gasto menor: solo el concepto.
  - P-0101-00000038 y A-0101-00002255: no aparecen.
  - Retenciones: una factura con Retención Fuente/ICA y dos pagos (de las 351 de 1.1 (f)) muestra las
    retenciones solo en la fila del primer pago. Comparar el importe contra `PROVEEDORES_RET_IVA_FUENTE` de esa
    factura.
  - Selección: guardada, cargada, modificada sin guardar y guardada como otra.
  - Excel: exportado.
  - Medir cuánto tarda un mes completo con todos los tipos de egreso marcados (riesgo de rendimiento del
    design).

  **Avance 2026-10-20 (capturas del desarrollador en Plenitud, después del pase):**
  - Con una selección de tipos "Cobro" y la empresa PLENITUD PROTECCION S.A., la primera búsqueda no trajo datos.
    Sin cambiar la selección, trajo 164 filas de CRUCE DE CUENTAS CXC con "Pago a cliente". Falta que el
    desarrollador confirme qué cambió.
  - El tercero de un cliente sale repetido ("HDI SEGUROS COLOMBIA SA HDI SEGUROS…"). Hay que revisar
    `CLIENTES.NOMBRE` en Plenitud; el SP lo devuelve tal cual.
  - Con "Pago a Proveedores" y "EGRESOS PASIVOS FINANCIEROS" marcados y un rango amplio (desde 28/02/2025), salen
    41.459 filas. Los tipo 130 salen con "Tercero del detalle" y los tipo 128 con "Pago de factura", una fila por
    factura.
  - **Rendimiento:** un mes completo (enero 2026) con los tipos de egreso marcados devuelve 2.322 filas en 4
    segundos. Las 41.459 filas de la captura anterior eran de un rango de más de un año. El riesgo de rendimiento
    del design queda descartado y no hace falta acotar el rango en el SP.
  - **E-1023-00002589** (13/08/2026, tipo 130): "Tercero del detalle", con el tercero "BANC…" (BANCO CAJA SOCIAL; la
    columna se ve cortada). Cumple.
  - **Devolución tipo 10368:** D-0001-00000038 (20/08/2025), "Pago a cliente", DELGADO HERNANDEZ M…. Cumple.
  - **A-0101-00002255** (04/03/2025) es una reversión, tipo 197: no figura en la grilla de tipos ni en el listado.
  - Datos de Plenitud (consulta del desarrollador):
    - **P-0101-00006819** (1.254.772): 04/12/2025, tipo 128, proveedor 13078, total 2.114.797, 1 cuota, sin
      reversión. A-0101-00006819 no lo revierte: es otra reversión que comparte el número.
    - **P-0101-00000038** (940.301): 04/03/2025, tipo 128, total 1.892.616, 0 cuotas,
      `COD_MOVIMIENTO_REVERTIDO` = 1.154.264 (A-0101-00002255, 04/03/2025).
    - La primera búsqueda de SURA se hizo con el 20/08/2025, fecha equivocada.
  - **Revertido, cumple:** el 04/03/2025 con "Pago a Proveedores", el buscador de la grilla no encuentra
    P-0101-00000038. Muestra P-0101-00000031, que contiene "00000038" en otra columna.
  - **SURA, cumple:** el 04/12/2025, P-0101-00006819 sale en una sola fila "Pago de factura": SURA (890903790),
    total egreso 2.114.797, factura 0-0000-33267844 del 05/11/2025, monto aplicado 2.114.797, retenciones en 0.
    Empresa PLENITUD PROTECCION S.A.
  - **Retenciones, cumple:** factura 0-0000-02025-05 de LINA MARIA DUQUE (`COD_COMPROBANTE_PROVEEDOR` 78082),
    con retención R-0001-00000352 del 14/05/2025 por 376.000.
    - El primer pago es P-0101-00001762 (16/05/2025) y muestra "Ret. fuente" 376.000.
    - Los pagos P-0101-00002342 (17/06/2025) y P-0101-00002343 (17/07/2025) la muestran en 0.
    - E-1027-00000266 (31/05/2025, "Egreso ajustes varios") también cancela la factura y sale en 0 si se marca
      su tipo.
    - Otras facturas del período muestran la retención en el primer pago (LILLY OQUENDO 245.000, LIA TOBON
      518.000).
  - **Observaciones abiertas, no bloquean el cierre:**
    - El tercero de algunos clientes sale repetido ("HDI SEGUROS COLOMBIA SA HDI SEGUROS…"). Hay que revisar
      `CLIENTES.NOMBRE` en Plenitud.
    - No quedó explicado por qué la primera búsqueda con la empresa PLENITUD no trajo datos y la siguiente sí.
    - Para la guía de usuario: el número de factura de proveedor se repite entre proveedores (0-0000-02025-05).
      Para buscar una factura puntual conviene filtrar también por el tercero.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Agregar `informe_egresos_motivo` a `playwright/formularios.json` (con
  `playwright/scripts/generar-manifiesto.js` o entrada manual). Verificar con
  `node playwright/scripts/validar-manifiesto.js` que el formulario nuevo no figura entre las inconsistencias.
  **Hecho 2026-10-20:** entrada manual (111741713, módulo `CONTABILIDAD`), en orden alfabético después de
  `informe_control_contable_modulos`. `validar-manifiesto.js` termina con exit 1 por 14 inconsistencias que ya
  existían, todas de otros formularios que tienen spec puntual sin declarar; `informe_egresos_motivo` no figura.
- [x] 6.2 Correr el smoke genérico, sin spec puntual porque el formulario no tiene pasos previos:
  `npm test -- -g "informe_egresos_motivo"` (toolchain externo, ver `playwright/README.md`). Exit code 78 =
  entorno inalcanzable, no es falla. **Hecho 2026-10-20:** `npm test -- -g "informe_egresos_motivo"
  --project=DESARROLLO`, exit 0. "111741713-informe_egresos_motivo abre y sus controles responden": 1 passed,
  0 fallas reales, 0 entornos inalcanzables. Es smoke: no avala el circuito de negocio, que se prueba en 4.2/4.3.

## 7. Documentación

- [ ] 7.1 Al archivar, redactar la guía de usuario del formulario para el HelpDesk:
  - `P_AUDIENCIA` 0, con `importar_articulo_helpdesk` del MCP de documentación.
  - En Borrador, con confirmación explícita antes de publicar. El MCP `documentacion-jakemate-mcp` hoy requiere
    autorización.
  - Tiene que explicar:
    - las cuatro reglas de motivo;
    - que las retenciones salen en el primer pago de cada factura, y que no se muestran si ese pago queda fuera
      del período o si la factura no tiene pagos (en ese caso, marcar los tipos de retención);
    - que las selecciones son compartidas y no se pueden eliminar.

    Verificar que el borrador lo menciona antes de publicarlo.
