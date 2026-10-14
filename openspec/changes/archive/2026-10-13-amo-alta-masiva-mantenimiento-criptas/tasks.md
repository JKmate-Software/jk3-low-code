## 1. Verificaciones previas (solo lectura)

- [ ] 1.1 **A cargo del desarrollador, antes de aplicar en Tepic** (Tepic no es accesible desde este
  repo, que solo tiene el MCP `jk3-DESARROLLO`). Se ejecuta como primer paso de la tarea 6.1.
  Verificar en **Tepic** los datos que usan los SP:
  - el `COD_ESTADO_PROPUESTA` de NORMAL en `ESTADOS_PROPUESTAS` (en DESARROLLO es el 2);
  - que las criptas finalizadas se alcanzan por `CONTRATOS_PARCELAS` → `CONTRATOS` → `PROPUESTA`;
  - cuántas tienen fila en `PRE_CONTRATOS_ARTICULOS` para esa parcela;
  - que la lista de precios de las plantillas de mantenimiento tiene precio para sus artículos
    (`CAT_CUOTAS_SERVICIOS.COD_SERVICIO`).

  Anotar los resultados en esta tarea. Los scripts usan NORMAL = 2 (el código de DESARROLLO) con un
  comentario. Si en Tepic es otro, se ajusta el script antes de aplicarlo allá (design.md,
  Decisión 7).

  **Resultados en Tepic (informados por el desarrollador):**
  - 2026-09-30: NORMAL = 2 en `ESTADOS_PROPUESTAS`, igual que en DESARROLLO. Los scripts no se
    ajustan.
  - Pendientes: el conteo de criptas finalizadas con contrato NORMAL y con precontrato, y los
    precios de lista de las plantillas anuales. En DESARROLLO, las 7 plantillas anuales tienen
    precio de lista vacío o en 0.
- [x] 1.2 Leer el SP del proceso anual de generación de cuotas de mantenimiento (el que ejecuta
  `abm/gen_cuotas_per_mantenimiento`; candidatos: `GENERAR_CUOTAS_PERIODICAS`,
  `BATCH_GENERAR_CUOTAS_PERIODICAS`) con `extract_ddl`. Confirmar tres cosas:
  - que no exige `COD_MEDIO_COBRO`;
  - de dónde toma el importe (`CONFIG_CUOTAS_PERIODICAS.IMPORTE`, `CUOTAS_PERIODICAS_SERVICIOS`,
    `USAR_PRECIOS_CATEGORIA`);
  - cómo numera la próxima cuota si ya existe la cuota 1 del año anterior.

  Si alguna es incompatible con design.md (Decisión 5), **frenar y consultar al desarrollador** antes
  de escribir los SP. Anotar lo encontrado en esta tarea.

  **Resultado (DESARROLLO, 2026-09-30):** el proceso anual es `GENERAR_CUOTAS_PER_GRAL` (webservice
  homónimo), que recorre las configuraciones con estado de deuda activo y llama a
  `GENERAR_CUOTAS_PERIODICAS(COD_CONFIGURACION, FECHA_HASTA_EMISION)` por cada una.
  - `COD_MEDIO_COBRO`: ninguno de los dos SP lo lee. Compatible.
  - Numeración: la próxima cuota es `MAX(CUOTA) + 1` (cuota 2) y arranca en
    `FECHA_HASTA + 1` de la última cuota no anulada (01/01 del año siguiente). Sin cuotas, arranca en
    `FECHA_INICIO`. Compatible.
  - Importe: **INCOMPATIBLE**. Con `USAR_PRECIOS_CATEGORIA = 1` usa
    `SUM(CAT_CUOTAS_SERVICIOS.IMPORTE)` vigente a la fecha de la cuota, y solo si eso da 0 cae a
    `CONFIG_CUOTAS_PERIODICAS.IMPORTE`. `CONFIG_CUOTAS_PER_FECHAIMPORTE` se usa únicamente con
    `USAR_PRECIOS_CATEGORIA = 0`. Las 12 plantillas de `PROC_GET_PLANTILLAS_CAT_CUO_MAN(NULL)` tienen
    `USAR_PRECIOS_CATEGORIA = 1`. Si se copia la plantilla (Decisión 5), la cuota anual sale del
    precio de categoría y no del de lista con el que se calculó el proporcional. En las categorías
    444 y 446, el servicio `MANT` no tiene precio en la lista 14.
  - Además: la plantilla ofrece opciones mensuales (576, 577) y semestrales (445, 446). El
    proporcional anual de la Decisión 9 solo tiene sentido con periodicidad anual.

  **Resuelto con el desarrollador (2026-09-30):** la fuente del precio es la lista de precios del
  artículo, también para las cuotas siguientes: la configuración se graba con
  `USAR_PRECIOS_CATEGORIA = 0` (design.md, Decisión 5). Solo se aceptan plantillas anuales (design.md,
  Decisión 10).
