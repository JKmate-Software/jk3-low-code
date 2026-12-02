# Tasks

## 1. Stored procedure (BD, DESARROLLO)

- [ ] 1.1 Extraer el DDL vigente de `PROC_DET_REM_CIRCUITOS_COMPRAS` con `extract_ddl` de `jk3-DESARROLLO`,
  envuelto en `SET TERM`, a `db-scripts/autorizacion_nota_pedido/rollback/proc-det-rem-circuitos-compras-rollback.sql`.
  Verificar que el cuerpo coincide con el que usó el script pendiente (salvo las líneas marcadas
  "ticket 75576"); si difiere, actualizar el pendiente antes de seguir.
- [ ] 1.2 Aplicar `db-scripts/autorizacion_nota_pedido/pendientes/proc-det-rem-circuitos-compras.sql` en
  DESARROLLO (flujo de `jkmate-apply`: ok explícito del programador, `execute-query` de `firebird-desarrollo`
  con `change`). Verificar con `describe-procedure` que la firma es la misma (4 entradas, salida
  `SEMI_ORDEN_COMPRA_FILTRO`) y que el cuerpo contiene `EXIGE_AUTORIZACION`.
- [ ] 1.3 Verificar el filtro en DESARROLLO con `SELECT` (solo lectura): por cada tramo de
  `DET_CIRCUITOS_MODELOS` con `COD_PROCESO_HASTA` igual al proceso de remisión, el `ES_PROCESO_AUTORIZACION`
  de su proceso desde, y qué OC listaría cada uno (con y sin `COD_USUARIO_AUTORIZO`). Si DESARROLLO no tiene un
  circuito sin paso de autorización, dejar documentado el resultado con la misma consulta en plenitud-prod
  (solo lectura) contra los modelos 27 y 37.

## 2. JS del formulario `autorizacion_nota_pedido` (1002011559)

- [ ] 2.1 Tomar el formulario `abm/autorizacion_nota_pedido` (VCS: SOLICITUD APROBADA) con
  `jkmate-form-checkout` y verificar que aparece montado en `JK3-ADA/Forms/1002011559-autorizacion_nota_pedido/`;
  leer su `AGENTS.md`.
- [ ] 2.2 Buscar en `eventos/` (FORM_SCRIPTS, FORM_ONLOAD y eventos de control) toda llamada a
  `cargarDatosEnGrilla` que use su valor de retorno y anotar si alguna compara contra `"Error"`. Verificar con
  `Grep` sobre la carpeta `eventos/`.
- [ ] 2.3 En FORM_SCRIPTS (evento 1030), función `cargarDatosEnGrilla`: el `else` de
  `resultados.length > 0` devuelve `"SIN_DATOS"` en vez de `"Error"` (la línea vieja queda comentada con fecha).
  Ajustar cualquier llamada de 2.2 que comparara contra `"Error"`. Escribir el código completo y releer en frío
  contra el original, verificando que no se perdió código (cantidad de funciones y líneas esperada).
- [ ] 2.4 En FORM_ONLOAD (evento 1000), rama del filtro de Tareas Pendientes: si
  `param_modalidad == 'REM_ORDEN_COMPRA'` y `resultado == "SIN_DATOS"`, mostrar
  `BSAlert("No hay órdenes de compra pendientes de remitir para el perfil y filtro seleccionados.")`, comentar
  que sin datos es un caso válido, y seguir como en el éxito (`borrarFiltrosTablaTempFiltro()`). Las demás
  modalidades conservan el mensaje actual. Escribir el código completo y releer en frío contra el original.
- [ ] 2.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en lectura fresca de `form.html`
  que el texto del aviso nuevo y `"SIN_DATOS"` están presentes.

## 3. Verificación integrada

- [ ] 3.1 Testing con Claude in Chrome en DESARROLLO: abrir la remisión de OC desde Tareas Pendientes con un
  perfil sin OC pendientes y verificar que aparece el aviso "No hay órdenes de compra pendientes de remitir..."
  y no el de error; con una OC pendiente de un circuito sin paso de autorización (sin `COD_USUARIO_AUTORIZO`),
  verificar que la grilla `ORDENES_COMPRAS` la lista y que se puede remitir. Si DESARROLLO no tiene datos para
  el segundo caso, cargarlos como datos de prueba (directo en DESARROLLO) y documentarlo.
- [ ] 3.2 Testing automatizado (Playwright): `autorizacion_nota_pedido` ya está en `playwright/formularios.json`;
  el smoke genérico lo cubre. Correr `npm test -- -g "autorizacion_nota_pedido"` y verificar que pasa.
- [ ] 3.3 Verificación manual (requiere confirmación del desarrollador con captura): con un perfil en modalidad
  `AUT_ORDEN_COMPRA` sin OC pendientes, el formulario sigue mostrando el mensaje de siempre (sin cambios fuera de
  la remisión).

## Workflow follow-up

- Pase a Plenitud: su JS es más viejo que DESARROLLO; coordinar la publicación del formulario y la migración
  del SP (ClienteFlutterMigraciones) al archivar.
- Archivar con `jkmate-archive` (mensaje de cierre al ticket #75576 con ok).
