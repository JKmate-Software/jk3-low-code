# Tasks

## 1. Stored procedure (BD, DESARROLLO)

- [x] 1.1 Extraer el DDL vigente de `PROC_DET_REM_CIRCUITOS_COMPRAS` con `extract_ddl` de `jk3-DESARROLLO`,
  envuelto en `SET TERM`, a `db-scripts/autorizacion_nota_pedido/rollback/proc-det-rem-circuitos-compras-rollback.sql`.
  Verificar que el cuerpo coincide con el que usó el script pendiente (salvo las líneas marcadas
  "ticket 75576"); si difiere, actualizar el pendiente antes de seguir.
- [x] 1.2 Aplicar `db-scripts/autorizacion_nota_pedido/pendientes/proc-det-rem-circuitos-compras.sql` en
  DESARROLLO (flujo de `jkmate-apply`: ok explícito del programador, `execute-query` de `firebird-desarrollo`
  con `change`). Verificar con `describe-procedure` que la firma es la misma (4 entradas, salida
  `SEMI_ORDEN_COMPRA_FILTRO`) y que el cuerpo contiene `EXIGE_AUTORIZACION`.
- [x] 1.3 Verificar el filtro en DESARROLLO con `SELECT` (solo lectura): por cada tramo de
  `DET_CIRCUITOS_MODELOS` con `COD_PROCESO_HASTA` igual al proceso de remisión, el `ES_PROCESO_AUTORIZACION`
  de su proceso desde, y qué OC listaría cada uno (con y sin `COD_USUARIO_AUTORIZO`). Si DESARROLLO no tiene un
  circuito sin paso de autorización, dejar documentado el resultado con la misma consulta en plenitud-prod
  (solo lectura) contra los modelos 27 y 37.
- [x] 1.4 `PROC_GET_DET_CIRCUITOS_COMPRAS`: extraer el DDL vigente con `extract_ddl` a
  `db-scripts/autorizacion_nota_pedido/rollback/proc-get-det-circuitos-compras-rollback.sql` (con `SET TERM`) y
  confirmar que sigue devolviendo `UNIDAD` (si cambió, revisar el pendiente). Aplicar
  `db-scripts/autorizacion_nota_pedido/pendientes/proc-get-det-circuitos-compras.sql` en el mismo grupo que 1.2
  (un solo ok). Verificar con `describe-procedure` 6 entradas y 54 salidas, sin `UNIDAD` y con las cuatro de
  unidades, y que `HASH(RDB$PROCEDURE_SOURCE)` coincide con el de honduras (`firebird-clientes`, solo lectura).

## 2. JS del formulario `autorizacion_nota_pedido` (1002011559)

- [x] 2.1 Tomar el formulario `abm/autorizacion_nota_pedido` (VCS: SOLICITUD APROBADA) con
  `jkmate-form-checkout` y verificar que aparece montado en `JK3-ADA/Forms/1002011559-autorizacion_nota_pedido/`;
  leer su `AGENTS.md`.
- [x] 2.2 Buscar en `eventos/` (FORM_SCRIPTS, FORM_ONLOAD y eventos de control) toda llamada a
  `cargarDatosEnGrilla` que use su valor de retorno y anotar si alguna compara contra `"Error"`. Verificar con
  `Grep` sobre la carpeta `eventos/`.
- [x] 2.3 En FORM_SCRIPTS (evento 1030), función `cargarDatosEnGrilla`: el `else` de
  `resultados.length > 0` devuelve `"SIN_DATOS"` en vez de `"Error"` (la línea vieja queda comentada con fecha).
  Ajustar cualquier llamada de 2.2 que comparara contra `"Error"`. Escribir el código completo y releer en frío
  contra el original, verificando que no se perdió código (cantidad de funciones y líneas esperada).
