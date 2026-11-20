# Tasks

## 1. Centro de costo externo y cuenta de descuento

- [x] 1.1 `crear_control` en `1111111731-articulos`: SELECTDATASET (17) *Centro Costo Externo*, padre `container_info_contable` (100012841), `CAMPO` `COD_CENTRO_COSTO_EXTERNO`, `ID` `ddlCentroCostoExterno`, `RESPONSIVE` `col-md-3`, `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` copiados de 1117411456 (design D3). Verificar que la respuesta devuelve el `COD_PROCESO_SISTEMA_CONTROL` nuevo.
- [x] 1.2 `crear_control`: SELECTDATASET (17) *Cuenta Descuento*, padre *Cuentas Ventas* (100012715), `CAMPO` `COD_CUENTA_DESCUENTO`, `ID` `ddlCuentaDescuento`, `RESPONSIVE` `col-md-4`, `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` copiados de 13314 (*Cuenta Venta 3*). Verificar el `COD_PROCESO_SISTEMA_CONTROL` devuelto.
- [x] 1.3 Si el orden no queda como en design D2 (centro externo después de *Centro Costo Interno*; cuenta de descuento después de *Cuenta IVA*), `mover_control`. Verificar `ORDEN` en la respuesta.
- [x] 1.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y lectura fresca: en `form.json`, `ddlCentroCostoExterno` y `ddlCuentaDescuento` con su `CAMPO`, padre y `DATASET`; en `form.html`, ambos como `<select>` dentro de su solapa.
- [x] 1.5 Probar en la vista previa (Claude in Chrome): abrir `CMTO-0001` y ver *Cuenta Descuento* = 4794; abrir un artículo con centro de costo externo y verlo cargado; cambiar ambos valores, guardar y confirmar con un `SELECT COD_CENTRO_COSTO_EXTERNO, COD_CUENTA_DESCUENTO FROM ARTICULOS WHERE COD_ARTICULO = ?` por `firebird-desarrollo`; restaurar los valores originales. Si DESARROLLO no tiene esos datos, usar un artículo propio de prueba y documentarlo.

## 2. Omitir en DIOT (bloqueado hasta la migración DIOT)

- [x] 2.1 Verificar que la columna existe en DESARROLLO: `SELECT TRIM(RDB$FIELD_SOURCE) FROM RDB$RELATION_FIELDS WHERE RDB$RELATION_NAME = 'ARTICULOS' AND RDB$FIELD_NAME = 'OMITIR_EN_DIOT'` por `firebird-desarrollo` devuelve `T_BOOLEAN_NULL`. Si no existe, parar el grupo y avisar al desarrollador (se aplica desde la GUI de ClienteFlutterMigraciones, no por este change; design D1).
- [x] 2.2 `crear_control`: CHECKBOX (2) *Omitir en DIOT*, padre `container_info_contable` (100012841), `CAMPO` `OMITIR_EN_DIOT`, `ID` `chkOmitirEnDiot`, `RESPONSIVE` `col-md-3`, no requerido. Verificar el `COD_PROCESO_SISTEMA_CONTROL` devuelto; `mover_control` si no queda junto a *Clave Producto Servicio* / *Centro Costo*.
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y lectura fresca: `chkOmitirEnDiot` en `form.json` con `CAMPO` `OMITIR_EN_DIOT` y en `form.html` como `<input type="checkbox">`.
- [x] 2.4 Probar en la vista previa (Claude in Chrome): tildar en un artículo de prueba, guardar y confirmar `OMITIR_EN_DIOT = 1` por `SELECT`; reabrirlo y ver el checkbox tildado; destildar, guardar y confirmar 0 o NULL; abrir un artículo con NULL y guardar sin tocarlo sin error.
- [x] 2.5 Confirmar el efecto en la exportación: con un artículo marcado que tenga compras en un período de prueba, `PROC_EXPORTAR_DIOT` no devuelve sus renglones y sí los devuelve al desmarcarlo. Si DESARROLLO no tiene datos para el período, dejarlo como verificación manual del desarrollador en tepic-prod (solo lectura). *(Cerrada por el desarrollador 2026-11-19: el filtro ya funciona en tepic-prod; en DESARROLLO los SPs llegan con la migración DIOT. No es requisito de este change, que solo agrega el control.)*

## 3. Cierre

- [x] 3.1 Testing automatizado (Playwright): el formulario `articulos` ya está en `playwright/formularios.json`; el smoke genérico lo cubre. Correr `npm test -- -g "articulos"` y verificar que pasa.
- [x] 3.2 Comentar la tarea #6885 (criterio de aceptación) con las columnas agregadas (`OMITIR_EN_DIOT`, `COD_CENTRO_COSTO_EXTERNO`, `COD_CUENTA_DESCUENTO`) y las descartadas con su motivo (design D4). Verificar que el comentario quedó en `listar_comentarios_tarea`.

## Workflow follow-up

- Archivar con `jkmate-archive`: grupos 1, 2 y 3 cerrados (la migración DIOT de los SPs no es requisito, ver 2.5).