- [x] 1.3 Leer el evento `BTN_GENERAR_CLICK` de `abm/alta_cuotas_periodicas_mant` (111741591) para ver
  de dónde toma `COD_USUARIO` en JS, y usar el mismo mecanismo en la tarea 4.3. Anotar la expresión
  exacta.

  **Resultado:** la variable global `_cod_usuario` (`COD_USUARIO: _cod_usuario`). El combo `PLANTILLA`
  del alta individual usa el dataset `SELECT COD_PLANTILLA_CUOTA_PERIODICA,NOMBRE FROM
  PROC_GET_PLANTILLAS_CAT_CUO_MAN(NULL)`, con `CAMPO_CLAVE_DATASET = COD_PLANTILLA_CUOTA_PERIODICA` y
  `CAMPO_DESC_DATASET = NOMBRE`.

## 2. Stored procedures (scripts en pendientes)

- [x] 2.1 Escribir el script en
  `db-scripts/mantenimiento_criptas/pendientes/PRV_GET_CRIPTA_INI_MANT.sql`: el SP privado con la
  regla de candidata (design.md, Decisiones 6 y 7, con NORMAL = 2 comentado), la validación de
  plantilla anual (Decisión 10) y el precio anual de lista (spec, "Primer cargo proporcional"), con
  encabezado Nombre / Descripción / Última modificación / Precondiciones /
  Postcondiciones. Revisar con `get_indices` que existan índices sobre
  `COSTOS_PARCELAS.COD_PARCELA` y `CONTRATOS_PARCELAS.COD_PARCELA`, y anotarlo en el script. Se
  verifica cuando el script existe y todos sus identificadores tienen 31 caracteres o menos.
- [x] 2.2 Escribir el script en
  `db-scripts/mantenimiento_criptas/pendientes/PROC_LIST_CRIPTAS_INI_MANT.sql`: firma y salidas de
  design.md (Decisión 2), con el contrato `RESULTADO`/`MENSAJE_ERROR` y el cálculo de `PRIMER_CARGO`
  (Decisión 9). Se verifica cuando el script existe y usa `PRV_GET_CRIPTA_INI_MANT` para la regla.
- [x] 2.3 Escribir el script en
  `db-scripts/mantenimiento_criptas/pendientes/PROC_INS_MANT_CRIPTAS_MASIVO.sql`:
  - parseo del BLOB CSV (Decisión 3);
  - un bloque `WHEN ANY` por línea, con las validaciones y los motivos de la Decisión 4;
  - las escrituras de la Decisión 5, con `USAR_PRECIOS_CATEGORIA = 0`;
  - la exclusión por `TR_PRE_CONTRATOS_ARTICULOS_BI` (Decisión 4);
  - el rechazo de cabecera por plantilla no anual (Decisión 10);
  - el contrato `RESULTADO`/`MENSAJE_ERROR` por línea.

  Se verifica cuando el script existe y ninguna escritura queda fuera del bloque de la línea.
- [x] 2.4 Mostrarle los tres scripts al desarrollador y esperar su confirmación explícita. Con la
  confirmación, aplicarlos en DESARROLLO en el orden 2.1 → 2.2 → 2.3 y mover cada archivo a
  `db-scripts/mantenimiento_criptas/aplicados/` con prefijo `AAAAMMDD-`. Se verifica con
  `search_objects("CRIPTA")`: tienen que aparecer los tres SP.
