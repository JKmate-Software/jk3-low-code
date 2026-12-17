# Tasks

## 1. Base de datos

- [x] 1.1 Confirmar que los respaldos de `db-scripts/asientos_modulos/rollback/` (`PROC_GET_RESULTO_IMP_CC-rollback.sql`,
  `PROC_GET_DIST_CENTROS-rollback.sql`, `PROC_IMPUTAC_DET_MOD_DESDESEMI-rollback.sql`) siguen iguales al DDL vigente,
  comparando con una extracción nueva de `extract_ddl`; si alguno cambió, regenerar el respaldo y revisar el pendiente
- [x] 1.2 `PROC_GET_RESULTO_IMP_CC` (`db-scripts/asientos_modulos/pendientes/PROC_GET_RESULTO_IMP_CC.sql`); verificar con un
  `SELECT` que el asiento 1332101, ítem 2, con la cuenta grabada (1073741922) devuelve lo mismo que antes, y con la
  cuenta 1073742149 (369 "Anticipo Aguinaldo") devuelve `CON_CENTRO_COSTO = 1`, `RESUELTO = 0`
- [x] 1.3 `PROC_GET_DIST_CENTROS` (`db-scripts/asientos_modulos/pendientes/PROC_GET_DIST_CENTROS.sql`); verificar que el
  asiento 1332101, ítem 2, con la cuenta 1073742149 devuelve sus centros con `MONTO = 1410000`, con la cuenta 1073742015
  (238, con la marca y sin centros) no devuelve filas, y con la cuenta grabada devuelve lo mismo que antes
- [x] 1.4 `PROC_IMPUTAC_DET_MOD_DESDESEMI`
  (`db-scripts/asientos_modulos/pendientes/PROC_IMPUTAC_DET_MOD_DESDESEMI.sql`); verificar guardando un asiento sin
  cambios que las filas de `IMPUTACIONES_DET_MOD` quedan iguales (cantidad, importes, porcentajes y `DEBE`)

## 2. Formulario abm/asientos_modulos

- [x] 2.1 En `eventos/1111111530-FORM_SCRIPTS.js`, `centroCostos_Click`: comentar con fecha el alta al vuelo, tomar el total
  con `parsearImporte`, guardar el índice de la fila y mostrar el mensaje nuevo cuando la cuenta no tiene centros
  asignados (design.md, decisiones 4 a 6); releer el archivo en frío y verificar que no falta código
- [x] 2.2 En el mismo archivo, `FrameGrabarCentroCosto_Callback`: reemplazar `location.reload()` por la sincronización de
  claves de la fila, la actualización de `#GRID_DATA_5540` y `FuncionesGrillas.recargar("CONTROL_FORM_5541")`; releer en
  frío y verificar que el resto de las funciones sigue igual
- [x] 2.3 Ejecutar `compilar_y_previsualizar` (formId 1111111530), esperar `exitoso: true` y releer en frío `form.json` y
  `form.html` para confirmar que controles y columnas no cambiaron

## 3. Testing con Claude in Chrome (DESARROLLO)

Con un asiento de compras sin contabilizar, abierto desde `abm/generadorAsientosCompras` ("Ver Asiento").

- [x] 3.1 Cambiar la cuenta de un renglón por la 369 y confirmar la fila sin guardar: aparece "C.C" en rojo y el modal abre
  con sus centros y el importe del renglón
- [x] 3.2 Con la leyenda de otro renglón cambiada y sin guardar, grabar la distribución: el botón pasa a verde y la leyenda
  sigue. Guardar el asiento y verificar con `SELECT` en `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` la cuenta nueva, la
  leyenda, la cantidad de renglones y la distribución
- [x] 3.3 Cambiar la cuenta de un renglón distribuido y guardar sin abrir el modal: verificar con `SELECT` que no quedan
  filas de la cuenta anterior
  - 2026-12-17: OK (asiento 1332101, ítem 2 de Insumos a 369: sin imputaciones de la cuenta anterior). La prueba de
    eliminar un renglón distribuido pasó a un change aparte (ver Workflow follow-up): la plataforma no borra los
    renglones marcados como eliminados al guardar, con o sin distribución.
- [x] 3.4 Tipear un importe con el formato de la empresa, confirmar la fila y abrir "C.C": el total a imputar es correcto.
  Distribuir y guardar el asiento: el botón queda en verde
- [x] 3.5 Poner la cuenta 238 y presionar "C.C": se ve el mensaje que nombra la cuenta. Poner una cuenta sin centros ni
  marca: el botón no aparece
- [x] 3.6 Abrir un asiento de ventas desde `abm/administradorAsientosVentas`, distribuir un renglón y guardar: verificar que
  funciona igual que antes
  - 2026-12-17: asiento 1332065 (MOD_VENTAS), abierto directo en asientos_modulos: el 1332086 está anulado y por eso
    no salía en el filtro del administrador.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `asientos_modulos` ya está en `playwright/formularios.json`: lo cubre el ritual smoke genérico, sin spec puntual.
  Correr `npm test -- -g "asientos_modulos" --project=DESARROLLO` y verificar que pasa `1111111530-asientos_modulos`
  - 2026-12-17: pasa, corrido solo con `playwright/specs/_smoke.spec.js`: `crm_paso3.spec.js` y
    `modificarcontratos.spec.js` usan `loadConfig`, que `helpers/login.js` ya no exporta, y rompen la carga de la suite

## 5. Verificación manual

- [x] 5.1 El desarrollador confirma (captura o descripción) que en el sistema Delphi el diálogo de centros de costo de un
  asiento de módulo sigue abriendo y grabando la distribución de una cuenta con la marca
  - 2026-12-17: el desarrollador confirma que el cambio no afecta a Delphi.

## Workflow follow-up

- Subir los tres procedures al repositorio central de migraciones al archivar y desplegarlos en Tepic junto con el
  formulario.
- En Tepic, verificar el caso con la cuenta 290 "Construcción (Criptas)", antes o después de que la contadora corrija la
  configuración: debe funcionar en los dos casos.
- Eliminar un renglón distribuido y guardar (antes parte de 3.3): queda para el change del borrado de renglones de
  `asientos_modulos`, que verifica también que los demás renglones conservan su distribución.
