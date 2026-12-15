# Tasks

Formulario: `JK3-ADA/Forms/1111111503-ENTIDADES/` (formId `1111111503`). Sin scripts de BD.

## 1. Gastos según lugar y según móviles en Datos para Cementerios

- [x] 1.1 `crear_control` PANEL "Gastos según lugar" (`col-md-12`) con `contenedorPadreId` 100843556
  (`datos_cementerios`); anotar el ID devuelto.
- [x] 1.2 `crear_control` PANEL "Gastos según móviles" (`col-md-12`) con `contenedorPadreId`
  100843556; anotar el ID devuelto.
- [x] 1.3 `mover_control` de la grilla 4486 (`CONTROL_FORM_4487`, `ENTIDADES_GASTOS_LUGAR`) al panel
  de 1.1 y de la grilla 4488 (`CONTROL_FORM_4489`, `ENTIDADES_GASTOS_MOVILES`) al panel de 1.2.
- [x] 1.4 `modificar_control` `ORDEN` de los paneles para que queden en este orden dentro de
  `datos_cementerios`: `CONTROL_FORM_4451` (check, 1), "Gastos según lugar" (2), "Gastos según
  móviles" (3).

## 2. Solapa Gastos según registro civil

- [x] 2.1 Reactivar la solapa existente `datos_reg_civil` (100843555, estaba `ACTIVO` 0; no se ve en
  `form.json`) con `modificar_control` `ACTIVO` 1, `ORDEN` 19 (después de `datos_cementerios`) y
  `TITULO` "Gastos según registro civil", una propiedad por llamada. No crear un TABPANEL nuevo: el
  ID quedaría duplicado (el que se creó por error, 11258333, se eliminó).
- [x] 2.2 `mover_control` del DATAGRID inactivo 4490 (`ENTIDADES_GASTOS_REG_CIVIL`) a la solapa 2.1 y
  `modificar_control` `ACTIVO` 1 (ver design.md, Decisión 5).
- [x] 2.3 `modificar_columna_grilla` sobre 4490 según design.md, Decisión 5: col. 2 `DATASET`
  `PROC_GET_GASTOS`; col. 3 título "Registro civil" y `DATASET`
  `PROC_GET_ENTIDAD_X_MACRO('REG_CIVIL')`; col. 4 (`MONTO`) `COD_TIPO_CONTROL` 1 y `CLASE`
  `jk_Numero`.
- [x] 2.4 `eliminar_control` de la solapa `CONTROL_FORM_100012286` ("Gastos" en `container_sepelios`),
  solo después de confirmar en la BD (última versión de cada control) que ya no tiene hijos.
- [x] 2.5 `compilar_y_previsualizar` de las tandas 1 y 2 (esperar `exitoso: true`) y verificar en
  frío. En `form.json`: los paneles cuelgan de 100843556 en el orden de 1.4 con las grillas 4486/4488
  adentro, `CONTROL_FORM_4489` conserva `EVENTOS` 2000 y 2003, la solapa `datos_reg_civil` cuelga de
  4516 después de `datos_cementerios` con la grilla 4490 activa y sus columnas ajustadas, y no existe
  `CONTROL_FORM_100012286`. En `form.html`: `TAB_datos_reg_civil` existe y las tres grillas se
  renderizan en su solapa.

## 3. Visibilidad por macro

- [x] 3.1 En `eventos/1111111503-FORM_SCRIPTS.js`, `configurarFormEstandar`: agregar
  `$("#TAB_datos_reg_civil").parent().hide();` junto a `$("#TAB_datos_cementerios").parent().hide();`.
  Escribir el archivo completo y releerlo en frío contra el original: solo cambia esa línea.
- [x] 3.2 `compilar_y_previsualizar` (esperar `exitoso: true`) y confirmar, releyendo
  `eventos/1111111503-FORM_SCRIPTS.js` desde el VFS, que `configurarFormEstandar` incluye la línea
  nueva (`form.html` no embebe el JS de eventos, así que ahí no se puede verificar).

## 4. Verificación funcional

- [x] 4.1 Testing automatizado (Playwright): `abm/ENTIDADES` (1111111503) ya está en
  `playwright/formularios.json` y lo cubre el smoke genérico. Correr `npm test -- -g "ENTIDADES"`
  (toolchain según `playwright/README.md`) y verificar que pasa. No hace falta un spec puntual.
- [x] 4.2 Testing con Claude in Chrome contra DESARROLLO: abrir `abm/ENTIDADES` con macro
  `CEMENTERI`, editar un cementerio y verificar: (a) en "Datos para Cementerios", debajo de "Es
  cementerio propio", los paneles "Gastos según lugar" y "Gastos según móviles" con sus grillas;
  (b) la solapa "Gastos según registro civil" visible, cuyo desplegable de registro civil solo lista
  entidades de macro `REG_CIVIL` y cuya búsqueda al tipear en Gasto y Registro civil funciona; (c) al
  agregar una fila en móviles, `ORDEN` autonumerado; (d) grabar una fila en cada grilla y confirmar
  con `SELECT` por `firebird-desarrollo` que quedaron en `ENTIDADES_GASTOS_LUGAR`,
  `ENTIDADES_GASTOS_MOVILES` y `ENTIDADES_GASTOS_REG_CIVIL` con el `COD_ENTIDAD` correcto; (e) abrir
  sin macro y con macro `BANCOS`, y verificar que no se ven ni "Datos para Cementerios" ni "Gastos
  según registro civil". Las filas de prueba (CEMENTERIO CENTRAL, 5005420) quedan como ejemplo, a pedido del desarrollador.
- [x] 4.3 Verificación manual (layout): el desarrollador confirma, preferentemente con captura, que
  los paneles quedan ordenados debajo del check y que las columnas se leen bien con los estilos del
  HTMLBOX `CONTROL_FORM_100843560`.

## Workflow follow-up

- Enviar el formulario 1111111503 al VCS (`jkmate-form-checkout`, lo ofrece `jkmate-archive`).
- Archivar el change con `jkmate-archive`.
