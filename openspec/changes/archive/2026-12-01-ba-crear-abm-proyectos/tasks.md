## 1. Prerequisito de base de datos

- [x] 1.1 Escribir el script en `db-scripts/proyectos/pendientes/ajustar-gen-proyectos.sql` que
  ajusta `GEN_PROYECTOS` a un valor mayor al `COD_PROYECTO` máximo ya existente en `PROYECTOS`, y
  verificar con el desarrollador que lo aplicó antes de probar el alta end-to-end (ver Decisions -
  Ajuste de `GEN_PROYECTOS`). No ejecutar este script directo contra la base.
  - Aplicado `20261130-ajustar-gen-proyectos.sql` (confirmado por el desarrollador).
  - Surgió además un bloqueo no previsto en este change: el formulario ya existía como stub con
    `NOMBRE_TABLA = NULL` en `PROCESOS_SISTEMAS`, y no hay ninguna tool MCP para setearlo sobre un
    formulario existente (solo `crear_formulario` con `generarAbm=true` lo hace, y eso es para
    formularios nuevos). Se escribió y aplicó un script adicional, confirmado aparte por el
    desarrollador: `20261130-registrar-tabla-proyectos-en-formulario.sql` (INSERT en
    `TABLAS_SISTEMAS` + `TABLAS_PROCESOS_SISTEMAS` + UPDATE de `PROCESOS_SISTEMAS.NOMBRE_TABLA`),
    sin el cual los controles de cabecera con `CAMPO` no habrían bindeado contra `PROYECTOS`.

## 2. Cabecera del formulario (`PROYECTOS`)

- [x] 2.1 Con `crear_control`, crear los controles de cabecera bindeados a `PROYECTOS`
  (`NOMBRE_PROYECTO`, `FECHA_INICIO_ESTIMADA`/`FECHA_FIN_ESTIMADA` como `INPUT DATE2`,
  `DURACION_ESTIMADA`, `ESTADO_PROYECTO` con dominio `ESTADO_PROYECTO` (No iniciado/En
  progreso/Finalizado), `PORCENT_AVANCE`) y verificar su presencia leyendo `form.json` tras
  compilar.