- [x] 2.5 Probar `PROC_LIST_CRIPTAS_INI_MANT` con `query_database` (es solo lectura): con una plantilla
  válida devuelve filas o un conjunto vacío. Con una plantilla inexistente, y con una no anual (por
  ejemplo la 576), devuelve una sola fila con `RESULTADO = 0`. `PROC_INS_MANT_CRIPTAS_MASIVO` escribe datos, así que no se prueba con el
  agente: lo prueba el desarrollador en la tarea 6.

- [x] 2.6 Corrección del desarrollador (2026-10-01): contrato de venta activo por
  `ESTADOS_CONTRATOS.ACTIVO = 1` y sin precontratos (design.md, Decisiones 4, 6 y 7). Aplicar, en
  DESARROLLO y en Tepic y en este orden, `pendientes/PROC_INS_MANT_CRIPTAS_MASIVO.sql` (v3) y después
  `pendientes/PRV_GET_CRIPTA_INI_MANT.sql` (v2). `PROC_LIST_CRIPTAS_INI_MANT` no cambia. Se verifica
  en DESARROLLO con `RDB$PROCEDURE_SOURCE` (la v2 del privado lee `ESTADOS_CONTRATOS`) y moviendo los
  archivos a `aplicados/` con sufijo de versión.
- [x] 2.7 Corrección del desarrollador (2026-10-01): `PROC_LIST_CRIPTAS_INI_MANT` v3. El número de
  ubicación se compara como número (si no es numérico o está vacío, cuenta como 0) y el rango
  numérico también filtra sin letras. Los parámetros no cambian y el webservice no se toca.
  - DESARROLLO: aplicada por el desarrollador y verificada el 2026-10-05 con
    `RDB$PROCEDURE_SOURCE`, que contiene `V_FILTRO_NRO`. El script está en
    `aplicados/20261005-PROC_LIST_CRIPTAS_INI_MANT-v3.sql`.
  - Tepic: aplicada por el desarrollador el 2026-10-05 (informado por el desarrollador; no se
    verifica desde este repo, que no tiene acceso a Tepic).

## 3. Webservices y dependencias

- [x] 3.1 Crear y linkear al formulario 111741704, con `crear_webservice_desde_procedure`, los
  webservices `PROC_LIST_CRIPTAS_INI_MANT` y `PROC_INS_MANT_CRIPTAS_MASIVO`. Se verifica con
  `listar_webservices_del_formulario("111741704")` y con `dependencias/dependencias.json`.
- [x] 3.2 Revisar con `consultar_parametros_webservice` los nombres y tipos reales de los parámetros
  (el gotcha `P_` de jk3-javascript-conventions). `P_LINEAS` tiene que quedar como `Text` y las
  fechas como `Date`. Anotar los nombres exactos para la tarea 4.

## 4. Formulario abm/mantenimiento_criptas (111741704)

- [x] 4.1 Crear con `crear_control`, sin tocar el nombre, la categoría ni los módulos del proceso:
  - los filtros: `FILTRO_MANZANA` (combo, dataset sobre `MANZANA`), `FILTRO_UBIC_LETRA_DESDE`,
    `FILTRO_UBIC_NRO_DESDE`, `FILTRO_UBIC_LETRA_HASTA`, `FILTRO_UBIC_NRO_HASTA`,
    `FILTRO_FECHA_CONS_DESDE`, `FILTRO_FECHA_CONS_HASTA` y `BTN_BUSCAR`;
  - la cabecera: `PLANTILLA` (combo con el dataset filtrado a plantillas anuales de design.md,
    Decisión 10),
    `FECHA_INICIO` y `CHK_INICIAR_ANIO_SIGUIENTE`;
  - los botones `BTN_TODAS`, `BTN_NINGUNA` y `BTN_GENERAR`.

  Anchos solo con `RESPONSIVE`, según el mockup de la tarea 6199.
- [x] 4.2 Crear `GRILLA_CRIPTAS` con `crear_control` y sus columnas con `agregar_columna_grilla`:
  `CONTRATO`, `CLIENTE`, `UBICACION`, `FECHA_CONSTRUCCION`, `PRECIO_ANUAL` y `PRIMER_CARGO`
  (editable), más `COD_PARCELA` y `COD_PROPUESTA` ocultas.
