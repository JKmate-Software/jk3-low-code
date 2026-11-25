# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`).
Leer `<form>/AGENTS.md` antes de empezar. Ver design.md para las decisiones.
Scripts en `db-scripts/modificarComprobantesProveedores/` (`pendientes/`, `rollback/`).

Para las verificaciones de base, usar tres comprobantes de prueba sin dependencias en el renglón: uno **sin** `ASIENTOS_MODULOS`, uno con `ASIENTOS_MODULOS` **sin contabilizar** (`COD_ASIENTO_CONTABLE` nulo; hay 39 en DESARROLLO) y uno **contabilizado**. Cargar el staging con los SPs públicos, no con `INSERT` directo.

## 1. Respaldos (antes de aplicar nada)

- [x] 1.1 Extraer con `extract_ddl` de `jk3-TEPIC` la versión vigente de cada SP modificado a `rollback/<nombre del script>-rollback.sql`: `PRV_CALC_DIV_RENGLON_PROV` (04), `PRV_CALC_CAMBIO_ART_PROV` (05), `PROC_INS_SEMI_DIV_RENG_PROV` (06), `PROC_SET_SEMI_DIV_RENG_PROV` (07), `PROC_LIST_SEMI_DIV_RENG_PROV` (08), `PROC_GET_CALC_DIV_RENG_PROV` (09), `PROC_INS_DIV_RENGLON_PROV` (10), `PROC_SET_CAMBIO_ART_RENG_PROV` (11) y `PROC_UPD_CAMBIO_ART_RENG_PROV` (12). Verificar que cada archivo tenga el `CREATE OR ALTER` completo, envuelto en `SET TERM`, y que `PRV_CALC_DIV_RENGLON_PROV` tenga `P_MIN_DESTINOS`.
- [x] 1.2 Escribir `rollback/01-semi-det-div-renglones-prov-centro-costo-rollback.sql` con el inverso del script 01 (`ALTER TABLE SEMI_DET_DIV_RENGLONES_PROV DROP CONSTRAINT FK_SEMI_DET_DIV_RENG_PROV_CC;` y `ALTER TABLE SEMI_DET_DIV_RENGLONES_PROV DROP COD_CENTRO_COSTO;`), con una nota de que va después de restaurar los SPs 04 a 12.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 Aplicar `pendientes/01-semi-det-div-renglones-prov-centro-costo.sql`. Verificar con `describe-table` que `SEMI_DET_DIV_RENGLONES_PROV` tenga `COD_CENTRO_COSTO` nulable y la FK a `CENTROS_COSTOS`.
- [x] 2.2 Aplicar `pendientes/02-prv-get-contab-comp-prov.sql`. Verificar que devuelva 0 para el comprobante sin asiento y para el no contabilizado, y 1 para el contabilizado.
- [x] 2.3 Aplicar `pendientes/03-prv-del-asiento-mod-comp-prov.sql`. Verificar con `describe-procedure` que compile. Se prueba a través de 2.10 y 2.12.
- [x] 2.4 Aplicar `pendientes/04-prv-calc-div-renglon-prov-centro-costo.sql`. Si Firebird rechaza el `CREATE OR ALTER` por sus dependientes, parar y consultar. Verificar que `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV` y `PRV_CALC_CAMBIO_ART_PROV` sigan compilando (`describe-procedure` con `validBlr: true`).
- [x] 2.5 Aplicar `pendientes/05-prv-calc-cambio-art-prov-centro-costo.sql`. Verificar que `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` sigan compilando.
- [x] 2.6 Aplicar `pendientes/06-proc-ins-semi-div-reng-prov-contab.sql`. Verificar con el comprobante sin asiento y con el contabilizado: `RESULTADO` 1, `ES_CONTABILIZADO` 0/1 y `COD_CENTRO_COSTO_ORIG`/`CENTRO_COSTO_ORIG` del renglón. El caso con asiento sin contabilizar se verifica en 2b.2, porque hasta el script 13 sus renglones están bloqueados por `DET_COMPRO_PROV_COND_CC`.
- [x] 2.7 Aplicar `pendientes/07-proc-set-semi-div-reng-prov-centro-costo.sql`. Verificar:
  - sin `P_COD_CENTRO_COSTO` (llamada con 4 parámetros, como el `SSQL` actual): `RESULTADO` 1 y staging con CC nulo;
  - con un CC válido en un comprobante no contabilizado: el staging lo guarda;
  - con un CC válido en el contabilizado: el staging queda con CC nulo;
  - con un CC inexistente (p. ej. 999999): `RESULTADO` 0, "El centro de costo 999999 no existe.".
