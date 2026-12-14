# Tasks

## 1. Base de datos

- [x] 1.1 Extraer el estado actual de `PROC_GET_SEMI_COMP_PROV_NUEVA_A` con `extract_ddl` (`jk3-DESARROLLO`)
  a `db-scripts/ordenescompra/rollback/PROC_GET_SEMI_COMP_PROV_NUEVA_A-rollback.sql` (con `SET TERM`).
  Verificar: el archivo existe y su `RETURNS` termina en `ES_PERCEPCION` (versión previa).
- [x] 1.2 Aplicar `db-scripts/ordenescompra/pendientes/PROC_GET_SEMI_COMP_PROV_NUEVA_A.sql` en DESARROLLO
  (con la confirmación de `jkmate-apply`). Verificar: `extract_ddl` muestra `SIN_NETO_GRAVADO` en el
  `RETURNS`, y un `SELECT * FROM PROC_GET_SEMI_COMP_PROV_NUEVA_A(<cod>, <orden>, <tipo IVA 21>)` sobre
  una línea con `NETO` = 0 devuelve `NETO` = `TOTAL` de la línea y `SIN_NETO_GRAVADO` = 1 (con datos
  de prueba en `datos-prueba/` si no hay un comprobante SEMI a mano).
  Aplicado 2026-12-14 (`aplicados/20261214-PROC_GET_SEMI_COMP_PROV_NUEVA_A.sql`), `RETURNS` verificado;
  `SELECT` sobre el SEMI 129278 creado en 3.2: línea 2 FLETE (NETO 0, NO_GRAVADO 1.000, TOTAL 1.000) con
  IVA 10% (13) → NETO 1.000, MONTO_IVA 100, SIN_NETO_GRAVADO 1; línea 1 URNA (NETO 180.000) con IVA 5%
  (14) → NETO 180.000, MONTO_IVA 9.000, SIN_NETO_GRAVADO 0.
- [x] 1.3 (Agregada en apply, 2026-12-14, decisión del desarrollador) `PROC_SET_SEMI_COMP_PROV_NUEVA_A`
  devolvía `RESULTADO` = 1 con `ERROR` "YA EXISTE" (el chequeo reutilizaba `RESULTADO`) y `ERROR` informado
  también al grabar bien. Rollback en `db-scripts/ordenescompra/rollback/PROC_SET_SEMI_COMP_PROV_NUEVA_A-rollback.sql`
  (extraído con `extract_ddl`); aplicar `db-scripts/ordenescompra/pendientes/PROC_SET_SEMI_COMP_PROV_NUEVA_A.sql`
  con la confirmación de `jkmate-apply`. Verificar: repetir una alícuota existente devuelve `RESULTADO` = 0
  con "YA EXISTE" y un alta correcta `RESULTADO` = 1 con `ERROR` null. Consumidor único:
  `insSemiComprteNuevaAlic` (abm/ordenescompra); sin uso en Delphi.
  Aplicado 2026-12-14 (`aplicados/20261214-PROC_SET_SEMI_COMP_PROV_NUEVA_A.sql`, respaldo
  `rollback/20261214-PROC_SET_SEMI_COMP_PROV_NUEVA_A-rollback.sql`); verificado en 3.2.

## 2. Formulario ordenescompra (1002011537)

- [x] 2.1 Crear el STATIC `lblSinNetoGravado` con `crear_control` (tipo 6, padre 1117411355,
  `RESPONSIVE` `col-md-12`, `TITULO` "El neto gravado del artículo es 0: la base propuesta es el total
  de la línea."), ubicado después de `txtMontoIvaCalc` (usar `mover_control` si hace falta; deja el
  control ANTES de la referencia).
  Hecho: ID 1117412654. `TITULO` admite 50 caracteres (`PROCESOS_SISTEMAS_CONTROLES.TITULO`):
  quedó "Neto gravado 0: se propone el total de la línea.". Quedó último del DIV, sin `mover_control`.
- [x] 2.2 En `eventos/1002011537-FORM_SCRIPTS.js` agregar `cargarDatosNuevaAlicuota()`: si
  `selArticulos` o `tipoAlicuota` están vacíos limpia `tipoImporte`, `baseAlicuota`, `importe`,
  `txtMontoIvaCalc` y oculta `lblSinNetoGravado`; si no, llama a `getSemiComprteNuevaAlicuota`,
  vuelca los campos y muestra/oculta `lblSinNetoGravado` según `SIN_NETO_GRAVADO == 1`, con `BSAlert`
  en `callbackError` y cuando `ERROR` viene informado. Ocultar `lblSinNetoGravado` en
  `inicializarAlicuotas`.
