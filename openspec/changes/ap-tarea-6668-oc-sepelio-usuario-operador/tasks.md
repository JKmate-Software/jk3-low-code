# Tasks

## 1. Corrección de datos de las OC existentes

- [ ] 1.1 Respaldo previo del UPDATE: `db-scripts/reasignar_articulos/rollback/corregir-usuario-oc-serv-sepelio-rollback.sql`
  (`SELECT` que lista las OC afectadas y arma el `UPDATE` inverso por `COD_COMPROBANTE_PROVEEDOR`).
  Se verifica cuando el archivo existe y, ejecutado en DESARROLLO, devuelve 0 filas.
- [ ] 1.2 Script de corrección `db-scripts/reasignar_articulos/pendientes/corregir-usuario-oc-serv-sepelio.sql`:
  `UPDATE COMPROBANTES_PROVEEDORES` que pone en `COD_USUARIO` el primer usuario distinto de 0 de
  `CIRCUITO_PROCESO_HISTORIAL` del comprobante, para las OC con `OBSERVACIONES STARTING WITH 'ORDEN
  GENERADA DESDE SERVICIO SEPELIO'` y `COD_USUARIO = 0`. Se verifica en DESARROLLO (0 filas
  afectadas, sin error de sintaxis) y, en Plenitud, cuando el desarrollador confirma que lo corrió a
  mano con el respaldo 1.1 guardado y el `SELECT` de control del final del script devuelve 0. La
  ejecución en Plenitud no mueve el archivo a `aplicados/`.

## 2. Stored procedure

- [ ] 2.1 Respaldo `db-scripts/reasignar_articulos/rollback/proc-gene-ordenes-serv-sep-usuario-rollback.sql`
  con el cuerpo actual de `PROC_GENE_ORDENES_SERV_SEP_JK3` (`extract_ddl`). Se verifica comparando
  ese cuerpo con `extract_ddl` justo antes de aplicar 2.2: si difiere, hay que volver a extraerlo.
- [ ] 2.2 `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3` de
  `db-scripts/reasignar_articulos/pendientes/proc-gene-ordenes-serv-sep-usuario.sql`: en el `INSERT INTO
  COMPROBANTES_PROVEEDORES`, `:COD_USUARIO` en lugar del `0` fijo, con la misma firma. Se verifica con
  `extract_ddl` (el `INSERT` muestra `:COD_USUARIO`) y con
  `SELECT * FROM JKMT_DONDE_SE_USA('PROC_GENE_ORDENES_SERV_SEP_JK3', NULL, NULL, NULL)` (solo
  `Insertar_Orden_Serv_Sep` como consumidor).

## 3. Evento del formulario

- [ ] 3.1 En `JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-100381505-CONTROL_FORM_100381505_CLICK.js`
  (evento existente, edición directa del `.js` con el código completo), cambiar
  `COD_USUARIO: _usuario.COD_USUARIO` por `COD_USUARIO: _cod_usuario` en la llamada a
  `Insertar_Orden_Serv_Sep`. Se verifica releyendo el archivo en frío contra el original: solo
  cambia esa línea y siguen `cargarGrid()` y el aviso de órdenes generadas.
- [ ] 3.2 `compilar_y_previsualizar` del formulario 100385023 con `exitoso: true`, y en `form.html`
  aparece `_cod_usuario` en el handler de `CONTROL_FORM_100381505`, verificado con una lectura fresca.

## 4. Verificación integrada

- [ ] 4.1 En DESARROLLO, entrar con un usuario distinto de `admin`, generar una OC desde
  `reasignar_articulos` (Guardar Cambios) y verificar con
  `SELECT C.COD_USUARIO, H.COD_USUARIO FROM COMPROBANTES_PROVEEDORES C JOIN CIRCUITO_PROCESO_HISTORIAL H ON H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR WHERE C.COD_COMPROBANTE_PROVEEDOR = <nuevo>`
  que los dos usuarios coinciden y no son 0. Cubre los escenarios del spec.

## Testing automatizado (Playwright)

- `reasignar_articulos` ya está en `playwright/formularios.json`: el smoke genérico cubre que el
  formulario abre después del cambio en el evento (`npm test -- -g "reasignar_articulos"`). No hace
  falta un spec puntual. El usuario grabado en la OC no lo puede ver un smoke y queda cubierto por 4.1.

## Workflow follow-up

- Desplegar el SP y el evento en Plenitud por el circuito habitual. Después, volver a correr 1.2 en
  Plenitud: es idempotente y toma las OC generadas antes del despliegue.
- Comentar el diagnóstico y el resultado en la tarea #6668.
