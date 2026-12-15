## 1. Base de datos (scripts en pendientes)

- [x] 1.1 Revisar `db-scripts/mantenimiento_criptas/pendientes/PROC_LIST_CRIPTAS_INI_MANT-v4.sql`:
  respecto de `aplicados/20261005-PROC_LIST_CRIPTAS_INI_MANT-v3.sql`, solo cambian el encabezado y el
  `ROUND(..., 0)` del primer cargo (design.md, Decisión 2). Se verifica con un `diff` contra la v3.
- [x] 1.2 Revisar `db-scripts/mantenimiento_criptas/pendientes/PROC_INS_MANT_CRIPTAS_MASIVO-v4.sql`.
  Respecto de `aplicados/20261001-PROC_INS_MANT_CRIPTAS_MASIVO-v3.sql`, cambian solo estas cosas:
  - el encabezado;
  - `V_FECHA_INI_CONF` (F con primer cargo, A sin él), que pasa a ser el valor de `FECHA_INICIO` y de
    `FECHA_BAJA`;
  - `IMPORTE` = `IIF(V_INICIAR_SIG = 1, precio anual, primer cargo)`.

  `PRIMER_CUOTA`, `CONFIG_CUOTAS_PER_FECHAIMPORTE` y la cuota 1 no cambian (design.md, Decisión 1).
  Se verifica con un `diff` contra la v3.
- [x] 1.3 Revisar `db-scripts/mantenimiento_criptas/pendientes/UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql`,
  con el control previo, el `UPDATE` acotado e idempotente y el rollback comentado (design.md,
  Decisión 3). Se verifica corriendo en DESARROLLO su `SELECT` de control con `query_database`: tiene
  que devolver 0 filas, porque no hay altas masivas en DESARROLLO.
- [x] 1.4 Verificar en DESARROLLO, después de que `jkmate-apply` aplique 1.1 → 1.2 → 1.3 con la
  confirmación del desarrollador:
  - el `RDB$PROCEDURE_SOURCE` de `PROC_LIST_CRIPTAS_INI_MANT` contiene `/ 12, 0)`;
  - el de `PROC_INS_MANT_CRIPTAS_MASIVO` contiene `V_FECHA_INI_CONF`;
  - `PROC_LIST_CRIPTAS_INI_MANT` con una plantilla anual válida devuelve `PRIMER_CARGO` sin
    decimales, o un conjunto vacío.

  **Resultado (DESARROLLO, 2026-10-13):** el desarrollador aplicó los tres scripts a mano, porque
  `firebird-escritura` no estaba conectado. Las dos condiciones de `RDB$PROCEDURE_SOURCE` se
  cumplen. `PROC_LIST_CRIPTAS_INI_MANT(566, '2026-06-01', 0, ...)` devuelve `RESULTADO = 1` con
  `PRIMER_CARGO = 0`, porque en DESARROLLO las plantillas anuales no tienen precio de lista. Los
  scripts quedaron en `db-scripts/mantenimiento_criptas/aplicados/20261013-*.sql`. Para Tepic
  (tarea 6.1) se usan esos mismos archivos.

## 2. Formulario: filtros y carga en serie (abm/mantenimiento_criptas, 111741704)

- [x] 2.1 Quitar los filtros de fecha de construcción con `eliminar_control` sobre
  `FILTRO_FECHA_CONS_DESDE` y `FILTRO_FECHA_CONS_HASTA`. Si `BTN_BUSCAR` queda mal alineado,
  ajustarlo con `modificar_control` (`RESPONSIVE`). Se verifica en la tarea 4.1.
- [x] 2.2 Crear con `crear_control`, en `PANEL_CRIPTAS` y antes de `GRILLA_CRIPTAS`:
  - `PRIMER_CARGO_SERIE`: input numérico, título "Primer cargo para todas", `RESPONSIVE` `col-md-2`;
  - `BTN_APLICAR_PRIMER_CARGO`: botón "Aplicar a todas", `RESPONSIVE` `col-md-2`.

  Si quedan en otro orden, ubicarlos con `mover_control`. Se verifica en la tarea 4.1.
