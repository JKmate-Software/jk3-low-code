## 1. Base de datos (DESARROLLO, con confirmación en `jkmate-apply`)

- [x] 1.1 Dar de alta las macros `BUUSANIF` y `BUPORCRES` con
  `db-scripts/articulos/pendientes/alta-macros-bienes-uso.sql`. Verificar:
  `SELECT MACRO, TIPO_DATO, VALOR_BOOLEANO, VALOR_NUMERICO FROM CONFIGURACION_GENERAL WHERE MACRO IN ('BUUSANIF','BUPORCRES')`
  devuelve 2 filas (`BUUSANIF` con `VALOR_BOOLEANO = 1`, `BUPORCRES` con `VALOR_NUMERICO` NULL).
- [x] 1.2 Crear `PROC_GET_CONFIG_BIENES_USO` con
  `db-scripts/articulos/pendientes/PROC_GET_CONFIG_BIENES_USO.sql`. Verificar:
  `SELECT * FROM PROC_GET_CONFIG_BIENES_USO(156331.61)` devuelve `USA_NIF = 1`,
  `PORC_VALOR_RESIDUAL` y `VALOR_RESIDUAL` NULL.

## 2. Webservice

- [x] 2.1 Crear y linkear el webservice con `crear_webservice_desde_procedure`
  (`nombreProcedure: PROC_GET_CONFIG_BIENES_USO`, formulario 1111111731). Verificar con
  `consultar_webservice_por_nombre("PROC_GET_CONFIG_BIENES_USO")` el parámetro `P_PRECIO_COMPRA`
  (nombre registrado exacto) y que figure en `dependencias/dependencias.json` del formulario.

## 3. Eventos (editar los `.js` existentes en `JK3-ADA/Forms/1111111731-articulos/eventos/`)

Cada archivo se reescribe completo y se relee en frío contra el original (no se pierde código; lo
reemplazado se comenta con fecha y "Tarea #6392").

- [x] 3.1 `1111111731-FORM_SCRIPTS.js`: agregar `configBienesUso`, `obtenerConfigBienesUso(precio)`
  (llamada síncrona a `PROC_GET_CONFIG_BIENES_USO`, chequeando `resultados.length` antes de indexar),
  `aplicarConfigNif()` (oculta/muestra `#CONTROL_FORM_100012921` según `USA_NIF`) y
  `actualizarValorResidual()` (solo con `ABMForm.estado == "2"`, `agrupacion_validacion == 'Bienes de uso'`
  y porcentaje; envía el precio normalizado con `formatearNumero`, escribe `#valor_residual` y lo deja
  `readonly`). Llamar a `aplicarConfigNif()` y `actualizarValorResidual()` desde
  `ocultarContenedorAgrupacion('Bienes de uso')`. Verificar que el resto del archivo quedó idéntico
  (diff contra el original).
- [x] 3.2 `1111111731-FORM_SCRIPTS.js`, `verificarCampos`: comentar los `$("#valor_original").val(0)` /
  `$("#valor_original_nif").val(0)` y condicionar las validaciones de `vida_util_nif` y
  `periodo_amort_nif` a `configBienesUso.USA_NIF != 0`. Verificar que las ramas de
  `Bienes de cambio`, `Servicios`/`Insumos` y `PRJ_SANTA_ROSA` no cambiaron.
- [x] 3.3 `1111111731-FORM_ONLOADRECORD.js`: comentar el forzado a 0 de `valor_original`/`valor_original_nif`
  en `ABMForm.estado == "2"` y, al abrir un registro (`row != null`), copiar el `precio_compra` ya
  formateado a `#valor_original`. Verificar en el diff que solo cambiaron esas líneas.
- [x] 3.4 `1111111731-13262-PRECIO_COMPRA_CHANGE.js`: después de copiar a `valor_original`, llamar a
  `actualizarValorResidual()`.
- [x] 3.5 `1111111731-FORM_ONBEFOREINSERTRECORD.js`: dentro de `if (camposValidos)`, antes de normalizar
  `precio_compra`, llamar a `actualizarValorResidual()` para grabar el residual con el precio final.
  Si en 4.2 se comprueba que el control tipo 22 no respeta `readonly`, usar `disabled` y re-habilitar
  `#valor_residual` antes del `return true` (patrón de `COD_ARTICULO`), según design.md - Decisión 4.
- [x] 3.6 `1111111731-FORM_ONAFTERINSERTRECORD.js` y `1111111731-FORM_ONAFTERUPDATERECORD.js`: en la rama
  `Bienes de uso`, agregar `parametros.COD_EMPLEADO_RESPONSABLE = $("#empleado").val()` solo si tiene
  valor (`!== ""`, `!== null`, `!== "null"`; si no, se omite). Verificar en el diff que no cambió nada más.