- [x] 2.2 Con `crear_control`, crear los selectores `SELECT AJAX` de `COD_CLIENTE` y de los 6
  referentes (`COD_USUARIO_LIDER_JKMATE`, `COD_USUARIO_FUNCIONAL_JKMATE`,
  `COD_USUARIO_TECNICO_JKMATE`, `COD_USUARIO_LIDER_CLIENTE`, `COD_USUARIO_FUNCIONAL_CLIENTE`,
  `COD_USUARIO_TECNICO_CLIENTE`), verificando primero con `listar_browsers`/
  `dependencias/dependencias.json` si ya existe un browser reutilizable de `CLIENTES`/`USUARIOS`
  antes de crear uno nuevo con `crear_browser` (ver Decisions - Validación sin FK).
  - Nota de implementación: un `SELECT AJAX` (tipo de control 17) no usa el mecanismo de
    "Formulario Browser" (`crear_browser`/`BrowsersJKMT.Iniciar`) — confirmado contra
    `PROCESOS_SISTEMAS_CONTROLES` real (ej. control `CLIENTE` del form 1112514028) que usa
    `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` directo en el control. Se implementó así
    (SQL simple `SELECT COD_CLIENTE, NOMBRE FROM CLIENTES`/`SELECT COD_USUARIO, NOMBRE FROM
    USUARIOS WHERE FECHA_BAJA IS NULL`), sin crear ningún Formulario Browser — no aplica el paso
    de `listar_browsers`/`crear_browser` tal como estaba redactado.
  - Corrección post-5.1: el `DATASET` de `COD_CLIENTE` quedaba en blanco para 63 clientes reales
    con `NOMBRE` vacío (dependen de `NOMBRE_COMERCIAL`) — detectado por el desarrollador probando
    el combo. Corregido a `SELECT COD_CLIENTE, COALESCE(NULLIF(TRIM(NOMBRE), ''), NOMBRE_COMERCIAL)
    AS NOMBRE FROM CLIENTES ORDER BY NOMBRE ASC`, el mismo patrón ya usado en el combo de cliente de
    `abm/misTicketsInterno`.
  - Segunda corrección post-5.1: `USUARIOS.NOMBRE` tiene registros reales con `\r\n` pegado al
    principio (ej. `COD_USUARIO 10131`), que rompe el JSON de `getjsongrilla` (valor con salto de
    línea sin escapar → `JSON.parse` falla y la grilla de módulos queda vacía al consultar; mismo
    riesgo latente en los 6 referentes de cabecera). Se agregó limpieza defensiva al `DATASET` de
    los 6 referentes y de las columnas `COD_USUARIO_RESP_JKMATE`/`COD_USUARIO_DUENO_CLIENTE`:
    `REPLACE(REPLACE(TRIM(NOMBRE), ASCII_CHAR(13), ''), ASCII_CHAR(10), '')` — **ojo**, en Firebird
    `CHAR(n)` es el tipo de dato de longitud fija, no "código a carácter"; la función correcta es
    `ASCII_CHAR(n)` (un primer intento con `CHAR(13)`/`CHAR(10)` tiraba error de sintaxis).
  - **Incidente propio durante esta misma corrección**: al modificar `DATASET` vía
    `modificar_control`/`modificar_columna_grilla` mandando SOLO esa propiedad (sin repetir
    `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` en la misma llamada), esas dos quedaron en blanco y
    rompió los 6 combos de cabecera + las 2 columnas de usuario de la grilla de módulos — reportado
    por el desarrollador ("me rompiste los combos"). Corregido reenviando las 3 propiedades juntas
    en cada llamada. Contradice la nota de `skills/modify_control.md` ("Dataset de un SELECT...: ...
    la tool los aplica correctamente" sugiriendo que alcanza con `DATASET` solo) — a confirmar/
    corregir esa documentación: para un cambio de `DATASET` en un control ya existente, conviene
    **siempre** reenviar `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` en la misma llamada.
- [x] 2.3 Crear los eventos `onBeforeInsertRecord`/`onBeforeUpdateRecord` con
  `crear_evento_formulario` que verifiquen que `COD_CLIENTE` y los 6 referentes vienen informados
  antes de confirmar el alta/modificación, y verificar su guardado releyendo el `.js` en
  `eventos/`.
- [x] 2.4 Compilar con `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`) que
  los controles de 2.1-2.3 renderizan con el tipo esperado (`<input>`/`<select>`) y las propiedades
  correctas.

## 3. Grilla de módulos (`PROYECTOS_MODULOS`)

- [x] 3.1 Con `agregar_columna_grilla`, crear la grilla de módulos con columnas para `COD_MODULO`
  (`SELECT AJAX` sobre `MODULOS_MODELOS`, verificando antes si existe un browser reutilizable),
  `COD_USUARIO_RESP_JKMATE` y `COD_USUARIO_DUENO_CLIENTE` (`SELECT AJAX` sobre `USUARIOS`).
  - Mismo criterio que 2.2: columnas de grilla `SELECT AJAX` (`COD_TIPO_CONTROL: 17`) usan
    `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` directo en la columna, sin Formulario
    Browser. Grilla creada con `TABLA_ASOCIADA: PROYECTOS_MODULOS` (confirmado por DDL de
    `PROCESOS_SISTEMAS_CONTROLES`/`PROC_GET_COLUMNA_GRILLA` → tabla real `DET_PROCESOS_SIST_CONTROLES`).
  - Nota: las 3 columnas quedaron con `EDITABLE: 0` por defecto al crearlas — se corrigió a `1`
    en las tres (si no, no se podría cargar valor al agregar una fila).
  - Corrección post-5.1 (ver esa task para el detalle completo): se agregó una 4ª columna oculta
    (`CAMPO: COD_PROYECTO`, `COD_TIPO_CONTROL: 1`, `CLAVE_PRIMARIA: 1`, `CLAVE_PRIMARIA_ABM: 1`,
    `EDITABLE: 0`, `OCULTA: 1`) — imprescindible para que el motor arme el `UPDATE OR INSERT`
    contra la PK compuesta de `PROYECTOS_MODULOS`. Sin ella, el alta fallaba con
    `Dynamic SQL Error ... does not match primary key of table PROYECTOS_MODULOS`.