- [x] 2.3 Reemplazar el cuerpo de `eventos/1002011537-100201095-SELARTICULOS_ONSELECTITEM.js` por la llamada
  a `cargarDatosNuevaAlicuota();` (código previo comentado con fecha), escribiendo el archivo completo y
  releyéndolo en frío.
- [x] 2.4 Crear el evento `onSelectItem` (tipo 24, confirmado en `relaciones_controles` para tipo 17) de
  `tipoAlicuota` (100201094) con `crear_evento_control`, código `cargarDatosNuevaAlicuota();`.
- [x] 2.5 En `agregarNuevaAlicuota()`: validar artículo, tipo y base numérica con `BSAlert` antes de llamar
  a `insSemiComprteNuevaAlic`; refrescar (`actualizarAlicuotas`, `calcularTotalAlicuotas`) y limpiar
  solo si `RESULTADO` = 1; ante `RESULTADO` != 1 o `callbackError`, `BSAlert` y campos sin tocar.
- [x] 2.6 En `limpiarNuevaAlicuota()`: selectores con `#` para `tipoImporte`, `baseAlicuota`, `importe`,
  `txtMontoIvaCalc`, valores vacíos y `lblSinNetoGravado` oculto (líneas viejas comentadas con fecha).
- [x] 2.7 Releer en frío `FORM_SCRIPTS.js` contra el original (que no se haya perdido código fuera de las
  funciones tocadas), `compilar_y_previsualizar(1002011537)` con `exitoso: true` y verificar con una
  lectura nueva que `lblSinNetoGravado` y el evento de `tipoAlicuota` aparecen en `form.json` y
  `form.html`.
- [x] 2.8 (Agregada en apply, 2026-12-14, decisión del desarrollador) En `agregarNuevaAlicuota()` validar
  también `importe` numérico con `BSAlert` antes de llamar a `insSemiComprteNuevaAlic` (con Importe vacío
  el servidor respondía "Input string was not in a correct format."). Releer en frío y compilar.

## 3. Verificación

- [x] 3.1 Testing automatizado (Playwright): `ordenescompra` ya está en `playwright/formularios.json`; el
  smoke genérico lo cubre: `npm test -- -g "ordenescompra"` pasa.
- [x] 3.2 Testing con Claude in Chrome contra DESARROLLO: comprobante con un artículo todo no gravado
  (Neto 0, No gravado 1.000) e IVA 21: Base = 1.000, Monto IVA = 210 y aviso visible; cambiar la Base a
  500 recalcula 105; Agregar graba y la alícuota aparece en la grilla; elegir primero artículo y
  después tipo completa los campos; Base vacía muestra el aviso de validación y no graba; repetir la
  misma alícuota muestra "YA EXISTE" sin refrescar; cerrar y reabrir el modal deja los campos limpios.
  Hecho 2026-12-14 sobre el SEMI 129278 (creado por la UI; proveedor ADMINISTRACION NACIONAL DE
  ELECTRICIDAD; línea 1 URNA PULSERA CORAZON gravada 180.000, línea 2 FLETE no gravado 1.000). DESARROLLO
  no tiene IVA 21: se usó IVA 10% (13): Base 1.000, Monto 100, aviso visible; Base 500 → 50; ambos órdenes
  de selección; Base vacía e Importe vacío (2.8) avisan sin grabar; alta FLETE IVA 10% en la grilla y
  campos limpios; repetirla (tras aplicar 1.3) muestra "NO SE PUEDEN INGRESAR LA NUEVA ALICUOTA, YA EXISTE."
  con campos intactos y sin fila nueva; reabrir el modal deja campos limpios y aviso oculto; alta URNA
  IVA 5% (base 180.000, monto 9.000, sin aviso) con el SP nuevo. Datos de prueba que quedan en
  DESARROLLO: SEMI 129278 con 3 alícuotas (2 nuevas).
- [x] 3.3 Verificación manual en DESARROLLO de que un artículo con neto gravado sigue proponiendo el neto
  como base y sin aviso (confirmación del desarrollador con captura).
  Confirmado por el desarrollador 2026-12-14 sobre las capturas de URNA PULSERA CORAZON + IVA 5% en el
  SEMI 129278 (base 180.000, monto 9.000, aviso oculto; alta en la grilla).

## Workflow follow-up

- Pase a Bonacorsi por migraciones (ClienteFlutterMigraciones), revisando la versión vigente del SP
  allí: en Bonacorsi `NETO` llegó null.
- Enviar `ordenescompra` a la central al cerrar (`jkmate-archive` / `jkmate-form-checkout`).
