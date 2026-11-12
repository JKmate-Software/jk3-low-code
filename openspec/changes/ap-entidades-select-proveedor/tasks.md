# Tasks

## 1. Control "Proveedor" en Datos generales

- [ ] 1.1 Crear con `crear_control` (formulario 1111111503) un SELECT AJAX (`COD_TIPO_CONTROL` 17),
  padre `CONTROL_FORM_111121709`, `CAMPO` `COD_PROVEEDOR`, `TITULO` "Proveedor", `RESPONSIVE`
  `col-md-12`, `REQUERIDO` 0, `ORDEN` 7, `DATASET` =
  `SELECT P.COD_PROVEEDOR, P.RAZON_SOCIAL FROM PROC_GET_PROVEEDORES_X_NOM(NULL, 0) P`,
  `CAMPO_CLAVE_DATASET` `COD_PROVEEDOR`, `CAMPO_DESC_DATASET` `RAZON_SOCIAL`. Verificar: la tool
  devuelve el ID del control nuevo.
- [ ] 1.2 Si el `ORDEN` quedó distinto de 7 (crear_control puede pisarlo), corregirlo con
  `mover_control`. Verificar en el paso 1.3.
- [ ] 1.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío: en `form.json`, el
  control nuevo con `CAMPO` `COD_PROVEEDOR`, `COD_TIPO_CONTROL` 17, padre 111121709, `ORDEN` 7 y
  `DATASET` que decodificado da el SELECT de 1.1; en `form.html`, el `ID` del control renderizado
  como select dentro de `container_datos`.

## 2. Testing

- [ ] 2.1 Testing automatizado (Playwright): `ENTIDADES` (1111111503) ya está en
  `playwright/formularios.json`, el smoke genérico lo cubre sin spec nuevo. Correr
  `npm test -- -g "ENTIDADES"` y verificar que pasa.
- [ ] 2.2 Verificación manual (requiere estado de BD y comportamiento del ABM, fuera del smoke): en
  DESARROLLO, (a) en "Datos generales" tipear parte de una razón social y ver que lista proveedores;
  (b) elegir uno, grabar y confirmar con `SELECT COD_PROVEEDOR FROM ENTIDADES WHERE COD_ENTIDAD = <n>`
  vía `firebird-desarrollo`; (c) reabrir la entidad y ver el proveedor cargado; (d) quitarlo, grabar
  y confirmar `NULL`. Confirmación del desarrollador con captura o descripción de lo visto.

## Workflow follow-up

- Confirmar en la revisión el supuesto `SOLO_HABILITADOS = 0` (design.md).
- Archivar el change con `jkmate-archive` una vez verificado.