- [x] 2.8 Aplicar `pendientes/08-proc-list-semi-div-reng-prov-centro-costo.sql`. Verificar que `COD_CENTRO_COSTO`/`CENTRO_COSTO` sean el elegido, o el del original si no se eligió o si el comprobante está contabilizado.
- [x] 2.9 Aplicar `pendientes/09-proc-get-calc-div-reng-prov-centro-costo.sql`. Verificar con 2 destinos con CC distintos (no contabilizado) que cada fila traiga su CC y que los montos sean los mismos que antes del cambio. En el contabilizado, con un destino de otra `COD_CUENTA_COMPRA`: `RESULTADO` 0 con "El comprobante está contabilizado y el artículo ...". El mismo caso con asiento sin contabilizar (`RESULTADO` 1) va en 2b.3.
- [x] 2.10 Aplicar `pendientes/10-proc-ins-div-renglon-prov-centro-costo.sql`. Verificar:
  - comprobante sin asiento: renglones nuevos con su `COD_CENTRO_COSTO` y suma de `TOTAL` sin cambios;
  - comprobante con asiento sin contabilizar: se verifica en 2b.3;
  - comprobante contabilizado: renglones nuevos con el CC del original y `ASIENTOS_MODULOS`/`IMPUTACIONES_DET_MOD` sin cambios (contar antes y después);
  - el SP ya no tiene `WHEN ANY` (`describe-procedure`).
- [x] 2.11 Aplicar `pendientes/11-proc-set-cambio-art-reng-prov-centro-costo.sql`. Verificar sin `P_COD_CENTRO_COSTO` (3 parámetros, como el `SSQL` actual), con un CC válido, con uno inexistente y en el contabilizado (devuelve el CC del original), mirando `COD_CENTRO_COSTO`/`CENTRO_COSTO` en la salida.
- [x] 2.12 Aplicar `pendientes/12-proc-upd-cambio-art-reng-prov-centro-costo.sql`. Verificar para el cambio de artículo los casos sin asiento y contabilizado de 2.10 (CC del renglón nuevo, y asiento de módulo sin cambios en el contabilizado). El caso con asiento sin contabilizar va en 2b.3.

## 2b. Base de datos: condicionales de centro de costo y parámetros sin `DEFAULT` (DESARROLLO)

Ver design.md, Decisiones 8 y 9. Comprobante de prueba con asiento sin contabilizar: 22898 (renglones con `DET_COMPRO_PROV_COND_CC`).

- [x] 2b.1 Extraer con `extract_ddl` la versión vigente de `PRV_VAL_RENG_ORIG_DIV_PROV` (13), `PROC_GET_CALC_DIV_RENG_PROV` (14), `PROC_INS_DIV_RENGLON_PROV` (15), `PRV_CALC_DIV_RENGLON_PROV` (16), `PROC_SET_SEMI_DIV_RENG_PROV` (17) y `PROC_SET_CAMBIO_ART_RENG_PROV` (18) a `rollback/<nombre del script>-rollback.sql`. `extract_ddl` no devuelve los `DEFAULT`: reponer a mano `DEFAULT 2` en `P_MIN_DESTINOS` (16) y `DEFAULT NULL` en `P_COD_CENTRO_COSTO` (17 y 18), comparando con `RDB$PROCEDURE_PARAMETERS.RDB$DEFAULT_SOURCE`.
- [x] 2b.2 Aplicar `pendientes/13-prv-val-reng-orig-div-prov-cond-cc.sql`. Verificar con `PROC_INS_SEMI_DIV_RENG_PROV`:
  - 22898 (asiento sin contabilizar, con condicionales): `RESULTADO` 1 y `ES_CONTABILIZADO` 0, que cierra el caso pendiente de 2.6;
  - un contabilizado con condicionales y sin otra dependencia (22834/1): `RESULTADO` 0 con el mensaje de dependencias;
  - el contabilizado sin condicionales de 2.6 (9936 o 6616): sigue con `RESULTADO` 1.
