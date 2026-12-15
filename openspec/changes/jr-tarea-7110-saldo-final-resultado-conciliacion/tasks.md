# Tasks

## 1. Base de datos

- [ ] 1.1 Aplicar `db-scripts/PeriodosConciliacionesBancarias/pendientes/01-PROC_GET_TOTALES_CONCILIACION.sql` en DESARROLLO (SP nuevo, solo lectura; flujo de confirmación de `jkmate-apply`) y moverlo a `aplicados/`. Se verifica con `SELECT * FROM PROC_GET_TOTALES_CONCILIACION(2329)`: `RESULTADO = 1`, `CONCILIADO_DEBE = 1206.12`, `TOTAL_CONCILIACION = 6042.45`; con `(967)`: `PENDIENTE_TOTAL = 23041`, `TOTAL_CONCILIACION = 139632.54`; con `(-1)` y `(NULL)`: `RESULTADO = 0` con `MENSAJE_ERROR`.
- [ ] 1.2 `crear_webservice_desde_procedure` con `PROC_GET_TOTALES_CONCILIACION`, linkeado al formulario 1111210214. Se verifica con la respuesta de la tool, el parámetro `P_COD_CONCILIACION` en `consultar_parametros_webservice` y el webservice en `dependencias/dependencias.json`.

## 2. Saldo final

- [ ] 2.1 `crear_control` INPUT TEXT (1) `saldoFinal`: `CAMPO` `SALDO_FINAL`, `TITULO` "Saldo final según el extracto", `CLASE` `jk_Moneda`, `REQUERIDO` 0, `RESPONSIVE` `col-md-4`, en la sección 2 justo después de `saldoincial` (ajustar `ORDEN` con `mover_control`/`modificar_control`). Si la tool avisa "No se obtuvo ID", completar las propiedades con `modificar_control`. Se verifica con la respuesta de la tool.
- [ ] 2.2 `crear_evento_control` keypress sobre `saldoFinal` (antes, confirmar el tipo de evento en `relaciones_controles` de `skills/esquema-eventos.json` para el tipo 1) con el cuerpo `return permitirSaldoConSigno(event);`, igual que `CONTROL_FORM_111121384_KEYPRESS`. Se verifica releyendo el `.js` creado en `eventos/`.

## 3. Sección de resultado

- [ ] 3.1 `crear_control` HTMLBOX (29) `secResultadoConciliacion` después de `CONTROL_FORM_111121377` (sección 4), con `TEXTO` `<div class="pcb-sec"><span class="pcb-sec-num">5</span><span class="pcb-sec-tit">Resultado de la conciliaci&oacute;n</span><span class="pcb-sec-sub">C&oacute;mo qued&oacute; el per&iacute;odo, igual que en desktop</span></div>` y `RESPONSIVE` `col-md-12`. Se verifica con la respuesta de la tool.
- [ ] 3.2 `crear_control` de los 10 STATIC (6) de design.md (decisión 2), en ese orden después de `secResultadoConciliacion`, cada uno con `CLASE` `jk_Moneda`, `RESPONSIVE` `col-md-4`, sin `CAMPO`, y `TITULO` "Conciliado - Debe" / "Conciliado - Haber" / "Conciliado - Total" / "Pendientes - Debe" / ... / "Total conciliación" / "Pendientes de conciliar - Debe" / "Pendientes de conciliar - Haber" / "Pendientes de conciliar - Total". Se verifica con la respuesta de cada llamada.
- [ ] 3.3 Reescribir completo `eventos/1111210214-FORM_SCRIPTS.js` agregando `cargarTotalesConciliacion(codPeriodo)` y `mostrarTotalesConciliacion(fila)` según design.md (decisión 4): objeto de parámetros propio `{ P_COD_CONCILIACION: codPeriodo }`, `BSAlert` ante error de invocación, `RESULTADO != 1` o respuesta vacía, importes vacíos en esos casos, y valores sin formatear (EVT-01). Se verifica releyendo en frío el archivo contra el original: todas las funciones previas intactas.
- [ ] 3.4 Reescribir completos `FORM_ONLOADRECORD` (agregar `cargarTotalesConciliacion(codPeriodoActual);` después de `mostrarEstadoPeriodo(row);`) y `FORM_ONAFTERNEWRECORD` (agregar `mostrarTotalesConciliacion(null);`). Se verifica releyendo ambos `.js` en frío.

## 4. Compilación y verificación

- [ ] 4.1 `compilar_y_previsualizar` (formId 1111210214) y esperar `exitoso: true`.
- [ ] 4.2 Verificación en frío de `form.json`: `saldoFinal` con `SALDO_FINAL`, `jk_Moneda`, `REQUERIDO` 0 y su keypress; `secResultadoConciliacion` y los 10 STATIC con `jk_Moneda`, en el orden de la sección 5 (después de `CONTROL_FORM_111121377`).
- [ ] 4.3 Verificación en frío de `form.html`: `#saldoFinal` y los 10 `#lbl*` presentes con la clase `jk_Moneda`, y `FORM_SCRIPTS` con las dos funciones nuevas.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `PeriodosConciliacionesBancarias` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) sin spec nuevo. Correr `npm test -- -g "PeriodosConciliacionesBancarias"` y verificar que pase.
- [ ] 5.2 Verificación manual (el desarrollador, con captura o descripción explícita): abrir el período 2329 y comparar con la captura de desktop: `saldoFinal` 6.162,45; Conciliado 1.206,12 / 0,00 / 1.206,12; Pendientes en cero; Total conciliación 6.042,45; Pendientes de conciliar en cero; importes con formato de moneda y no editables.
- [ ] 5.3 Verificación manual de guardado (el desarrollador): en un período abierto, cargar 7000,50 en `saldoFinal`, guardar y confirmar con `SELECT SALDO_FINAL FROM CONCILIACIONES_BANCARIAS` que quedó 7000.5; repetir con -250 y con el campo vacío (queda NULL, sin marca de obligatorio). Si el valor se graba mal sin `formatearNumero`, aplicar el mismo formateo que `saldoincial` en los `FORM_ONBEFORE*` y anotarlo en design.md como excepción a EVT-01.
- [ ] 5.4 Verificación manual de alta (el desarrollador): "Nuevo" muestra la sección de resultado en 0,00 sin ningún `BSAlert`.

## Workflow follow-up

- Señalar al desarrollador el `formatearNumero` existente sobre `saldoincial` (EVT-01), fuera de este change.
- Archivar con `jkmate-archive` y enviar el formulario por VCS.