- [x] 2.4 En FORM_ONLOAD (evento 1000), rama del filtro de Tareas Pendientes: si
  `param_modalidad == 'REM_ORDEN_COMPRA'` y `resultado == "SIN_DATOS"`, mostrar
  `BSAlert("No hay órdenes de compra pendientes de remitir para el perfil y filtro seleccionados.")`, comentar
  que sin datos es un caso válido, y seguir como en el éxito (`borrarFiltrosTablaTempFiltro()`). Las demás
  modalidades conservan el mensaje actual. Escribir el código completo y releer en frío contra el original.
- [x] 2.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en lectura fresca de `form.html`
  que el texto del aviso nuevo y `"SIN_DATOS"` están presentes.

## 3. Verificación integrada

- [x] 3.1 Testing con Claude in Chrome en DESARROLLO: abrir la remisión de OC desde Tareas Pendientes con un
  perfil sin OC pendientes y verificar que aparece el aviso "No hay órdenes de compra pendientes de remitir..."
  y no el de error; con una OC pendiente de un circuito sin paso de autorización (sin `COD_USUARIO_AUTORIZO`),
  verificar que la grilla `ORDENES_COMPRAS` la lista, que las columnas `CLAVE_UNIDAD_STOCK` y
  `CLAVE_UNIDAD_COMPRA` muestran la unidad del artículo, y que se puede remitir. Si DESARROLLO no tiene datos para
  el segundo caso, cargarlos como datos de prueba (directo en DESARROLLO) y documentarlo.
  **Hecho en plenitud-test (2026-12-03, a pedido del desarrollador, que aplicó ahí los SP y el formulario):**
  usuario JAKEMATE, perfil COMPRAS MEDELLIN, entrada por Circuitos Posibles → Tareas Pendientes.
  - OC de prueba cargada por pantalla: C-0001-00000012 (cod 99676), CAMPOS DE PAZ, DF1020, circuito 27
    (Orden de compra → Remisión, sin autorización), observaciones "PRUEBA ticket 75576". La remisión la listó
    con UNI COMPRA/UNI STOCK = UNIDAD y se remitió OK (`COD_USUARIO_REMITIO` = 246, historial 27/30, 27/32).
  - Sin datos: misma URL con `COD_FILTRO_CIRCUITO=-1` → aviso "No hay órdenes de compra pendientes de
    remitir..." en lugar del error.
  - Fuera de alcance (previo al change): abrir la remisión desde el menú Compras → "Remisión de orden de compra"
    (sin parámetros) sigue mostrando "Ocurrió un error al intentar generar las ordenes de compras." porque
    FORM_ONLOAD compara `null` contra `""`. Los usuarios entran por Circuitos Posibles.
- [x] 3.2 Testing automatizado (Playwright): `autorizacion_nota_pedido` ya está en `playwright/formularios.json`;
  el smoke genérico lo cubre. Correr `npm test -- -g "autorizacion_nota_pedido"` y verificar que pasa.
  **No aplica (2026-12-02, decisión del desarrollador):** el formulario solo funciona abierto desde un circuito
  de compras; suelto, el smoke falla con "Ocurrió un error al intentar generar las ordenes de compras." (rama
  previa al change). Se excluyó del ritual genérico en `playwright/formularios.json`
  (`excluirDelRitualGenerico: true`, con motivo).
- [x] 3.3 Verificación manual (requiere confirmación del desarrollador con captura): con un perfil en modalidad
  `AUT_ORDEN_COMPRA` sin OC pendientes, el formulario sigue mostrando el mensaje de siempre (sin cambios fuera de
  la remisión).
  **Cerrada (2026-12-03):** el desarrollador confirmó que el circuito funciona bien, también en otros clientes,
  y pidió cerrar la task. No se adjuntó captura.

## Workflow follow-up

- Pase a Plenitud: su JS es más viejo que DESARROLLO; coordinar la publicación del formulario y la migración
  del SP (ClienteFlutterMigraciones) al archivar.
- Archivar con `jkmate-archive` (mensaje de cierre al ticket #75576 con ok).