- [x] 2b.3 Con 22898 y 13 aplicado, cerrar los casos con asiento sin contabilizar de 2.9, 2.10 y 2.12:
  - `PROC_GET_CALC_DIV_RENG_PROV` con un destino de otra `COD_CUENTA_COMPRA`: `RESULTADO` 1 (2.9);
  - división confirmada: renglones nuevos con su CC, suma de `TOTAL` sin cambios, y sin `ASIENTOS_MODULOS`, `IMPUTACIONES_DET_MOD` ni `DET_COMPRO_PROV_COND_CC` del renglón original (2.10);
  - cambio de artículo confirmado en otro renglón con asiento sin contabilizar: lo mismo (2.12).

  Después, marcar 2.6, 2.9, 2.10 y 2.12 si sus demás casos ya estaban verificados.
- [x] 2b.4 Aplicar `pendientes/14-proc-get-calc-div-reng-prov-min-destinos.sql` y `pendientes/15-proc-ins-div-renglon-prov-min-destinos.sql` (pasan `P_MIN_DESTINOS` = 2). Verificar que compilen (`RDB$VALID_BLR` 1) y que `PROC_GET_CALC_DIV_RENG_PROV` devuelva lo mismo que antes para el staging de 22906/1.
- [x] 2b.5 Aplicar `pendientes/16-prv-calc-div-renglon-prov-sin-default.sql`. Verificar que `RDB$PROCEDURE_PARAMETERS` no tenga `DEFAULT` en `P_MIN_DESTINOS` y que `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV` y `PRV_CALC_CAMBIO_ART_PROV` sigan con `RDB$VALID_BLR` 1.

## 3. Webservices

- [x] 3.1 A los webservices `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV`: `agregar_parametro_webservice` `P_COD_CENTRO_COSTO` (`Integer`) y `modificar_webservice` para agregar `, @P_COD_CENTRO_COSTO` al final de su `SSQL`. Antes, confirmar con `consultar_webservice_por_nombre` el `SSQL` actual y con `consultar_parametros_webservice` cómo están registrados los parámetros existentes. Verificar con las mismas tools que quedó el parámetro y el `SSQL` nuevo.
- [x] 3.2 Con 3.1 hecho, aplicar `pendientes/17-proc-set-semi-div-reng-prov-sin-default.sql` (`P_COD_CENTRO_COSTO` obligatorio). Verificar que no tenga `DEFAULT` en `RDB$PROCEDURE_PARAMETERS`, que la llamada con 5 parámetros (CC válido y NULL) siga dando `RESULTADO` 1 y que la de 4 parámetros falle.
- [x] 3.3 Aplicar `pendientes/18-proc-set-cambio-art-reng-prov-sin-default.sql`, con la misma verificación que 3.2 (4 parámetros vs 3).

## 4. Controles y columnas (tools MCP)

- [x] 4.1 `crear_control` de `selDivCentroCosto` (SELECT AJAX, `COD_TIPO_CONTROL` 17, título "Centro de costo") en el contenedor 1708644 de `MODAL_DIVIDIR_RENGLON`, `RESPONSIVE` `col-md-4`, `DATASET` `SELECT * FROM PROC_GET_CENTROS_COSTOS`, clave `COD_CENTRO_COSTO`, descripción `DESCRIPCION`. Ubicarlo después de `selDivArticulo` con `mover_control` si hace falta.
- [x] 4.2 `crear_control` de `selCambioCentroCosto`, igual, en el contenedor 1708663 de `MODAL_CAMBIAR_ARTICULO`, después de `selCambioArticulo`. `modificar_control` de `selCambioArticulo` a `RESPONSIVE` `col-md-4`.
- [x] 4.3 `agregar_columna_grilla` `CENTRO_COSTO` (título "Centro de costo", texto, solo lectura, sin clase numérica) en `GRILLA_DIVISION` y en `GRILLA_CAMBIO_ARTICULO`, después de `DETALLE` (ordenar con `modificar_columna_grilla` si hace falta).
- [x] 4.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío, buscando cada ID en `<form>/form.json` y `<form>/form.html`: los dos selectores con su `DATASET` (base64 de `SELECT * FROM PROC_GET_CENTROS_COSTOS`) y la columna `CENTRO_COSTO` en las dos grillas.

