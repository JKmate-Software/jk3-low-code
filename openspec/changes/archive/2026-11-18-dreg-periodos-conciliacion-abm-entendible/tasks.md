# Tasks

Formulario: `JK3-ADA/Forms/1111210214-PeriodosConciliacionesBancarias/`
(`abm/PeriodosConciliacionesBancarias`). Scripts: `db-scripts/PeriodosConciliacionesBancarias/`
(ISO-8859-1). Antes de tocar el formulario, leer su `AGENTS.md`.

## 1. Base de datos

- [x] 1.1 Reverificar en DESARROLLO (al proponer no respondía; los datos se tomaron de
  `futuro64-test`): columnas y NOT NULL de `CONCILIACIONES_BANCARIAS` (design, Context), que
  `PROC_GET_TOTAL_SEMI_CARTOLA_BA` use `ACUMULA_SALDO_CARTOLA` como dice el design, y que no exista
  `PROC_VAL_PERIODO_CONCILIACION`. Si algo difiere, frenar y ajustar el design.
- [x] 1.2 Aplicar con confirmación (`jkmate-apply`)
  `db-scripts/PeriodosConciliacionesBancarias/pendientes/01-PROC_VAL_PERIODO_CONCILIACION.sql`
  (nuevo; inverso `DROP PROCEDURE` en el encabezado, sin rollback). Verificar con `SELECT` directos:
  - un período válido de una cuenta sin otros períodos en esas fechas → `RESULTADO = 1`;
  - extracto invertido y pendientes invertidos → `RESULTADO = 0` con los dos problemas, uno por línea;
  - las fechas de un período existente de otra cuenta y luego de la misma cuenta → superposición
    solo en el segundo caso, con `NRO_CONCILIACION` y fechas;
  - `P_COD_CONCILIACION_BANCARIA` de un período cerrado → mensaje de período cerrado con su fecha;
  - el mismo período abierto editado sin cambiar fechas → no se reporta superposición consigo mismo.
- [x] 1.3 Crear el webservice con `crear_webservice_desde_procedure` (`PROC_VAL_PERIODO_CONCILIACION`,
  linkeado al formulario 1111210214). Verificar con `consultar_parametros_webservice` los 6
  parámetros (fechas como `Date`) y que figure en `dependencias/dependencias.json`.

## 2. Estructura del formulario

- [x] 2.1 Antes de mover nada, guardar la versión vigente de cada control del formulario
  (`SELECT` sobre `PROCESOS_SISTEMAS_CONTROLES`, última `COD_MODIFICACION` por control) para
  compararla en la 2.6.
- [x] 2.2 Rótulos y obligatorios con `modificar_control` (design D2 y D7):
  - `ddlCuentasDeFondos`: "Cuenta bancaria", `REQUERIDO = 1`, `RESPONSIVE = col-md-6`.
  - `lblNombreBanco`: `RESPONSIVE = col-md-6`.
  - `CONTROL_FORM_111121379`: "Desde (fecha inicial del extracto)", `REQUERIDO = 1`, `col-md-4`.
  - `CONTROL_FORM_111121378`: "Hasta (fecha final del extracto)", `REQUERIDO = 1`, `col-md-4`.
  - `saldoincial`: "Saldo inicial según el extracto", `col-md-4`.
  - `CONTROL_FORM_111121388`: "Desde (movimientos del sistema)", `col-md-4`.
  - `CONTROL_FORM_111121387`: "Hasta (movimientos del sistema)", `REQUERIDO = 1`, `col-md-4`.
  - `CONTROL_FORM_111121377`: "Saldo final solo con la cartola importada" (el título admite hasta 50 caracteres), `col-md-12`.
- [x] 2.3 Estilos: con `modificar_control` sobre `CONTROL_FORM_111123244`, agregar las clases `.pcb-*`
  de secciones, estado y guía, conservando `.ordenarnum`.
- [x] 2.4 Con `crear_control` (HTMLBOX, `COD_TIPO_CONTROL = 29`, `col-md-12`, acentos como entidades
  HTML): `ayudaPeriodoConciliacion` (guía plegable: los dos rangos con un ejemplo de marzo 2026, saldo
  inicial negativo admitido, para qué sirve la opción avanzada), `secCuentaPeriodo` (título "Cuenta"
  + `<span id="estadoPeriodo">`), `secExtractoBanco` ("Extracto del banco"), `secMovimientosSistema`
  ("Movimientos del sistema a conciliar") y `secOpcionAvanzada` ("Opción avanzada").
- [x] 2.5 Ordenar según la tabla de design D1 (14 posiciones). `mover_control` dejó el orden invertido (toma "control anterior" al revés); se corrigió fijando `ORDEN` 1..14 con `modificar_control`, que no renumera hermanos.
- [x] 2.6 Comparar cada control preexistente contra lo guardado en la 2.1: fuera de lo pedido en la
  2.2/2.3, no debe haber cambiado nada (en especial `*_VAR*`, `SELECCION`, `BUSCADOR`, `CLASE`). Si
  algo se perdió, restaurarlo con `modificar_control` y anotarlo. Resultado: `INT_VAR1-3` pasaron de 0
  a NULL en los controles movidos y se restauraron a 0; `CLASE`/`PLACEHOLDER`/`AYUDA`/`POR_DEFECTO`
  vacíos quedaron en NULL (la tool convierte '' en NULL; no se puede revertir por MCP); `jk_Moneda`,
  `CAMPO` y `DATASET` intactos; los controles inactivos no cambiaron.
