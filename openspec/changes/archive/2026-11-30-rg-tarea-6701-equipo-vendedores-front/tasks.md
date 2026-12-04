## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/EquipoVendedores/pendientes/equipo-vendedores-cat-y-cuotas.sql` en DESARROLLO (con ok del desarrollador, vía `jkmate-apply`) y verificar con `describe-table EQUIPO_VENDEDORES` que existen `COD_CAT_VENDEDORX_DEF` (`T_CLAVE_UNICA`, nullable) y `CANT_CUOTAS_ADELANTADAS` (`INTEGER`, nullable)

## 2. Controles existentes

- [x] 2.1 `modificar_control` sobre `txtnombre` (10080903): `LONGITUD` 50; verificar en `form.json`
- [x] 2.2 `modificar_control` sobre `ddlcod_jefe` (10080904): `REQUERIDO` 0; verificar en `form.json`
- [x] 2.3 `modificar_control` sobre `ddlcod_gerencia` (10080906): `TITULO` "Gerencia"; verificar en `form.json`

## 3. Controles nuevos (requiere 1.1)

- [x] 3.1 `crear_control` INPUT TEXT (1) `txtleg`, título "Legajo", `CAMPO` `LEG`, `LONGITUD` 20, `REQUERIDO` 0, `RESPONSIVE` `col-md-12`, padre `CONTROL_FORM_10080901`; `mover_control` para ubicarlo después de `txtnombre`; verificar en `form.json`
- [x] 3.2 `crear_control` SELECT AJAX (17) `ddlcod_cat_vendedor`, título "Categoría de vendedor por defecto", `CAMPO` `COD_CAT_VENDEDORX_DEF`, `DATASET` `SELECT COD_CAT_VENDEDOR, CATEGORIA FROM PROC_GET_CAT_VENDEDORES`, `CAMPO_CLAVE_DATASET` `COD_CAT_VENDEDOR`, `CAMPO_DESC_DATASET` `CATEGORIA`, `REQUERIDO` 0, `RESPONSIVE` `col-md-12`, padre `CONTROL_FORM_10080901`, ubicado después de `ddlcod_sucursal`; verificar en `form.json` (`DATASET` en base64)
- [x] 3.3 `crear_control` INPUT INT (24) `txtcant_cuotas_adelantadas`, título "Cant. cuotas adelantadas", `CAMPO` `CANT_CUOTAS_ADELANTADAS`, `REQUERIDO` 0, sin clase numérica (CTRL-03), `RESPONSIVE` `col-md-12`, padre `CONTROL_FORM_10080901`, ubicado antes de `txtobservacion`; verificar en `form.json`

## 4. Evento FORM_SCRIPTS

- [x] 4.1 Editar `JK3-ADA/Forms/1008010185-EquipoVendedores/eventos/1008010185-FORM_SCRIPTS.js` con el código completo: comentar (con fecha y change) los `attr("maxlength", ...)` de `txtnombre` y `txtobservacion` y agregar `$("#ddlcod_cat_vendedor").val("");`; releer en frío contra el original y confirmar que no se perdió ninguna línea

## 5. Compilación y verificación

- [x] 5.1 `compilar_y_previsualizar` (1008010185) con `exitoso: true`; releer en frío `form.json` y `form.html` buscando `txtleg`, `ddlcod_cat_vendedor`, `txtcant_cuotas_adelantadas`, `txtnombre` (maxlength 50), `ddlcod_jefe` (sin required) y "Gerencia"
- [x] 5.2 Con un registro real de `EQUIPO_VENDEDORES` en DESARROLLO: alta sin jefe y con categoría, legajo, cuotas y observación de más de 80 caracteres; verificar con `SELECT` que se grabaron `COD_JEFE_EQUIPO` NULL, `COD_CAT_VENDEDORX_DEF`, `LEG`, `CANT_CUOTAS_ADELANTADAS` y `OBSERVACION` completa; reabrir el registro y verificar que `ddlcod_cat_vendedor` muestra la categoría

## 6. Testing automatizado (Playwright)

- [x] 6.1 El formulario ya está en `playwright/formularios.json` (`EquipoVendedores`, 1008010185): correr `npm test -- -g "EquipoVendedores"` y verificar verde (smoke genérico, sin spec propio)

## 7. Verificación manual

- [x] 7.1 Revisar el layout del formulario compilado (orden y ancho de los controles nuevos dentro de `CONTROL_FORM_10080901`); confirmación del desarrollador con captura
