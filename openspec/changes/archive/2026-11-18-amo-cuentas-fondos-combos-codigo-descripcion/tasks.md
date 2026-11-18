## 1. Preparación

- [x] 1.1 Tomar el formulario `100385028-cuentas_fondos` en esta instancia (hoy no está montado en `JK3-ADA/Forms/`), leer su `AGENTS.md` y confirmar que `eventos/100385028-FORM_SCRIPTS.js` solo lee `.val()` de `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y `CONTROL_FORM_100381551`. Verificación: carpeta presente, `AGENTS.md` leído, sin otros usos de esos controles en `eventos/`.

## 2. Combos del formulario

- [x] 2.1 `modificar_control` sobre `COD_CUENTA_CONTABLE` (100381519): `CAMPO_DESC_DATASET = CODIGO_DESCRIPCION` y `DATASET = select * from PROC_GET_CUENTAS ORDER BY DESCRIPCION` (respetar el formato que pida la tool: base64 si así lo espera para controles de formulario). `CAMPO_CLAVE_DATASET` sigue en `COD_CUENTA`. Verificación: respuesta exitosa de la tool.
- [x] 2.2 `modificar_control` sobre `COD_CUENTA_FONDO` (100381520): `CAMPO_DESC_DATASET = CODIGO_DESCRIPCION` y `DATASET = select * from PROC_GET_CUENTAS_FONDOS ORDER BY DESCRIPCION`. `CAMPO_CLAVE_DATASET` sigue en `COD_CUENTA`. Verificación: respuesta exitosa de la tool.
- [x] 2.3 `modificar_control` sobre `CONTROL_FORM_100381551`: solo `DATASET = select * from PROC_GET_CUENTAS_NIF ORDER BY DESCRIPCION`. `CAMPO_DESC_DATASET` queda en `DESCRIPCION` y `CAMPO_CLAVE_DATASET` en `COD_CUENTA_NIF` (`PROC_GET_CUENTAS_NIF` no devuelve `CODIGO_DESCRIPCION`, ver design D3). Verificación: respuesta exitosa de la tool.
- [x] 2.4 `modificar_columna_grilla` sobre `CONTROL_GRID_100842081_8` (columna `CUENTA_DEPOSITO` de `CONTROL_FORM_100842081`): `CAMPO_DESC_DATASET = CODIGO_DESCRIPCION` y `DATASET = SELECT * FROM PROC_GET_CUENTAS_FONDOS ORDER BY DESCRIPCION` (texto plano). `CAMPO_CLAVE_DATASET` (`COD_CUENTA`) y `CAMPO_FILTRO` (`A`) sin cambios. Verificación: respuesta exitosa de la tool.
- [x] 2.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO`, `CONTROL_FORM_100381551` y `CONTROL_GRID_100842081_8`. Verificación: los 4 tienen el DATASET (decodificado) terminado en `ORDER BY DESCRIPCION`; `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y `CONTROL_GRID_100842081_8` tienen `CAMPO_DESC_DATASET: CODIGO_DESCRIPCION`; `CONTROL_FORM_100381551` sigue con `DESCRIPCION`; ninguna clave cambió.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Correr el smoke genérico de `cuentas_fondos` (ya está en `playwright/formularios.json`, sin spec puntual): `npm test -- -g "cuentas_fondos"` desde el toolchain de `playwright/` (nunca `npm install` en `Z:`). Verificación: verde. Solo confirma que el formulario abre y sus controles responden; no valida el texto ni el orden de los combos.

## 4. Verificación manual

- [x] 4.1 En DESARROLLO, abrir `abm/cuentas_fondos` y, en `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y la columna Cuenta Dep. de la grilla de usuarios, comprobar: opciones como "código, descripción"; escribir parte de un código (p. ej. "1105") y parte de un nombre encuentra la cuenta; orden alfabético por descripción. `CONTROL_FORM_100381551` no se puede probar con datos acá (`CUENTAS_NIF` vacía): verificar solo que el combo abre sin error. Confirmación del desarrollador con captura.
- [x] 4.2 Abrir una cuenta de fondos existente con cuentas cargadas, verificar que los combos muestran la cuenta correcta, modificarla y grabar; verificar que la validación de imputación de `FORM_SCRIPTS` se comporta igual y que se graban `COD_CUENTA`/`COD_CUENTA_NIF`. Confirmación del desarrollador.
- [x] 4.3 Antes de liberar a Plenitud: comparar los DATASET de los 4 combos con su versión en la base de Plenitud; si difieren, ajustar los cambios antes de llevarlos. En Plenitud, verificar además que `CONTROL_FORM_100381551` muestra sus cuentas NIF ordenadas por descripción. Confirmación del desarrollador con el resultado de la comparación.