- [x] 4.3 Crear con `crear_evento_formulario` el evento `SCRIPT`, con las funciones de búsqueda,
  limpieza de la grilla, armado del BLOB CSV, generación y resumen (design.md, Decisión 8). También
  el `onLoad`: fecha de inicio por defecto (hoy) y grilla en `modoMultiseleccion`.
- [x] 4.4 Crear con `crear_evento_control` los clicks de `BTN_BUSCAR`, `BTN_TODAS`, `BTN_NINGUNA` y
  `BTN_GENERAR`, más los change de `PLANTILLA`, `FECHA_INICIO` y `CHK_INICIAR_ANIO_SIGUIENTE`
  (limpian la grilla). Cada evento solo llama a funciones de `SCRIPT`.
- [x] 4.5 Llamar a `compilar_y_previsualizar("111741704")`, esperar `exitoso: true` y releer en frío
  `form.json` y `form.html`, buscando cada ID de las tareas 4.1 y 4.2. Cada control tiene que
  aparecer con su tag esperado (combo, input date, checkbox, grilla con sus columnas) y los eventos
  tienen que figurar en `eventos/`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Agregar a `playwright/formularios.json` la entrada de 111741704 (`mantenimiento_criptas`),
  con los mismos campos que las demás (`excluirDelRitualGenerico: false`, `specPuntual: null`). El
  smoke genérico lo cubre: no hace falta un spec propio. Correr `npm test -- -g "mantenimiento_criptas"`
  con el toolchain aparte de `playwright/README.md` (nunca `npm install` en `playwright/`) y pegar el
  resultado. Un verde solo significa que el formulario abre y sus controles responden: no es un aval
  del circuito.

  **Resultado (DESARROLLO, 2026-10-05):** `1 passed`, exit 0
  (`npm test -- _smoke.spec.js -g "mantenimiento_criptas" --project=DESARROLLO`).
  - Se corrió solo `_smoke.spec.js`: sin el filtro de archivo, la corrida se corta al cargar
    `specs/visualizacion_datos_contratos_ss2.spec.js` (`TypeError: loadConfig is not a function`),
    que no tiene que ver con este change.
  - La primera corrida falló en `FILTRO_FECHA_CONS_DESDE` con "Malformed value". El helper escribía
    `01/01/2025` (formato del datepicker, tipo de control 27) y los tres campos de fecha de este
    formulario son nativos, `<input type="DATE">` (tipo 18), que solo aceptan ISO. Se corrigió
    `playwright/helpers/smoke.js` para usar `2025-01-01` en los inputs de fecha nativos.

## 6. Verificación manual (Tepic)

- [ ] 6.1 El desarrollador corre en Tepic las verificaciones de la tarea 1.1 (y ajusta el código de
  NORMAL si no es 2). Después aplica los scripts en Tepic (Migration Plan, paso 4) y prueba el circuito
  con datos reales en una transacción que después revierte. Tiene que confirmar, con captura o con
  una descripción explícita de lo que vio, cada escenario de la spec:
  - que se listan solo las criptas finalizadas con contrato activo (`ESTADOS_CONTRATOS.ACTIVO = 1`)
    y sin mantenimiento iniciado;
  - el proporcional de 4.000,00 (20/09 con anual 12.000,00) y que se puede editar;
  - que con "Iniciar el año siguiente" no se crea ninguna cuota;
  - que cada línea procesada queda con la configuración al 01/01 del año
    siguiente sin medio de cobro y una sola cuota sin comprobante;
  - la exclusión por duplicado, con su motivo en el resumen;
  - que la grilla se refresca sin las criptas procesadas.
- [ ] 6.2 Con el desarrollador, correr el proceso anual (`abm/gen_cuotas_per_mantenimiento`) sobre
  una configuración creada en 6.1, en la misma transacción revertible, y confirmar que genera la
  cuota del año siguiente sin error con el medio de cobro vacío, y por el precio de lista grabado en
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` (spec, "Compatibilidad con el proceso
  anual de cuotas").
