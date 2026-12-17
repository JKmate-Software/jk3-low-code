# Tasks

## 1. Base de datos (promed-test)

Los scripts estan en `db-scripts/ListaPrecioArticulos/pendientes/`. `jkmate-apply` pide el ok del programador antes de aplicarlos; no hay task de ejecucion.

- [x] 1.1 Confirmar con `describe-table` en `promed-test` que `LISTAS_PRECIOS_ARTICULOS` tiene todas las columnas de `auditoria-lista-precio-cab.sql` con los mismos tipos y que existen `CAT_MARGENES_VENTAS.CATEGORIA`, `CAT_DESCUENTOS.CATEGORIA`, `MONEDAS.MONEDA`, `EMPRESAS.RAZON_SOCIAL` y `USUARIOS.NOMBRE`; ajustar el script si difieren. Verificacion: el resultado de cada `describe-table` coincide con el script.
- [x] 1.2 Aplicar `auditoria-lista-precio-cab.sql` (secuencia, tabla, indice y los dos procedures) y pasarlo a `aplicados/`. Verificacion: `describe-procedure` de ambos devuelve los parametros esperados y `SELECT COUNT(*) FROM AUDITORIA_LISTA_PRECIO_CAB` da 0.
- [ ] 1.3 Probar los procedures con una lista de prueba: `ALTA` graba 1 fila; `MODIFICACION` sin cambios no graba; `MODIFICACION` con un cambio graba una fila; `PROC_GET_AUDIT_LISTA_PRECIO_CAB` devuelve `CAMPOS_MODIFICADOS` correcto. Restaurar el valor original y borrar las filas de prueba solo con ok del desarrollador. Verificacion: las filas devueltas coinciden con lo esperado en cada caso.
- [ ] 1.4 Opcional, con ok aparte: aplicar `auditoria-lista-precio-cab-baseline.sql`. Verificacion: una fila `INICIAL` por cada lista de `LISTAS_PRECIOS_ARTICULOS`, y al repetirlo no inserta nada.

## 2. Webservices

- [x] 2.1 Con `crear_webservice_desde_procedure` crear `PROC_INS_AUDIT_LISTA_PRECIO_CAB` y `PROC_GET_AUDIT_LISTA_PRECIO_CAB` en DESARROLLO (tomarlos antes con las tools VCS si corresponde) y `linkear_webservice_formulario` al formulario 1111210196. Verificacion: aparecen en `dependencias/dependencias.json` y `consultar_parametros_webservice` lista los parametros sin duplicados (`P_COD_LISTA_PRECIO_ARTICULO`, `P_ACCION`, `P_COD_USUARIO` / `P_FECHA_DESDE`, `P_FECHA_HASTA`).
- [x] 2.2 Confirmar los nombres de parametro registrados contra `PARAMS_METODOS_WEBSERV` antes de usarlos en JS. Verificacion: el JS usa exactamente esos nombres.

## 3. Formulario `abm/ListaPrecioArticulos` (1111210196)

Antes de empezar, confirmar que el formulario sigue tomado por el desarrollador en esta instancia.

- [x] 3.1 Evento `onAfterInsertRecord` con `crear_evento_formulario`: llama a `AuditarCabeceraLista(clave, "ALTA")`; y `onAfterUpdateRecord` con `AuditarCabeceraLista(clave, "MODIFICACION")`. Verificacion: ambos eventos figuran en `form.json`/`eventos.json` tras compilar.
- [x] 3.2 (Nota 2026-12-17: la llamada es SINCRONICA, `asincrono = false`, porque `cABMForm.js` hace `location.href` justo despues de `FORM_ONAFTER*RECORD` y cancelaba la llamada asincrona; validado en local por el desarrollador.) En `FORM_SCRIPTS` (edicion del `.js` existente): `AuditarCabeceraLista(clave, accion)` con `WebserviceJKMT.Ejecutar("PROC_INS_AUDIT_LISTA_PRECIO_CAB", {...})`, `COD_USUARIO` del usuario logueado, `BSAlert` ante `callbackError` y ante `RESULTADO != 1`. Verificacion: al guardar una lista aparece la fila en `AUDITORIA_LISTA_PRECIO_CAB` con el usuario correcto.
- [x] 3.3 Con `crear_control`: boton "Ver registro de modificaciones" junto a `btnDetListaPrecio` (deshabilitado sin `CODIGO`, igual que ese boton) y un `MODAL` con dos `INPUT DATE2` (desde/hasta), un boton "Buscar" y un contenedor HTML para la tabla; con `crear_evento_control` el click del boton. Verificacion: los IDs reales figuran en `form.json` y `form.html` tras compilar.
- [x] 3.4 En `FORM_SCRIPTS`: carga y renderizado del historial con `PROC_GET_AUDIT_LISTA_PRECIO_CAB` (fechas con `moment` a `YYYY-MM-DD`, hasta con `23:59:59`), "Sin registros" cuando no hay filas, error visible con `BSAlert`. Verificacion: se prueba con una lista con y sin historial.
- [x] 3.5 `compilar_y_previsualizar` y releer `form.json`/`form.html` en frio. Verificacion: `exitoso: true` y los controles nuevos con sus IDs.

## 4. Pruebas

- [ ] 4.1 Testing automatizado (Playwright): comprobar si `1111210196` figura en `playwright/formularios.json`; si figura, el smoke generico lo cubre y se corre con `npm test -- -g "ListaPrecioArticulos"`; si no, no hay spec que escribir salvo que se necesite un paso previo. Verificacion: el comando termina sin fallas.
- [ ] 4.2 Verificacion manual en `promed-test` (tras subir el formulario desde el IDE), con confirmacion del desarrollador y captura: alta de una lista; modificar vigencia y guardar; guardar sin cambios; ver el registro con filtro de fechas; lista sin historial; boton deshabilitado en alta sin guardar. Verificacion: el desarrollador confirma cada caso.

## Workflow follow-up

- Subir el formulario a promed desde el IDE y avisar a Promed.
- Archivar el change solo cuando el desarrollador lo pida.
