# Tasks

## 1. Base de datos (DESARROLLO)

- [ ] 1.1 Verificar con un `SELECT` sobre `RDB$RELATION_FIELDS` (por `firebird-desarrollo`) que
      `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` no existe. Aplicar
      `db-scripts/tipos_de_comprobantes/pendientes/01-tipos_comprobantes_es_construccion_diot.sql` y verificar que
      la columna existe con `RDB$FIELD_SOURCE` = `T_BOOLEAN_NULL` y que
      `SELECT COUNT(*) FROM TIPOS_COMPROBANTES WHERE ES_CONSTRUCCION_DIOT IS NOT NULL` da 0.

## 2. Formulario `tipos_de_comprobantes`

- [ ] 2.1 `crear_control` en el formulario 100841006: checkbox (`COD_TIPO_CONTROL` 2), padre
      `CONTROL_FORM_10084112`, `CAMPO` `ES_CONSTRUCCION_DIOT`, `TITULO` "Construcción (DIOT)", `ORDEN` 15,
      propiedades `ID` = `CHK_ES_CONSTRUCCION_DIOT` y `RESPONSIVE` = `col-md-6 no-label no-br` (igual que
      `CONTROL_FORM_1708632`).
- [ ] 2.2 Editar el evento existente `eventos/100841006-FORM_SCRIPTS.js`: dentro del bloque
      `if(!existePrecompilador("PRJ_TEPIC"))` agregar `$("#CHK_ES_CONSTRUCCION_DIOT").parent().hide();`. Escribir
      el archivo completo y releerlo en frío contra el original: solo cambia esa línea.
- [ ] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío: en `form.json`,
      `CHK_ES_CONSTRUCCION_DIOT` con `CAMPO` `ES_CONSTRUCCION_DIOT` bajo `CONTROL_FORM_10084112`; en `form.html`,
      el `<input type="checkbox">` con `id="CHK_ES_CONSTRUCCION_DIOT"` y `name="ES_CONSTRUCCION_DIOT"`, y su hidden
      `HIDDEN_CHECK_CHK_ES_CONSTRUCCION_DIOT`.

## Testing automatizado (Playwright)

`tipos_de_comprobantes` ya está en `playwright/formularios.json`: lo cubre el smoke genérico
(`npm test -- -g "tipos_de_comprobantes"`), sin specs nuevos. Correrlo después de 2.3 y verificar que pasa.

## Testing con Claude in Chrome

- [ ] T.1 En la instancia TEPIC (con `PRJ_TEPIC`): abrir un tipo de comprobante de prueba y verificar que el
      checkbox se ve junto a "IVA no computable". Tildarlo y grabar: `ES_CONSTRUCCION_DIOT` = 1 (SELECT). Reabrir:
      aparece tildado. Destildarlo y grabar: queda en 0 (spec: "Cambiar la marca"). Anotar el valor original del
      tipo usado y restaurarlo por SQL si era NULL.

## Verificación manual

- [ ] M.1 Sin `PRJ_TEPIC` (otra instancia o precompilador desactivado, si es posible): el checkbox no se ve y el
      alta de un tipo graba sin error (spec: "Instalación sin PRJ_TEPIC"). Confirmación del desarrollador con
      captura o descripción. Si no hay instancia sin `PRJ_TEPIC` a mano, dejarlo verificado por lectura del bloque
      de `FORM_SCRIPTS` y anotarlo.

## Workflow follow-up

- Actualizar `apt-tarea-6831-diot-comprobante-construccion` (`jkmate-update`) para que use
  `ES_CONSTRUCCION_DIOT` en vez de `IVA_NO_COMPUTABLE` y prevea cómo llega la columna a tepic-prod.
- Archivar con `jkmate-archive`.