- [x] 2.3 Cambiar `CHK_INICIAR_ANIO_SIGUIENTE` con `modificar_control`:
  - `TITULO` = "Sin primer cargo (empieza el año siguiente)";
  - `AYUDA` = "El mantenimiento empieza el 01/01 del año siguiente, sin primer cargo." (respaldo de
    la leyenda dinámica, design.md, Decisión 5).

  Se verifica en la tarea 4.1.

## 3. JS (eventos)

- [x] 3.1 Editar `eventos/111741704-FORM_SCRIPTS.js`. El JS tiene que seguir
  `jk3-javascript-conventions`: `var`, jQuery y `BSAlert`.
  - Quitar `P_FECHA_CONS_DESDE` y `P_FECHA_CONS_HASTA` de `MANT_CRIPTAS_parametrosBusqueda`
    (design.md, Decisión 7).
  - Agregar `MANT_CRIPTAS_cabeceraCambiada()`: si hay `MANT_CRIPTAS_ultimaBusqueda` y la cabecera es
    válida, repite la búsqueda con los filtros de la última búsqueda y la cabecera nueva (sin aviso de
    vacío). Si no, limpia la grilla (design.md, Decisión 4).
  - Agregar `MANT_CRIPTAS_actualizarLeyenda()` (design.md, Decisión 5).
  - Agregar `MANT_CRIPTAS_aplicarPrimerCargo()`: valida el importe con `MANT_CRIPTAS_importe` (> 0),
    pone `PRIMER_CARGO` en todas las filas de `FuncionesGrillas.data(...).filas` y rellena la grilla
    en modo edición (design.md, Decisión 6).
  - Habilitar o deshabilitar `PRIMER_CARGO_SERIE` y `BTN_APLICAR_PRIMER_CARGO` según la casilla.

  Se verifica releyendo el archivo: ninguna función usa `alert`, `fetch` ni variables implícitas.
- [x] 3.2 Editar los eventos de cabecera para que llamen a `MANT_CRIPTAS_cabeceraCambiada()` en
  lugar de `MANT_CRIPTAS_limpiarGrilla()`:
  - `eventos/111741704-1117412328-PLANTILLA_ONSELECTITEM.js`;
  - `eventos/111741704-1117412330-CHK_INICIAR_ANIO_SIGUIENTE_CHANGE.js`;
  - el `change` de `FECHA_INICIO` en `eventos/111741704-FORM_onLoad.js`. Ese `change` también llama
    a `MANT_CRIPTAS_actualizarLeyenda()`, y `onLoad` la llama una vez al cargar.

  Se verifica releyendo los tres archivos.
- [x] 3.3 Crear con `crear_evento_control` el click de `BTN_APLICAR_PRIMER_CARGO`, que solo llama a
  `MANT_CRIPTAS_aplicarPrimerCargo()`. Se verifica cuando el archivo aparece en `eventos/` y en
  `eventos/eventos.json`.

## 4. Compilación y verificación en DESARROLLO

- [x] 4.1 Llamar a `compilar_y_previsualizar("111741704")`, esperar `exitoso: true` y releer en frío
  `form.json` y `form.html`:
  - no hay ningún `FILTRO_FECHA_CONS_DESDE` ni `FILTRO_FECHA_CONS_HASTA`;
  - `PRIMER_CARGO_SERIE` es un `<input>` y `BTN_APLICAR_PRIMER_CARGO` es un `<button>`, dentro de
    `PANEL_CRIPTAS`;
  - `CHK_INICIAR_ANIO_SIGUIENTE` tiene el título y la ayuda nuevos.
- [x] 4.2 Verificar en la vista previa de DESARROLLO (`capturar_vista_previa_formulario` o el
  navegador) que la leyenda de `CHK_INICIAR_ANIO_SIGUIENTE` muestra "01/01/<año siguiente>" y cambia
  al cambiar `FECHA_INICIO`. El circuito con datos no se prueba en DESARROLLO porque no hay criptas
  candidatas (design.md del change anterior, Riesgos).

  **Resultado (DESARROLLO, 2026-10-13, capturas del desarrollador):** con 13/10/2026 la leyenda dice
  "El mantenimiento empieza el 01/01/2027, sin primer cargo." y con 01/03/2024 dice "…01/01/2025…".
  Sí hay una cripta candidata en DESARROLLO: la parcela 7-32-010239 (MANZANA 7, contrato 22374), con
  precio de lista 0.
