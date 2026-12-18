## 1. Preparación

- [ ] 1.1 Tomar `abm/ordenescompra` (1002011537) con `jkmate-form-checkout` (en la central: SOLICITUD APROBADA) y verificar que `JK3-ADA/Forms/1002011537-ordenescompra/` queda montado; leer su `AGENTS.md`.
- [ ] 1.2 Extraer el estado actual de `PROC_CTRL_NRO_COMPPROV` de DESARROLLO con `extract_ddl` a `db-scripts/ordenescompra/rollback/rg-75336-proc-ctrl-nro-compprov-rollback.sql` y verificar que el archivo tiene el `CREATE OR ALTER` completo.

## 2. Base de datos (DESARROLLO)

- [ ] 2.1 Aplicar `db-scripts/ordenescompra/pendientes/rg-75336-proc-ctrl-nro-compprov.sql` (rama `PRJ_COLOMBIA` de `PROC_CTRL_NRO_COMPPROV`, misma firma). Verificar con `SELECT * FROM PROC_CTRL_NRO_COMPPROV(...)` sobre un comprobante existente de DESARROLLO que devuelve lo mismo que antes (DESARROLLO no tiene `PRJ_COLOMBIA`).

## 3. Eventos del formulario (DESARROLLO)

- [ ] 3.1 En `eventos/` de `FORM_SCRIPTS`, `validarNroComprobante()`: en la rama general (no Honduras/Paraguay/Santa Rosa) enviar `parametros.PNRO_CAI` (valor de `NRO_CAI` sin espacios, `undefined` si está vacío). Releer en frío el `.js` completo contra el original y confirmar que solo cambió esa rama.
- [ ] 3.2 En `FORM_SCRIPTS`, `limpiar()`: vaciar `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y `stNroDocumentoSoporte`, y dejar `fecha`, `fecha_recep`, `fecha_documento`, `fecha_iva_fact` y `fecha_contable` con `moment().format("DD/MM/YYYY")`. Releer en frío y confirmar que no se perdió código.
- [ ] 3.3 En `FORM_SCRIPTS`, `grabarSemiDetCompProvAlicuota()`: `BSAlert` en el `callbackError` y para `RESULTADO == 0` (con `ERROR`), devolver el texto de error y quitar `result.ERROR = 1` (comentado con fecha y ticket). Releer en frío.
- [ ] 3.4 En el evento click de `btnCerrar`, asignar a `resultado_function` el retorno de las dos llamadas a `grabarSemiDetCompProvAlicuota()`, para que la revisión que ya sigue corte el flujo. Releer en frío el `.js` contra el original.
- [ ] 3.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y buscar en `form.html` recién leído `PNRO_CAI`, `stNroDocumentoSoporte").val("")` y `resultado_function = grabarSemiDetCompProvAlicuota` para confirmar que los cuatro cambios están compilados.

## 4. Paquete de pase a Medellín

- [ ] 4.1 Leer de `medellin-test` la versión vigente de `FORM_SCRIPTS` y de `btnCerrar` de 1002011537 (última `COD_MODIFICACION`), aplicarle los mismos cambios de 3.1–3.4 y dejar `docs/tickets/75336-pase-medellin/FORM_SCRIPTS.js` y `btnCerrar.js` más un `README.md` con el diff contra la versión de Medellín y los pasos. Verificar que el diff solo toca las cuatro funciones o llamadas.
- [ ] 4.2 Extraer de `medellin-test` (solo lectura) el estado actual de `PROC_CTRL_NRO_COMPPROV` y `PROC_INSERT_SEMI_DET_PROV_ALI` a `db-scripts/ordenescompra/otras-bases/medellin-75336-01-rollback.sql` y `medellin-75336-02-rollback.sql`, y verificar que cada uno tiene el `CREATE OR ALTER` con la firma completa.
- [ ] 4.3 Revisar con el desarrollador `otras-bases/medellin-75336-01-proc-ctrl-nro-compprov.sql` y `medellin-75336-02-proc-insert-semi-det-prov-ali.sql`. El desarrollador los aplica a mano en `medellin-test` (el agente no escribe en bases de clientes) y confirma la ejecución.
- [ ] 4.4 El desarrollador pega los eventos de 4.1 en `medellin-test` con la herramienta de JK3 y compila. Verificar con una consulta de solo lectura a `PROCESOS_SISTEMAS_EVENTOS`/`PROCESOS_SIS_CONTROL_EVENTOS` de `medellin-test` que la nueva versión contiene `PNRO_CAI` en la rama general.

## 5. Pruebas

- [ ] 5.1 DESARROLLO, sin regresión: cargar una factura de proveedor de punta a punta (Factura proveedor), confirmar que graba, que después las cinco fechas quedan en hoy y `NRO_CAI`/`stNroDocumentoSoporte` vacíos, y que `btnReiniciar` deja lo mismo.
- [ ] 5.2 `medellin-test`: con un proveedor que ya tiene una factura con `NRO_CAI` (consultar uno real), cargar otra factura del mismo proveedor con ese timbrado y otro tipo de factura: grabar y `btnValidarNumero` deben mostrar el mensaje con el nro. interno y no grabar.
- [ ] 5.3 `medellin-test`: el mismo timbrado en otro proveedor se graba, y la factura grabada queda con `NRO_CAI` en `COMPROBANTES_PROVEEDORES` (consulta de solo lectura). Si `NRO_CAI` queda vacío, parar y revisar antes del pase (riesgo de design.md).
- [ ] 5.4 `medellin-test`: una factura con IVA e impuesto deja en `SEMI_DET_COMP_PROV_ALICUOTAS` el IVA y el impuesto de la línea en cada alícuota, y el asiento lleva el impuesto.

## Testing automatizado (Playwright)

- [ ] T.1 `ordenescompra` ya está en `playwright/formularios.json`: correr `npm test -- -g "ordenescompra"` (toolchain externo, sin `npm install` en el repo) y confirmar que el smoke pasa. No requiere spec nuevo.

## Testing con Claude in Chrome

- [ ] T.2 En `medellin-test`, abrir Factura proveedor y ejercitar los escenarios de 5.2–5.4 con la consola abierta, para confirmar los avisos y que no hay errores de JS al grabar.

## Verificación manual

- [ ] T.3 Que el desarrollador confirme, con captura o descripción, el aviso del timbrado repetido y la pantalla limpia en `medellin-test` antes de coordinar el pase a producción con el cliente.