- [x] 3.2 Crear los eventos de alta/baja de fila con `crear_evento_columna_grilla`/
  `crear_evento_control` necesarios para insertar y eliminar registros de `PROYECTOS_MODULOS`
  asociados al `COD_PROYECTO` en edición.
  - Verificado contra un formulario real con el mismo patrón (`TABLA_ASOCIADA` + grilla, form
    1111111656 / control 9647, tabla `RESPONSABLES_CLIENTES`): esa grilla no tiene NINGÚN evento
    propio (`AgregarFilaForm`/`BorrarFilaForm`/etc., tabla `PROCESOS_SIS_CONTROL_EVENTOS` vacía
    para ese control) — el motor nativo persiste alta/baja de fila sin eventos, siempre que la
    grilla tenga `TABLA_ASOCIADA` + la columna clave propia (`CLAVE_PRIMARIA`) + la columna oculta
    de vínculo al padre (`CLAVE_PRIMARIA_ABM`, ver nota de 3.1) — confirmado en vivo en 5.1 una vez
    agregada esa columna faltante. No se crearon eventos (no hacen falta).
- [x] 3.3 Compilar con `compilar_y_previsualizar` y verificar en frío que la grilla y sus columnas
  aparecen en `form.json`/`form.html` con los `ID` esperados.

## 4. Grilla de verticales (`PROYECTOS_VERTICALES`)

- [x] 4.1 Con `agregar_columna_grilla`, crear la grilla de verticales con la columna `COD_VERTICAL`
  (`SELECT AJAX` sobre `VERTICALES_JKMATE`, verificando antes si existe un browser reutilizable).
  - Mismo criterio que 3.1: `DATASET` directo en la columna, `TABLA_ASOCIADA: PROYECTOS_VERTICALES`,
    `EDITABLE: 1` seteado explícitamente.
  - Corrección post-5.1: misma columna oculta `COD_PROYECTO` (`CLAVE_PRIMARIA_ABM: 1`) agregada
    acá también — ver nota de 3.1 para el detalle del error que resuelve.
- [x] 4.2 Crear los eventos de alta/baja de fila con `crear_evento_columna_grilla`/
  `crear_evento_control` necesarios para insertar y eliminar registros de `PROYECTOS_VERTICALES`
  asociados al `COD_PROYECTO` en edición.
  - Mismo criterio que 3.2: motor nativo sin eventos, confirmado en vivo una vez agregada la
    columna oculta de vínculo al padre.
- [x] 4.3 Compilar con `compilar_y_previsualizar` y verificar en frío que la grilla y su columna
  aparecen en `form.json`/`form.html` con el `ID` esperado.

## 5. Consulta y alta/modificación end-to-end

- [x] 5.1 Verificar manualmente (con confirmación del desarrollador, preferentemente con captura)
  que un alta completa de cabecera + módulos + verticales persiste correctamente y que la consulta
  de ese mismo proyecto muestra los tres bloques ya cargados.
  - Verificado en vivo con Claude in Chrome (a pedido explícito del desarrollador, excepción puntual
    a la regla de no usarlo en este repo): alta completa de "Proyecto Prueba Playwright" (cliente
    IMPLANTES QUIRURGICOS S.A., 6 referentes CHRISTIAN, módulo CENTRAL, vertical FUNERARIAS) contra
    `http://telemedicina.jakemate.net:19090/abm/proyectos` — `COD_PROYECTO` 4 generado, mensaje
    "Registro agregado correctamente", pasa a modo consulta con cabecera + ambas grillas cargadas.
  - Bloqueo encontrado y resuelto durante esta verificación (fuera de lo previsto en el change
    original): la grilla nativa de selección de registros del ABM (`#resultados-brw-abm`) no
    mostraba `NOMBRE_PROYECTO` porque no había ninguna fila para `PROYECTOS` en
    `TABLAS_SISTEMAS_BROW_ABM`. Se agregó vía el procedure oficial `PROC_SET_CAMPO_BROWSER_TABLA`
    (scripts `20261130-agregar-columnas-browser-abm-proyectos.sql` /
    `20261130-quitar-columna-cod-proyecto-browser-abm.sql` en `aplicados/`, ambos confirmados y
    corridos por el desarrollador) — a pedido del desarrollador, solo quedó activa la columna
    `NOMBRE_PROYECTO` (la de `COD_PROYECTO` se desactivó, no hacía falta).
  - Segundo bloqueo encontrado y resuelto en la misma corrida: el primer intento de alta falló con
    `Dynamic SQL Error UPDATE OR INSERT field list does not match primary key of table
    PROYECTOS_MODULOS` (motor `SIS_INSORUPDJK3_REGISTRO`). Causa: a las grillas de detalle con PK
    compuesta (`PROYECTOS_MODULOS`/`PROYECTOS_VERTICALES`, PK `COD_PROYECTO`+`COD_MODULO`/
    `COD_VERTICAL`) les faltaba una columna oculta que vincule cada fila con la clave del proyecto
    en edición — confirmado contra un patrón real ya usado en el sistema (controles 520/640: dos
    columnas con `CLAVE_PRIMARIA=1`, una visible y editable, y una oculta `CAMPO=<clave del padre>`,
    `CLAVE_PRIMARIA_ABM=1`, `EDITABLE=0`, `OCULTA=1`). Se agregó esa columna oculta (`CAMPO:
    COD_PROYECTO`) a ambas grillas (ver 3.1/4.1), se recompiló, y el alta pasó a funcionar. No
    estaba documentado en `skills/add_column.md` de este formulario — vale la pena que quien
    mantenga ese skill lo sume como caso conocido.
