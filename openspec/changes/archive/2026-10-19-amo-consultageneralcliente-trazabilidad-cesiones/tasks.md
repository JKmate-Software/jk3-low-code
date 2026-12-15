## 1. Base de datos

- [x] 1.1 Revisar el script `db-scripts/consultageneralcliente/pendientes/proc-get-cesiones-x-cliente.sql`
  (dos objetos nuevos, en este orden: `PRV_GET_CESIONES_X_CONTRATO` y `PROC_GET_CESIONES_X_CLIENTE`; sin
  rollback, `DROP` inverso en el encabezado) contra design.md - Decisions: criterio de cesión por
  `MOTIVOS_CAMBIOS_TITULARES.ES_TRANFERENCIA_CONTRATO = 1` y regla del receptor. El caso borde ya se validó en
  Tepic (trámites 190, 191, 293 y 294; `TIPO_CAMBIO` solo tiene Eliminación/Inserción/Modificación).
  Verificación: el script es solo ASCII (`LC_ALL=C grep -n '[^[:print:][:space:]]'` sin resultados) y queda
  confirmado por el desarrollador en el flujo de `jkmate-apply`.
- [x] 1.2 Una vez aplicado (flujo de `jkmate-apply`), verificar con `extract_ddl` (`type: procedure`) que
  `PRV_GET_CESIONES_X_CONTRATO` y `PROC_GET_CESIONES_X_CLIENTE` existen con las firmas de design.md, y con
  `SELECT * FROM PROC_GET_CESIONES_X_CLIENTE(<cliente>)` que devuelve vacío para un cliente sin cesiones —
  aplicado a mano por el desarrollador en DESARROLLO (2026-10-19, `firebird-escritura` no conectado).
  Verificado en `RDB$PROCEDURES`/`RDB$PROCEDURE_PARAMETERS`: privado 1 entrada / 9 salidas, público 1 / 11;
  `PROC_GET_CESIONES_X_CLIENTE(25798)` ejecuta y devuelve 0 filas (DESARROLLO sin cesiones). Script movido a
  `db-scripts/consultageneralcliente/aplicados/20261019-proc-get-cesiones-x-cliente.sql`.

## 2. Webservice