- [x] 2.7 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`. Verificar en frío:
  - en `form.json` (buscando cada ID): títulos, `REQUERIDO` y `RESPONSIVE` de la 2.2, y los 5
    HTMLBOX nuevos;
  - en `form.html`: el orden de la tabla D1 y `#estadoPeriodo` dentro de `secCuentaPeriodo`.

## 3. Eventos

- [x] 3.1 `eventos/1111210214-FORM_SCRIPTS.js`: escribir el archivo completo y releerlo contra el
  original (design D5). Funciones nuevas `cargarBancoDeCuenta`, `mostrarEstadoPeriodo`,
  `proponerPendientesHasta`, `validarPeriodoConciliacion` (y la de KEYPRESS si hace falta, 3.6);
  `CargarBanco`, `carcarbancoselect`, `CalcularHoraDesdeEntero` y `validardts` comentadas con fecha.
  Sin `alert`, sin `CallWebService`, sin variables implícitas; todo error de webservice con
  `BSAlert`.
- [x] 3.2 `FORM_ONLOADRECORD.js` → `cargarBancoDeCuenta(...)` + `mostrarEstadoPeriodo(row)`;
  `DDLCUENTASDEFONDOS_ONSELECTITEM.js` → `cargarBancoDeCuenta(value)`. Archivos completos y relectura.
  Verificar en pantalla que el banco aparece al abrir un período y al cambiar la cuenta, y que el
  estado dice "Abierto" o "Cerrado el …" según el período.
- [x] 3.3 Crear `FORM_ONAFTERNEWRECORD` con `crear_evento_formulario` (código de evento confirmado en
  `skills/esquema-eventos.json`) que muestre "Nuevo" en `#estadoPeriodo`. Verificar en un alta.
- [x] 3.4 Reescribir `FORM_ONBEFOREINSERTRECORD.js` y `FORM_ONBEFOREUPDATERECORD.js`:
  `if (!validarPeriodoConciliacion()) return false;` y la línea existente de `formatearNumero` del
  saldo sin cambios. Confirmar en pantalla el formato de `#abm-clave` en una edición (lo que manda
  `P_COD_CONCILIACION_BANCARIA`) y que en un alta va `undefined`. Verificar los escenarios de
  "Validación del período antes de guardar" del spec.
- [x] 3.5 Crear con `crear_evento_control` el evento de `CONTROL_FORM_111121378` (tipo según
  `relaciones_controles` de INPUT DATE2, 27, en `skills/esquema-eventos.json`) que llame
  `proponerPendientesHasta()`. Verificar los dos escenarios de "Pendientes hasta propuesto".
- [x] 3.6 Saldo negativo: verificar en pantalla si `CONTROL_FORM_111121384_KEYPRESS`
  (`validaNumericos`) deja tipear `-`. Si no, reescribir el KEYPRESS para usar la función de
  FORM_SCRIPTS que admite un `-` inicial (design D6). Verificar que -1500,00 se guarda como `-1500`. Implementado de antemano (`permitirSaldoConSigno`, KEYPRESS reescrito): falta confirmar en pantalla que `formatearNumero` conserva el signo al guardar.
- [x] 3.7 Ejecutar `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío en `form.json`
  los eventos nuevos (`FORM_ONAFTERNEWRECORD`, evento de `CONTROL_FORM_111121378`).

## 4. Documentación

- [x] 4.1 `docs/auditorias/conciliacion-bancaria/tutorial-conciliacion-bancaria.md` §3: rótulos y
  secciones nuevas, estado del período, validaciones al guardar, saldo negativo admitido, opción
  avanzada explicada. Verificar que cada rótulo citado coincide con `form.json`.
- [x] 4.2 `docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md`: marcar P-01,
  P-02, P-03 y P-04 (salvo `formatearNumero`, que sigue abierto) como resueltos en DESARROLLO por
  este change, con una sección "Paso 2" como la §10.

## 5. Testing

- [ ] 5.1 **Testing automatizado (Playwright):** el formulario ya está en
  `playwright/formularios.json` (1111210214), así que lo cubre el smoke genérico y no hay spec que
  escribir. Correr `npm test -- -g "PeriodosConciliacionesBancarias"` desde el toolchain de
  Playwright (ver `playwright/README.md`; nunca `npm install` sobre `Z:`) y verificar que pasa.
- [x] 5.2 **Verificación manual** (layout y reglas de negocio que el smoke no cubre), con
  confirmación del desarrollador y, de preferencia, captura. Confirmado por el desarrollador el 2026-11-18 en DESARROLLO ("se ve bien"):
  - la pantalla muestra las cuatro secciones, la guía y el estado;
  - un período mensual nuevo válido se guarda;
  - uno superpuesto con otro de la misma cuenta es rechazado con el número del otro período;
  - un período cerrado no se puede guardar modificado;
  - un saldo inicial negativo se guarda.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando el desarrollador apruebe la verificación.
- Pendiente fuera de alcance: quitar `formatearNumero` del saldo (EVT-01), verificando antes cómo
  postea el ABM un control `jk_Moneda`.
- Siguiente paso del plan: importación (`PROC_IMPORT_CARTOLA` y `abm/ImportarCartola`).