## 5. Eventos y JS

- [x] 5.1 En `<form>/eventos/1111210261-FORM_SCRIPTS.js` (edición del archivo, código completo), región "División de renglón de artículo":
  - variables `divContabilizado`, `divCentroCostoOrig`, `divCentroCostoOrigTexto`, `cambioContabilizado`;
  - función `precargarCentroCosto(idSelector, codigo, texto, contabilizado)`: `clean()`, `selectItem(codigo, texto)` si hay código y deshabilita el selector si `contabilizado` es 1. Antes, confirmar en `<form>/api/jkselect.js` la firma de `enabled(...)`;
  - `abrirDivisionRenglon` y `abrirCambioArticulo`: con `RESULTADO` 1, guardar `ES_CONTABILIZADO` y `COD_CENTRO_COSTO_ORIG`/`CENTRO_COSTO_ORIG` de la respuesta de `PROC_INS_SEMI_DIV_RENG_PROV` y llamar a `precargarCentroCosto`;
  - `agregarRenglonDivision`: agregar `P_COD_CENTRO_COSTO` (valor de `selDivCentroCosto`, o `undefined` si está vacío) a su objeto de parámetros. Después de agregar, volver a precargar el CC original;
  - `calcularCambioArticulo`: agregar `P_COD_CENTRO_COSTO` (valor de `selCambioCentroCosto`, o `undefined`).

  Todo `callbackError` y `RESULTADO` ≠ 1 se sigue mostrando con `BSAlert` (sin cambios en ese manejo). Releer en frío contra el original y confirmar que no se perdió ninguna función (búsqueda, carga, guardar, archivos, división, cambio).
- [x] 5.2 Confirmar en `<form>/skills/esquema-eventos.json` (`relaciones_controles`) que `onSelectItem` corresponde a `COD_TIPO_CONTROL` 17. Después, `crear_evento_control` `onSelectItem` de `selCambioCentroCosto` → `calcularCambioArticulo();`.
- [x] 5.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `<form>/form.html` que estén `precargarCentroCosto`, el parámetro `P_COD_CENTRO_COSTO` en `agregarRenglonDivision` y `calcularCambioArticulo`, y el evento de `selCambioCentroCosto`.

## 6. Verificación

- [x] 6.1 Testing automatizado (Playwright): `1111210261-modificarComprobantesProveedores` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico y no hay que escribir un spec. Correr `npm test -- -g "modificarComprobantesProveedores"` (toolchain de `playwright/README.md`) y verificar que pase.
- [x] 6.2 Testing con Claude in Chrome sobre DESARROLLO, con los tres comprobantes de prueba:
  - no contabilizado, división: el selector viene con el CC del renglón, se agregan dos artículos con CC distintos, la grilla muestra cada CC antes y después de calcular, se confirma y `GRIDARTICULOS` se recarga; por SQL, los renglones tienen su CC y el asiento de módulo (si había) se borró;
  - no contabilizado, cambio de artículo: elegir artículo, cambiar el CC (la previsualización se recalcula con el CC nuevo), confirmar;
  - contabilizado: los dos selectores aparecen deshabilitados con el CC original; dividir y cambiar artículo siguen funcionando y el asiento queda intacto.
- [x] 6.3 Verificación manual (con confirmación del desarrollador, preferentemente con captura): layout de los selectores de centro de costo en los dos modales (que `selDivArticulo`, `selDivCentroCosto` y `txtDivTotal` entren en la fila y que `selCambioArticulo` y `selCambioCentroCosto` queden alineados).