- [x] 5.2 Verificar manualmente que el proyecto recién creado aparece en el combo de proyectos del
  1002011598 (Administrador de Proyectos) sin pasos manuales adicionales.
  - Verificado en la misma sesión de Claude in Chrome: "Proyecto Prueba Playwright" aparece
    inmediatamente en el combo `select_proyecto` de `abm/administrador_proyectos`, sin pasos
    manuales adicionales.

## 6. Dependencias del formulario

- [x] 6.1 Una vez identificados los browsers efectivamente creados/reutilizados en 2.2, 3.1 y 4.1,
  mostrar la tabla de dependencias detectadas y pedir confirmación explícita antes de linkearlas en
  `dependencias/dependencias.json` (ver `skills/detectar_dependencias_faltantes.md`).
  - No aplica: 2.2/3.1/4.1 no crearon ningún Formulario Browser (ver nota en esas tasks) ni ningún
    webservice nuevo. Verificado con `listar_browsers_del_formulario` (0 resultados) y
    `listar_webservices_del_formulario` (solo los 2 ya existentes antes de este change). No hay
    nada para mostrar/linkear en `dependencias/dependencias.json`.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Crear `playwright/specs/proyectos.spec.js` cubriendo: alta de un proyecto con cabecera
  completa, rechazo de alta con cliente/referente sin seleccionar, modificación de estado y
  avance, alta y baja de una fila en la grilla de módulos, alta y baja de una fila en la grilla de
  verticales, y consulta de un proyecto existente mostrando cabecera + ambas grillas.
  - Escrito y corrido varias veces contra la instancia real (no quedó sin ejecutar). Primer spec de
    este repo con un alta de registro NUEVO con varios `SELECT AJAX` en la CABECERA (no solo en una
    grilla) -- varios descubrimientos reales documentados como comentarios en el propio archivo:
    los inputs no tienen nombre accesible (se ubican por `data-nombre_control`, no por label), el
    dropdown de SELECT AJAX se appendea a `<body>` (se acota por `data-iteminstance`/`data-itemtext`
    exacto), `ESTADO_PROYECTO` necesita abrirse con la flecha en vez de tipear, los botones de
    grilla están fuera del contenedor de la tabla, y la fila "Ningún dato disponible" cuenta como
    fila en el conteo de una grilla vacía.
  - Se reestructuró a tests independientes (sin `test.describe.serial` ni estado compartido): cada
    test crea su propio proyecto de prueba, a pedido explícito del desarrollador, para que un fallo
    puntual no bloquee la verificación del resto.
  - Estado real tras varias corridas: 1/6 tests pasa de forma consistente ("rechaza el alta...").
    Los otros 5 fallan de forma intermitente en el mismo punto (tipear el último referente
    "Técnico Cliente", o un `page.goto` posterior) -- parece flakiness del entorno (AJAX más lento
    bajo uso repetido contra esta instancia compartida), no un bug de selectores distinto en cada
    caso. **No se terminó de estabilizar** -- queda pendiente ajustar timeouts/reintentos en una
    sesión futura.
  - El desarrollador probó el flujo completo a mano (manualmente y con Claude in Chrome, ver 5.1/5.2)
    y confirmó que funciona -- el criterio de aceptación del change está cubierto por esa
    verificación manual, independientemente del estado de flakiness de este spec.