- [x] 2.1 Crear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure:
  PROC_GET_CESIONES_X_CLIENTE`, linkeado al formulario 1002011519 en la misma llamada). Verificación:
  `consultar_webservice_por_nombre` devuelve el método con el parámetro `COD_CLIENTE` (confirmar el nombre
  real registrado) y `dependencias/dependencias.json` lo lista — `COD_METODO_WEBSERVICE` 111741947
  (`reutilizado: false`), `DATASET_PROCEDURE`, `SELECT * FROM PROC_GET_CESIONES_X_CLIENTE(@COD_CLIENTE)`;
  figura en `dependencias/dependencias.json` con su `webservices/PROC_GET_CESIONES_X_CLIENTE.md`.

## 3. Controles del formulario

- [x] 3.1 Pasar el panel `10020274` "Mantenimientos, Afiliaciones, Creditos" a ORDEN 3 — hecho con
  `modificar_control` (`ORDEN: 3`), no con `mover_control`: `skills/move_control.md` del formulario indica que
  `mover_control` es solo para cambiar de contenedor y que el reorden entre hermanos va por `ORDEN`.
- [x] 3.2 Crear con `crear_control` el panel (tipo 11) "Cesiones de derechos" hijo de la solapa `10020262`
  "Datos Generales", ORDEN 2, `RESPONSIVE: col-md-12` — `1117412402` (`CONTROL_FORM_1117412402`); se crea al
  final de los hermanos y se pasó a ORDEN 2 con `modificar_control`.
- [x] 3.3 Crear con `crear_control` la grilla SELGRID (tipo 20) `GRILLA_CESIONES` dentro de ese panel,
  `RESPONSIVE: col-md-12` — `1117412403`, `ID: GRILLA_CESIONES`.
- [x] 3.4 Agregar con `agregar_columna_grilla` las columnas de `GRILLA_CESIONES`: Contrato (`COD_CONTRATO`,
  INPUT INT), Trámite (`NRO_TRAMITE`, INPUT INT), Fecha cesión (`FECHA_CESION`), Cedente (`CEDENTE`),
  Receptor (`RECEPTOR`), Rol (`ROL`) — `CONTROL_GRID_1117412403_1` a `_6`, configuradas con
  `modificar_columna_grilla` (`CAMPO`, `TITULO`, `COD_TIPO_CONTROL` 24/1, `POSICION` 1-6).
- [x] 3.5 `compilar_y_previsualizar` → `exitoso: true` (2026-10-19). Verificado con lectura fresca de
  `form.json`: panel `1117412402` en ORDEN 2, `10020274` en ORDEN 3, grilla y 6 columnas con `CAMPO`/`TITULO`
  esperados; en `form.html` el orden es `GRILLAHOJA2` → `CONTROL_FORM_1117412402` → `GRILLA_CESIONES` →
  `CONTROL_FORM_10020274`.
- [x] 3.6 Agregar la columna Motivo a `GRILLA_CESIONES` con `agregar_columna_grilla` y configurarla con
  `modificar_columna_grilla` (`CAMPO: MOTIVO`, `TITULO: Motivo`, `COD_TIPO_CONTROL` 1, `POSICION` 7).
  `compilar_y_previsualizar` → `exitoso: true`, y verificar con lectura fresca de `form.json` que
  `CONTROL_GRID_1117412403_7` existe con esos valores — compilado junto con el grupo 4 (2026-10-19,
  `exitoso: true`); `form.json` muestra `CONTROL_GRID_1117412403_7` (`MOTIVO`, "Motivo", tipo 1, `POSICION` 7).

## 4. JavaScript de eventos

- [x] 4.1 En `eventos/1002011519-FORM_SCRIPTS.js`, agregar `cargarCesionesCliente(CodCliente)` con el patrón de
  `cargarServiciosUtilizados()`: `WebserviceJKMT.Ejecutar('PROC_GET_CESIONES_X_CLIENTE', { COD_CLIENTE:
  CodCliente }, ...)`, `formatearFecha()` sobre `FECHA_CESION`,
  `FuncionesGrillas.llenarGrilla('GRILLA_CESIONES', resultados)` y `BSAlert` en el callback de error.
- [x] 4.2 Invocar `cargarCesionesCliente(CodCliente)` en `MostrarTablas()` después de
  `cargarContratosClientes()`, y agregar `FuncionesGrillas.limpiarGrilla('GRILLA_CESIONES')` en
  `limpiarGrillas()`.
- [x] 4.3 Escribir el archivo completo (son ~37.500 caracteres; nunca append) y releerlo en frío contra el
  original: las únicas diferencias son la función nueva y las dos líneas de 4.2 — editado con Edit (reescribe
  el archivo entero); `diff` contra la copia previa muestra solo la línea de `limpiarGrillas()` (247), la
  función `cargarCesionesCliente` (451-467) y la llamada en `MostrarTablas()` (511).
- [x] 4.4 `compilar_y_previsualizar` → `exitoso: true`, y verificar con lectura fresca del `.js` (grep de
  `cargarCesionesCliente` y `GRILLA_CESIONES`) que los cambios quedaron persistidos — compilado 2026-10-19;
  el `.js` releído tiene `cargarCesionesCliente` (líneas 452 y 511) y `GRILLA_CESIONES` (247 y 461).
- [x] 4.5 Vaciar `GRILLA_CESIONES` en las 5 funciones de búsqueda (`FuncionBuscar`, `BuscarPropuesta`,
  `BuscarporParcela`, `BuscarporNomTit`, `BuscarporNomInhu`), junto a `GRILLAHOJA2`/`GRILLA4` — surgió en la
  prueba en Tepic (2026-10-19): con una búsqueda vacía la grilla conservaba los datos del cliente anterior,
  porque esas funciones no llaman a `limpiarGrillas()`. El desarrollador eligió corregir solo esta grilla; el
  resto de las grillas del formulario tiene el mismo comportamiento previo y queda fuera de alcance.
  `compilar_y_previsualizar` → `exitoso: true`; `diff` contra la copia previa: solo las 5 líneas nuevas (30,
  118, 145, 175, 200), verificado también después de compilar.
- [x] 4.6 Ampliación de alcance pedida por el desarrollador (2026-10-19): al iniciar una búsqueda nueva, vaciar
  todas las grillas y los datos del cliente anterior (problema previo del formulario). Función nueva
  `limpiarDatosCliente()` (vacía `DatosCliente_Nombre2`, `_DNI2`, `_Telefono`, `_DomParticular`, `_DomPostLab`,
  `_VendedorAsociado`, `_Email`, `_Gestor`, `datos_refe`, `SALDO` y `COD_CLIENTE`); en las 5 funciones de
  búsqueda la línea de 4.5 se reemplazó por `limpiarGrillas()` + `limpiarDatosCliente()`, sin tocar las
  líneas originales. `#COD_CLIENTE` solo lo leen los botones de guardar agenda, guardar CC y el reporte de
  contactos, que sin cliente quedan sin uno (antes usaban el anterior). `node --check` OK;
  `compilar_y_previsualizar` → `exitoso: true`; `diff` verificado antes y después de compilar.
  Probado en Tepic por el desarrollador (2026-10-19): la búsqueda vacía deja todo vacío y al volver a consultar
  25798 se recargan "Datos Cliente", `GRILLAHOJA2` y `GRILLA_CESIONES`. El botón Imprimir de "Contactos de
  Cobranza" abre `contactosCobranza` con `COD_CLIENTE=25798` (lee bien `#COD_CLIENTE`). Las pruebas en "Tepic"
  de este change corrieron contra la base de testing ("DESARROLLO URBANO DE TEPIC--TESTING"), no producción.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `abm/consultageneralcliente` ya está en `playwright/formularios.json`: el smoke genérico
  (`playwright/specs/_smoke.spec.js`) cubre que el formulario abra con la grilla nueva, que está en la solapa
  inicial "Datos Generales" y no necesita paso previo. Correr `npm test -- -g "consultageneralcliente"` y
  verificar que pasa. No hay spec puntual que escribir — corrido 2026-10-19 con `--project=DESARROLLO`:
  `1002011519-consultageneralcliente abre y sus controles responden` pasó (1 passed, 0 fallas reales, 0 entornos
  inalcanzables).

