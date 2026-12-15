# Tasks

Formulario: `JK3-ADA/Forms/1000010210-plantillas_notificaciones/` (`abm/plantillas_notificaciones`).
Sin scripts de BD.

## 1. Controles nuevos en "Datos generales"

- [x] 1.1 `crear_control` SELECT AJAX (17) bajo `CONTROL_FORM_111748073`: `CAMPO = COD_CORREO`,
  `TITULO = "Cuenta remitente"`, `ORDEN = 21`, `RESPONSIVE = col-md-3`, `AYUDA = "Vacío: usa la
  cuenta global"`, `DATASET = SELECT COD_CORREO, DESCRIPCION FROM CORREOS_REMITENTES ORDER BY
  DESCRIPCION`, `CAMPO_CLAVE_DATASET = COD_CORREO`, `CAMPO_DESC_DATASET = DESCRIPCION`. Verificar
  que la tool devuelva el ID del control nuevo.
- [x] 1.2 `crear_control` INPUT CHECK (2) bajo `CONTROL_FORM_111748073`: `CAMPO = USA_CORREO_USUARIO`,
  `TITULO = "Usa correo del usuario"`, `ORDEN = 22`, `RESPONSIVE = col-md-3`. Verificar el ID devuelto.
- [x] 1.3 `crear_control` INPUT CHECK (2): `CAMPO = ENVIA_CC_REMITENTE`, `TITULO = "Envía CC al
  remitente"`, `ORDEN = 23`, `RESPONSIVE = col-md-3`. Verificar el ID devuelto.
- [x] 1.4 `crear_control` INPUT CHECK (2): `CAMPO = ENVIA_CCO_REMITENTE`, `TITULO = "Envía CCO al
  remitente"`, `ORDEN = 24`, `RESPONSIVE = col-md-3`. Verificar el ID devuelto.

## 2. Longitudes de los campos de destinatarios

- [x] 2.1 `modificar_control` `LONGITUD = 300` en `CONTROL_FORM_100012295` (`COPIA`),
  `CONTROL_FORM_100012344` (`CAMPO_DESTINATARIO`) y `CONTROL_FORM_11239775`
  (`CAMPO_DESTINATARIO_COPIA`). Verificar que la tool responda OK en las tres llamadas.

## 3. Compilación y verificación

- [x] 3.1 `compilar_y_previsualizar` del formulario 1000010210 y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`: los 4 controles nuevos aparecen bajo `CONTROL_FORM_111748073`
  con su `CAMPO`, tipo, `ORDEN` 21-24 y el dataset del combo, y los 3 controles de destinatarios
  tienen `LONGITUD` 300.
- [x] 3.3 Releer en frío `form.html`: el combo `COD_CORREO` se renderiza como select AJAX, los 3
  flags como `<input type="checkbox">`, y `COPIA`, `CAMPO_DESTINATARIO` y
  `CAMPO_DESTINATARIO_COPIA` tienen `maxlength="300"`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): el formulario `plantillas_notificaciones` ya está en
  `playwright/formularios.json` (ritual smoke genérico, sin spec puntual). Correr
  `npm test -- -g "plantillas_notificaciones"` y verificar que pase.
- [x] 4.2 Verificación manual en DESARROLLO (con captura o descripción explícita confirmada por el
  desarrollador): abrir una plantilla, elegir una cuenta en "Cuenta remitente", tildar los 3 flags,
  cargar en Copia Oculta más de 50 caracteres y guardar. Confirmar con
  `SELECT COD_CORREO, USA_CORREO_USUARIO, ENVIA_CC_REMITENTE, ENVIA_CCO_REMITENTE, COPIA FROM
  PLANTILLAS_NOTIFICACIONES WHERE COD_PLANTILLA_NOTIFICACION = <cod>` (por `firebird-lectura`) que
  se grabó todo. Luego vaciar el combo, guardar y verificar que `COD_CORREO` quede en NULL.

## 5. Control "Codigo"

- [x] 5.1 `modificar_control` sobre `100011641`: `CAMPO = COD_PLANTILLA_NOTIFICACION`,
  `ID = COD_PLANTILLA_NOTIFICACION`. Verificar que la tool responda OK.

## 6. Paneles en "Datos generales"

- [x] 6.1 `crear_control` PANEL (11) ×4 bajo `CONTROL_FORM_111748073`, `RESPONSIVE = col-md-12`:
  "Identificación" (`ORDEN` 1), "Destinatarios y remitente" (2), "Datos y adjuntos" (3) e
  "Intervalos de envío" (4). Crearlos de a uno (no en paralelo) y anotar el ID devuelto por cada uno.
- [x] 6.2 `mover_control` de los 25 controles a su panel según la tabla de `design.md`, pasando solo
  `nuevoContenedorPadreId` (sin `nuevoControlAnteriorId`). Verificar OK en cada llamada.
- [x] 6.3 `modificar_control` `ORDEN` de cada control dentro de su panel, según el orden de la tabla
  de `design.md` (1..n por panel).
- [x] 6.4 `modificar_control` `RESPONSIVE = col-md-3` en `INTERVALO_CON_EVENT` (112332638),
  `TIPOINTERVALO_CON` (112332640), `INTERVALO_SIN_EVENT` (112332639), `TIPOINTERVALO_SIN`
  (112332641) y `EDITABLE` (112332637).

## 7. Compilación y verificación

- [x] 7.1 `compilar_y_previsualizar` del formulario 1000010210 y esperar `exitoso: true`.
- [x] 7.2 Releer en frío `form.json`: `CONTROL_FORM_111748073` tiene como hijos solo los 4 paneles
  (`ORDEN` 1-4); cada uno de los 25 controles tiene el `COD_PROCESO_SIST_CONTROL_PADRE` y el `ORDEN`
  de la tabla de `design.md`; los 5 controles de 6.4 tienen `col-md-3`; `100011641` tiene
  `CAMPO`/`ID` = `COD_PLANTILLA_NOTIFICACION`.
- [x] 7.3 Releer en frío `form.html`: los 4 paneles se renderizan con su título, y el control
  "Codigo" sale como input readonly con `name="COD_PLANTILLA_NOTIFICACION"` e
  `id="COD_PLANTILLA_NOTIFICACION"`.

## 8. Testing de la reorganización

- [x] 8.1 Playwright: correr `npm test -- _smoke.spec.js -g "plantillas_notificaciones"
  --project=DESARROLLO` desde `D:\Desarrollo\_Repos\Jk3OpenSpec\playwright` (se acota a
  `_smoke.spec.js` mientras `visualizacion_datos_contratos_ss2.spec.js` siga fallando al cargar) y
  verificar que pase.
- [x] 8.2 Verificación manual en DESARROLLO (con captura o descripción explícita confirmada por el
  desarrollador): antes de guardar, tomar por `firebird-lectura` los valores de la plantilla 23;
  abrirla, ver que "Codigo" muestre 23 y que los 4 paneles tengan sus controles; guardarla sin
  cambios y confirmar que las columnas conservan los valores. Iniciar un alta y ver "Codigo" vacío.