- [x] 3.7 `1111111731-FORM_ONAFTERINSERTRECORD.js` y `1111111731-FORM_ONAFTERUPDATERECORD.js`: en la rama
  `Bienes de uso`, si `configBienesUso.USA_NIF == 0` y no se cargó `VIDA_UTIL_NIF` /
  `PERIODO_AMORTIZACION_NIF`, enviar `0` / `'Mes'` (columnas NOT NULL; ver design.md - Decisión 3).
  Verificar en el diff que no cambió nada más.

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar(1111111731)` y esperar `exitoso: true`. Releer en frío `form.json`
  y confirmar que los eventos editados figuran con su `NOMBRE_FUNCION`, y en `form.html` buscar
  `PROC_GET_CONFIG_BIENES_USO`, `CONTROL_FORM_100012921` y `COD_EMPLEADO_RESPONSABLE`.
- [x] 4.2 (desmarcada 2026-10-27: el caso "alta sin NIF graba" fallaba por `VIDA_UTIL_NIF` NOT NULL;
  re-verificada tras 3.7 junto con 5.2 — ver registro ahí) Con registros reales de DESARROLLO (p. ej. `E.S001`, precio 340000), para cada caso del spec
  `articulos/bienes-uso`, consultando la BD después de guardar:
  - `BUUSANIF = 1`, `BUPORCRES` NULL (estado de DESARROLLO): alta de un bien de uso sin NIF sigue
    pidiendo NIF; el residual es editable; `valor_original` muestra el precio al abrir `E.S001`.
  - Alta y modificación con empleado elegido → `BIENES_USO.COD_EMPLEADO_RESPONSABLE` grabado y visible
    al reabrir.
  - Temporalmente `BUUSANIF = 0` y `BUPORCRES = 1` con
    `db-scripts/articulos/datos-prueba/macros-bienes-uso-cliente.sql` (restaurando con las sentencias
    comentadas del mismo archivo al terminar): panel NIF oculto, alta sin NIF graba; residual = 1 % del precio,
    no editable, recalcula al cambiar el precio, `ARTICULOS.VALOR_RESIDUAL` correcto; abrir `E.S001`
    conserva su residual.
  - Alta de un artículo `Bienes de cambio` sin cambios de comportamiento.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `articulos` ya está en `playwright/formularios.json`; el
  ritual smoke genérico lo cubre. Correr `npm test -- -g "Articulos"` y verificar que pasa.
  (2026-10-27: corrido con `-g "1111111731-articulos abre" --project=DESARROLLO` — `"Articulos"`
  matchea ~20 formularios más. Fallaba solo por el aviso de versión de CKEditor 4.16 en consola; se
  agregó como ruido en `playwright/helpers/smoke.js` y pasa en verde.)
- [x] 5.2 Testing con Claude in Chrome: ejercitar en la instancia DESARROLLO los casos de 4.2 que
  dependen de la interacción (recalculo al cambiar `precio_compra`, `readonly` de `valor_residual`,
  panel NIF oculto, combo `empleado` al reabrir), dejando registro de lo visto.
  (2026-10-27: hecho a mano por el desarrollador, no con Claude in Chrome. Registro:
  - Macros cliente (`BUUSANIF = 0`, `BUPORCRES = 1`): panel NIF oculto, residual 1 % no editable y
    recalcula al cambiar el precio. El primer intento de alta sin NIF falló
    (`validation error ... VIDA_UTIL_NIF` en `PROC_GRABAR_BIENES_DE_USO_WEB`) → task 3.7. Tras 3.7,
    `qweqweqwe`: precio 500000, `VALOR_RESIDUAL` 5000, empleado 1073742037, `VIDA_UTIL_NIF` 0 /
    `'Mes'`. Al reabrir muestra el empleado; la modificación del empleado graba; `E.S001` conserva su
    residual.
  - Macros restauradas a DESARROLLO (`BUUSANIF = 1`, `BUPORCRES` NULL): panel NIF visible y exigido,
    residual editable. `vbvbvb`: precio 120000, residual 1200 cargado a mano, `VIDA_UTIL_NIF` 1 /
    `'Año'`, empleado 1073741968.
  - Alta de `Bienes de cambio` sin cambios de comportamiento.)
- [x] 5.3 Verificación manual: que el layout de "Normas Nacionales" (`CONTROL_FORM_100012922`) se vea
  bien con el panel NIF oculto. Requiere confirmación del desarrollador (con captura o descripción).
  (2026-10-27: confirmado por el desarrollador.)