- [x] 4.3 Confirmar que la función de la tarea 3.1 vuelve a llenar la grilla sin error con filas de
  `FuncionesGrillas.data(...).filas`: recibe filas ya pintadas, con propiedades internas como
  `_valores`. Se prueba en Tepic, en la tarea 6.1, con la consola del navegador abierta. Si falla, se
  rearma cada fila solo con las columnas del SP (design.md, Decisión 6) y se repite la tarea 4.1.

  **Resultado (DESARROLLO, 2026-10-13, capturas del desarrollador, con la cripta 7-32-010239):**
  - "Aplicar a todas" con 919 vuelve a llenar la grilla y la fila muestra el importe. Se corrigió que
    lo mostrara como "919.00" (`Number(importe)`) y se recompiló.
  - Con la casilla tildada, la grilla se vuelve a cargar sola con `PRIMER_CARGO` 0, y el input y el
    botón quedan deshabilitados. Al destildarla se habilitan.
  - Al generar, la línea queda excluida con "Sin precio en la lista de precios.", que es lo esperado
    con precio 0.

  La copia en varias páginas y la generación con precio real quedan para la tarea 6.1 (Tepic).

## 5. Diagnóstico del alert "error" de la consulta general

- [x] 5.1 **A cargo del desarrollador, en Tepic.**
  1. Abrir `abm/consultageneralcliente` (1002011519) con el cliente 133253 (DE LA CRUZ LOMA PATRICIA)
     y las herramientas de desarrollo abiertas (F12 > Network).
  2. Anotar en esta tarea qué llamadas a webservices responden con error y con qué mensaje.
     Candidatos, porque leen lo que escribe el alta masiva: `consCredCuoperPar`, `getCuotasPerPar`,
     `GET_MENSAJES_X_CLIENTE`, `PROC_GET_MENSAJESCLIE_X_CLIE` y `ObtenerAlertaMensaje`.
  3. Repetir después de la tarea 6.1, con la corrección de datos aplicada.
  4. Si el error sigue y la causa está en un SP compartido, abrir otro change. Si está en lo que
     escribe `PROC_INS_MANT_CRIPTAS_MASIVO`, sumar la corrección acá con `jkmate-update`.

  **Resultado (Tepic, 2026-10-13, capturas del desarrollador):**
  - El alert "error" sale de `alert(error)` en el callback de error de los webservices de la consulta
    general. Se capturó dos veces:
    - con DE LA CRUZ LOMA PATRICIA hubo 3 `POST /webservice/wsmetodo` con 500, sin el nombre del
      webservice;
    - con ACEVEDO REINA ILIANA DE JESUS (46164) el Payload mostró
      `PROC_GET_MENSAJESCLIE_X_CLIE`, con 500.
  - Ese SP corre sin error en SQLHammer con el mismo cliente y devuelve el aviso del alta masiva
    (`COD_MENSAJE_CLIENTE` 3991, categoría 0 "GESTION DE COBRANZA"). La respuesta del servidor es una
    página HTML genérica, sin detalle visible.
  - **No se reproduce de forma consistente:** al volver a buscar a esos mismos clientes no sale, y
    tampoco al abrir por primera vez una clienta recién generada (JORDAN-P-033). Con un cliente sin
    alta masiva (RAMIREZ JIMENEZ BONIFACIO) tampoco sale.
  - **Conclusión:** falla intermitente del servidor web de test (`192.168.70.19:7100`) y no un dato
    inválido grabado por `PROC_INS_MANT_CRIPTAS_MASIVO`: si fuera el dato, fallaría siempre con esos
    clientes. Coincide en el tiempo con los cambios de SP en esa base, como cuando el redondeo no se
    veía hasta volver a aplicar el script. No se corrige en este change.
  - **Confirmación posterior (mismo día):** el alert también sale con RAMIREZ JIMENEZ BONIFACIO, que
    no tiene ningún alta masiva, cuando se busca mientras todavía carga el cliente anterior (SANCHEZ
    ROBLES). Queda descartado que lo cause este change. Hipótesis a confirmar en otro change sobre
    la consulta general: el servidor responde 500 cuando se juntan las ~20 llamadas en paralelo de
    `MostrarTablas`, o cuando se pisan dos búsquedas seguidas. Cada fallo dispara su propio
    `alert(error)`.
  - **Si vuelve a aparecer:** tomar de la fila roja `wsmetodo` el **Payload** y el **Response**
    (Ctrl+F `Exception`), o el log del servidor web, y abrir otro change sobre la consulta general
    o el servidor.
  - **Aparte, fuera de alcance:** la consola muestra
    `TypeError: Cannot read properties of undefined (reading 'SALDO')` (línea 4425 de la consulta
    general). Es la versión vieja de `validarSaldoFavorCliente` que corre en ese servidor. En
    DESARROLLO ya está corregida (#6098 y #6242) y se resuelve cuando se pase esa versión.

## 6. Verificación manual (Tepic)

- [x] 6.1 El desarrollador aplica los tres scripts en Tepic (design.md, Migration Plan, paso 3),
  guardando el resultado del `SELECT` de control antes y después del `UPDATE`. Después confirma, con
  captura o con una descripción explícita de lo que vio, cada escenario de la spec:
  - no están los filtros "Construida desde/hasta";
  - con fecha 01/06/2026 y precio anual 1575, el sugerido es 919;
  - "Aplicar a todas" deja el mismo importe en todas las filas (27 en 3 páginas, o las que haya), y
    una fila editada después se envía con su valor;
  - al marcar "Sin primer cargo" con la grilla cargada, la grilla se recarga sola con 0 y se puede
    generar sin volver a buscar;
  - una cripta generada con primer cargo se ve en la consulta general con la fecha elegida y el primer
    cargo como importe;
  - las configuraciones ya generadas (por ejemplo la 129625, JORDAN-C-012) quedan con 01/06/2026 y
    919 después del `UPDATE`.

  **Avance (Tepic, 2026-10-13):** el desarrollador aplicó `PROC_LIST_CRIPTAS_INI_MANT` v4. El primer
  intento no quedó (el DDL seguía en v3, con `ROUND(..., 2)`); se volvió a correr con commit.
  Verificado con captura: EDEN A, precio anual 1575, inicio en octubre → sugerido 394 (antes
  393.75). Con capturas del desarrollador, en la misma base:
  - "Aplicar a todas" con 700 llega a todas las páginas (en la página 230 de 2.322 filas todas
    muestran 700).
  - Una fila editada después de aplicar (P-31 a 650) conserva su valor.
  - La generación de P-31 y P-33 dio 2 procesadas y 0 excluidas, y las criptas procesadas dejan de
    aparecer en la grilla.
  - En la consulta general, ALAMO-A-13 (cliente 147188, configuración 129628) muestra FECHA INICIO
    01-10-2026 e IMPORTE 700. Con eso, `PROC_INS_MANT_CRIPTAS_MASIVO` v4 queda aplicado.

  - `UPDATE` de corrección aplicado (archivo completo, desde el Player de SQLHammer). El `SELECT` de
    control posterior da 0 filas, y la configuración 129625 quedó con `FECHA_INICIO` 01/06/2026,
    `IMPORTE` 919 y `PRIMER_CUOTA` 01/01/2027 (sin cambios).

  Falta ver la 129625 en la consulta general de DE LA CRUZ LOMA PATRICIA y el diagnóstico del alert
  de la tarea 5.1.

## 7. Testing automatizado (Playwright)

- [x] 7.1 El formulario ya está en `playwright/formularios.json` (`mantenimiento_criptas`), así que lo
  cubre el smoke genérico y no hay que escribir un spec. Correr
  `npm test -- _smoke.spec.js -g "mantenimiento_criptas" --project=DESARROLLO` con el toolchain
  aparte de `playwright/README.md` (nunca `npm install` en `playwright/`) y pegar acá el resultado.
  Un verde solo significa que el formulario abre y que los controles nuevos responden: no avala el
  circuito.

  **Resultado (DESARROLLO, 2026-10-13):** `1 passed`, exit 0
  (`npm test -- _smoke.spec.js -g "mantenimiento_criptas" --project=DESARROLLO`), con los filtros de
  fecha ya eliminados y los controles nuevos `PRIMER_CARGO_SERIE` y `BTN_APLICAR_PRIMER_CARGO`.
