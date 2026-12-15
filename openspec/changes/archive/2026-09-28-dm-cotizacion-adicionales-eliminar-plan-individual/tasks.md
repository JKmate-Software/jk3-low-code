## 1. Base de datos — `PROC_GET_TODOS_ADIC_IND`

- [x] 1.1 Escribir el script en
  `db-scripts/crm_cotizacion_adicionales/pendientes/alter_proc_get_todos_adic_ind.sql` con
  `CREATE OR ALTER PROCEDURE PROC_GET_TODOS_ADIC_IND` reemplazando el `SELECT ... INTO` singleton por
  `FOR SELECT ... FROM PROC_GET_ADIC_IND(:COD_CONFIGURACION, :COD_CLIENTE, :ORDEN) ... INTO ... DO
  SUSPEND;` (misma firma y columnas de salida, incluir `MONTO_SEGURO_VIDA` en el `INTO`), encabezado
  `Nombre`/`Descripción`/`Última modificación` y la versión anterior comentada al pie para rollback.
  Verificar: el archivo existe en `pendientes/` y la firma coincide con `extract_ddl` del SP actual.
- [x] 1.2 Pedir confirmación explícita al desarrollador para aplicar el script (no se ejecuta sin
  ella). Tras aplicarlo, mover el archivo a `db-scripts/crm_cotizacion_adicionales/aplicados/`
  con prefijo `AAAAMMDD-`. Verificar: `SELECT * FROM PROC_GET_TODOS_ADIC_IND(651904)` devuelve 3
  filas para `COD_CLIENTE = 425226` (`ORDEN_PLAN` 1, 2, 3) y
  `SELECT * FROM PROC_GET_TODOS_ADIC_IND(651925)` sigue devolviendo las mismas 3 filas que antes.

## 2. Formulario — `eventos/111741664-FORM_SCRIPTS.js`

- [x] 2.1 En `listarPlanesIndividualesAsignados()`: antes del `forEach`, destildar todos los
  `[id^="planIndiv-"]`, quitarles `data-orden-plan` y vaciar los `[id^="txtDatosPlanIndividual-"]`;
  dentro del `forEach`, además de tildar, setear `data-orden-plan = item.ORDEN_PLAN` con jQuery
  `.attr()`. Verificar: en la configuración 651904 los 3 planes del integrante quedan tildados y cada
  checkbox tiene su `data-orden-plan` (inspección del DOM).
- [x] 2.2 En `agregarPlanIndividual()`, rama de destildado: leer `data-orden-plan` del checkbox; si
  no existe, no llamar al webservice, mostrar `BSAlert` y llamar a
  `listarPlanesIndividualesAsignados(cod_config)`; si existe, enviar `PORDEN: parseInt(ordenPlan)`
  a `crmEliminarPlanIndividual`. Dejar comentada con fecha la línea `PORDEN: orden` reemplazada.
  La rama de alta (`crmAgregarPlanIndividual`) no cambia. Verificar: destildar el plan de la persona
  con `ORDEN = 2` elimina su fila de `CONFIG_CLIENTE_SERV_ADIC_TEMP` (`query_database`).
- [x] 2.3 En `agregarPlanIndividual()`: deshabilitar los `[id^="planIndiv-"]` al iniciar la
  operación (alta o baja) y rehabilitarlos cuando termina `listarPlanesIndividualesAsignados()`,
  también en caso de error. Verificar: durante la llamada los checkboxes quedan deshabilitados y
  vuelven a habilitarse al terminar.
- [x] 2.4 Llamar a `compilar_y_previsualizar` del formulario `111741664`, esperar `exitoso: true` y
  releer `eventos/111741664-FORM_SCRIPTS.js` para confirmar que la versión persistida contiene los
  cambios (el evento existente se edita directo en el `.js`; no hay cambios estructurales ni tools
  `crear_*`/`modificar_*`).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/crm_cotizacion_adicionales.spec.js` con los casos: (a) alta y baja
  del plan individual de la persona con `ORDEN = 2` (queda destildado tras el refresco y desaparece
  de `crmPlanesIndividualesAsignados`); (b) integrante con 3 planes: se muestran los 3 tildados,
  se quita el tercero y los otros 2 siguen tildados; (c) quitar un plan de la persona 1 no afecta los
  planes de la persona 2. Verificar: el spec corre en verde contra DESARROLLO.

## 4. Testing con Claude in Chrome

- [x] 4.1 **(Omitida por decisión del desarrollador, 2026-09-28: el caso reportado queda cubierto por los tests 1 y 3 de 3.1; en la sesión no había Claude in Chrome.)** Reproducir en DESARROLLO el caso reportado (config con 2 integrantes, plan individual en
  la segunda persona, destildar) antes y después del cambio, y dejar registrado qué se ejercitó y el
  resultado observado. Complementa al spec de Playwright, no lo reemplaza.
