## 1. Base de datos

- [x] 1.1 Crear el SP `PROC_GET_NRO_CAJA_X_MOV` con `db-scripts/cierre_caja/pendientes/PROC_GET_NRO_CAJA_X_MOV.sql`
  (`CREATE` nuevo; rollback `DROP` en el encabezado). Verificar en DESARROLLO:
  `SELECT * FROM PROC_GET_NRO_CAJA_X_MOV(<COD_MOVIMIENTO real de MOVIMIENTOS_CAJAS>)` devuelve
  `RESULTADO` = 1, `NUMERO_CAJA` igual a `MOVIMIENTOS_CAJAS.NUMERO_CAJA` y el `ALIAS` del usuario; con un
  código inexistente y con `NULL`, `RESULTADO` = 0 y `MENSAJE_ERROR` informado.

## 2. Webservice

- [x] 2.1 Montar Cierre Caja Jk3 con `tomar_formulario_inspeccion` (`1111210249`) y leer su `AGENTS.md`;
  verificar que `eventos/` tiene el `FORM_SCRIPTS` y que coincide con la versión 170103 (2026-09-03) de
  `PROCESOS_SISTEMAS_EVENTOS`.
- [x] 2.2 Dar de alta y linkear el webservice con `crear_webservice_desde_procedure`
  (`nombreProcedure: PROC_GET_NRO_CAJA_X_MOV`, formulario `1111210249`). Verificar con
  `listar_webservices_del_formulario` y en `dependencias/dependencias.json`, y confirmar con
  `consultar_parametros_webservice` el nombre real del parámetro (`P_COD_MOVIMIENTO`).

## 3. JS del cierre

- [x] 3.1 Verificar si `ConvertirEnteroAHora` está disponible en el runtime de `1111210249` (búsqueda en el
  JS global/plantilla o prueba en la vista previa); anotar el resultado para 3.2 (design, decisión 4).
- [x] 3.2 Editar `btnAceptar_Click` en `FORM_SCRIPTS` (Edit sobre el `.js` existente, código completo):
  - tomar de `GRILLACUENTAS` la primera fila con `COD_MOVIMIENTO` informado;
  - llamar `PROC_GET_NRO_CAJA_X_MOV` después de `PROC_SET_CERRAR_CAJAS` y armar `T_TITULO` =
    `"Consulta de Caja, sesión: " + NUMERO_CAJA + " para Usuario: " + USUARIO_CAJA`; sin datos,
    `"Consulta de Caja para Usuario: " + _usuario.ALIAS`;
  - `T_SUB_TITULO`: hora de apertura desde `HORA_APERTURA` en segundos → `HH:mm:ss`;
  - eliminar el `2121` fijo (comentando la línea vieja con fecha, según convención).
  Verificar releyendo el `.js` en frío contra la versión 170103: el resto de las funciones
  (`CargarDatosSistemaActual`, `ConsultarCerrarCuentasCajas`, `CargarGrillaDetalle`) sin cambios.
- [x] 3.3 `compilar_y_previsualizar` de `1111210249`, esperar `exitoso: true` y buscar en `form.html`
  (lectura fresca) `PROC_GET_NRO_CAJA_X_MOV` y la ausencia de `2121`.

## 4. Verificación

- [x] 4.1 Testing automatizado (Playwright): `1111210249` (`CierreCaja`) ya está en
  `playwright/formularios.json`, lo cubre el smoke genérico; correr `npm test -- -g "1111210249"`
  (el filtro con espacios se parte en `run-tests.js`). Smoke solamente: no valida el cierre ni el reporte.
  Resultado 2026-10-22: 1 passed en DESARROLLO.
- [x] 4.2 Verificación manual (requiere confirmación del desarrollador, con captura del reporte): en
  DESARROLLO, abrir una caja de prueba, cerrarla con un usuario operador distinto del usuario de caja y
  constatar que el reporte emitido muestra `sesión: <NUMERO_CAJA>` y el alias de la caja, y que la hora
  de apertura es la real y anterior al cierre; previsualizar la misma caja desde Consulta de Caja JK3
  (`1111210224`) y comparar `T_TITULO` y `T_SUB_TITULO` (deben coincidir salvo los segundos de cierre).
  Resultado 2026-10-22: el desarrollador cerró la caja 11 de JAKEMATE (apertura 05/11/2024 11:01:09,
  cierre 22/10/2026 16:31:45 según `MOVIMIENTOS_CAJAS`) y confirmó que el reporte se ve bien (confirmación
  verbal, sin captura). Sin cubrir: operador distinto del usuario de caja (en JAKEMATE son el mismo).