## 6. Verificación manual

- [x] 6.1 Contra la base de Tepic (o con datos de prueba en DESARROLLO), consultar y confirmar las cadenas,
  roles y motivos del spec: 25798 (Cedente en los trámites 190 y 191, contratos 44614 y 44613, aunque ya no
  figure en `GRILLAHOJA2`), 43372 (Receptor en 190 y 191), 250315 (Receptor en 293 y Cedente en 294 del
  contrato 7499), 250318 (Receptor en 294 y "-" en 293) y 123698 (no ve 44613 ni 44614). Confirmación del
  desarrollador con captura.
  - Avance 2026-10-19: SP validado en Tepic con captura del desarrollador (`PROC_GET_CESIONES_X_CLIENTE` de los 5
    clientes en un `UNION ALL`): 8 filas con `ROL`, `RECEPTOR_INFERIDO` (1 en 190/191, 0 en 293/294), cedente,
    receptor y motivo esperados; 123698 sin filas.
  - Formulario en Tepic (2026-10-19, captura del desarrollador): cliente 25798, panel "Cesiones de derechos" entre
    `GRILLAHOJA2` y "Mantenimientos, Afiliaciones, Creditos"; `GRILLA_CESIONES` con 44613/191 y 44614/190,
    10-03-2026, cedente 25798 - PALACIO SOTO MA. CONSUELO, receptor 43372 - LAMAS PALACIO MARIA ESTH...
  - Nota de despliegue: en Tepic faltaban `PROC_GET_SERV_ADQ_DISP_X_CLI` y `PROC_GET_SERV_UTIL_X_CLI_PROP` (del
    change `2026-09-21-amo-consultageneralcliente-tab-servicios-utilizados`); el formulario sincronizado los llama
    en `MostrarTablas()` y mostraba "Procedure unknown". El desarrollador los creó en Tepic y hizo commit.
- [x] 6.2 Confirmar que un trámite con motivo SOLICITUD DE CLIENTE no aparece, que un cliente sin cesiones ve
  la grilla vacía sin errores, que al cambiar de cliente la grilla se vacía, y que `GRILLAHOJA2` no cambió.
  Confirmación del desarrollador con captura — Tepic, 2026-10-19, con capturas: de 25798 a 43372 la grilla se
  recarga con los datos correctos; tras la task 4.5, una búsqueda vacía deja `GRILLA_CESIONES` en "Ningún dato
  disponible" sin error, con las 7 columnas (incluidas Rol y Motivo); `GRILLAHOJA2` y los botones "Ver Parcela"
  y "Contrato" funcionan igual que antes. La exclusión por motivo sin transferencia quedó cubierta en la
  validación del SP (6.1): solo devuelve trámites con `ES_TRANFERENCIA_CONTRATO = 1`.
