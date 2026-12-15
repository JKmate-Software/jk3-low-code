# Tasks

## 1. Combo de artículo

- [x] 1.1 Con `modificar_control` sobre `selArticulo` (1708697) del formulario 170861002, enviar en una sola llamada `DATASET` = `SELECT COD_ARTICULO, TRIM(COD_ARTICULO) || ' - ' || TRIM(DESCRIPCION) AS COD_DESCRIPCION FROM PROC_GET_ARTICULOS ORDER BY DESCRIPCION`, `CAMPO_CLAVE_DATASET` = `COD_ARTICULO` y `CAMPO_DESC_DATASET` = `COD_DESCRIPCION`; verificar que la tool responda `exitoso: true`
- [x] 1.2 Llamar `compilar_y_previsualizar(170861002)` y esperar `exitoso: true`; con una lectura fresca de `form.json`, verificar que `selArticulo` tenga `CAMPO_DESC_DATASET` `COD_DESCRIPCION` y que el `DATASET` decodificado de base64 sea el de 1.1; en `form.html`, que `selArticulo` siga renderizado como SELECT AJAX
- [x] 1.3 Verificar que `eventos/170861002-FORM_SCRIPTS.js` sigue enviando `P_COD_ARTICULO: $("#selArticulo").val()` sin cambios (el valor sigue siendo `COD_ARTICULO`)

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico; correr `npm test -- -g "reclasificar_art_comprobantes_proveedores"` (toolchain según `playwright/README.md`, sin `npm install` en `playwright/`) y verificar que pase
- [x] 2.2 Testing con Claude in Chrome sobre la vista previa: abrir `selArticulo`, verificar el texto `LIMP-0108 - GEL SARRIT`, buscar 'AF-0580' y verificar que aparezca, elegir un artículo, presionar `btnPrevisualizar` y verificar en la red que `PROC_INS_SEMI_CORR_IVA_PROV` recibe `P_COD_ARTICULO` con el código

## Workflow follow-up

- Enviar el formulario 170861002 a la central con `jkmate-form-checkout` (lo ofrece `jkmate-archive`).
- Archivar el change con `jkmate-archive`.
