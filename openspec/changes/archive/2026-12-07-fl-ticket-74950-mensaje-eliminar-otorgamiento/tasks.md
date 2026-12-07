# Tasks

Formulario: `JK3-ADA/Forms/100385092-funeraria_contratos/` (leer su `AGENTS.md` antes de tocar). Son eventos ya
existentes: se editan los `.js` en `eventos/` escribiendo el código completo y releyéndolos en frío contra el
original. Sin cambios de BD ni scripts en `db-scripts/`.

## 1. Desasociar contrato (`eliminarCon`)

- [x] 1.1 En `eventos/100385092-FORM_SCRIPTS.js`, reescribir `eliminarCon()` según design D2: `async`,
  `BSConfirmAsync("¿Desea desasociar el contrato de este servicio de sepelio?")`, lectura de
  `resultados[0].SALIDA`/`MENSAJE_SALIDA` de `Eliminar_Cont_Sepelio` (respuesta vacía como error, `SALIDA != 0`
  -> `BSAlert(MENSAJE_SALIDA)` sin recargar, `SALIDA == 0` -> `BSAlert("Contrato desasociado del servicio")` +
  `cargarData()`), callback de error con `BSAlert`. Verificar releyendo en frío que `cargarData`, `verDetCon` y
  `eliminarConTem` quedaron idénticos al original.

## 2. Guardar solo contratos nuevos y con resultado fiel

- [x] 2.1 En `eventos/100385092-100382274-CONTROL_FORM_100382274_CLICK.js`, agregar `ES_NUEVO: 1` al objeto que
  `procesarContratoSeleccionado` agrega a `jsonPrenecesidad` (design D1). Verificar releyendo en frío que el
  resto del evento no cambió.
- [x] 2.2 En `eventos/100385092-100382275-CONTROL_FORM_100382275_CLICK.js`, reescribir Guardar según design
  D1, D3, D4 y D5: filtrar `ES_NUEVO == 1` (sin nuevos -> "No hay contratos nuevos para guardar"; grilla vacía ->
  "No se encontraron contratos"), callback de error de `Eliminar_Art_Cob_Sepelio` que corta el guardado y avisa,
  callbacks de error de `Insertar_Contrato_Prenecesidad`/`Insertar_Contrato_PrenecesidadEC` que acumulan
  `"<PROPUESTA o COD_CONTRATO>: <detalle>"`, mensaje final único ("Cambios Guardados" solo sin errores) y
  `cargarData()`; `alert(error)` de `Get_Serv_Sep_Fecha` -> `BSAlert`. Mantener `asincrono = false`. Verificar
  releyendo en frío que la rama `PRJ_ECUADOR` conserva su comportamiento (sin pregunta de borrado).

## 3. Compilación

- [x] 3.1 `compilar_y_previsualizar` del formulario 100385092, esperar `exitoso: true` y verificar en frío que
  quedaron guardados `BSConfirmAsync("¿Desea desasociar`, `ES_NUEVO` y "No hay contratos nuevos para
  guardar". (Corrección al aplicar: `form.html` no incluye el JS de los eventos; se verificó con
  `eventos/eventos.json`, que muestra `COD_MODIFICACION` 2 de hoy en `FORM_SCRIPTS` y en los clicks 100382274 y
  100382275, y releyendo los `.js` del VFS.)

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `funeraria_contratos` ya está en `playwright/formularios.json`, lo
  cubre el smoke genérico sin spec nuevo. Correr `npm test -- -g "funeraria_contratos"` y verificar que pasa.
  (2026-12-07, PLENITEST: pasó `smoke › 100385092-funeraria_contratos abre y sus controles responden`. El filtro
  también agarra `consulta_serv_sepelio.spec.js` "navega a funeraria_contratos_prevision", que falla porque
  `#TAB_PREV` está oculto: es otro formulario, no lo toca este change.)
- [x] 4.2 Testing con Claude in Chrome sobre PLENITEST (abrir el formulario desde `abm/consulta_serv_sepelio`
  con un servicio que tenga contratos): cancelar el diálogo de desasociar (no llama al webservice); desasociar
  un contrato sin factura en liquidación (aviso de desasociado y la fila desaparece); agregar un contrato desde
  el buscador y guardar (una sola llamada a `Insertar_Contrato_Prenecesidad` en la red y "Cambios Guardados");
  guardar sin contratos nuevos (aviso de que no hay nuevos, sin llamadas de inserción). Registrar lo visto.
  Registro (2026-12-07, PLENITEST, servicio 60639, que tiene el único contrato vinculado de la base: 14927,
  UTILIZADO). Los webservices que escriben (`Eliminar_Cont_Sepelio`, `Insertar_Contrato_Prenecesidad`,
  `Eliminar_Art_Cob_Sepelio`) se interceptaron en el navegador para no alterar el estado del 14927, que no se
  puede restaurar desde la UI. Las lecturas fueron reales.
  - UI real, "No" en "¿Desea desasociar el contrato de este servicio de sepelio?": sin llamadas, la grilla igual.
  - UI real, Guardar sin nuevos: "No hay contratos nuevos para guardar", sin llamadas a la base.
  - Simulado `SALIDA = 2`: modal de error "El contrato esta facturado en liquidación , no puede desasociarse",
    sin recarga, la fila sigue.
  - Simulado `SALIDA = 0`: "Contrato desasociado del servicio." y recarga con `Get_Contrato_Ser_Sep_Prenecesidad`.
  - Simulado error de invocación: "Error al desasociar el contrato: ...". Respuesta vacía: "No se obtuvo
    respuesta al desasociar el contrato."
  - Buscador real: el contrato 10 se agregó con `ES_NUEVO: 1`; el 14927 cargado de la base no tiene la marca.
    Guardar (respuesta "No" al borrado): una sola llamada a `Insertar_Contrato_Prenecesidad` (contrato 10, simulada)
    y "Cambios Guardados".
  - Simulado, dos nuevos y falla uno: "No se guardaron los siguientes contratos: P-FALLA: ...", sin "Cambios
    Guardados".
  - Simulado, falla `Eliminar_Art_Cob_Sepelio`: "No se guardaron los contratos: falló la eliminación de artículos y
    coberturas. ..." y no se llamó a `Insertar_Contrato_Prenecesidad`.
  - Base verificada después: 14927 sigue en estado 1500, propuesta 13, deuda 1500; el contrato 10 no quedó
    vinculado.
  - Hallazgo fuera de alcance: el `onLoad` hace `alert()` nativo si faltan las variables de sesión `CODIGO` o
    `PCOD_EXTINTO` (en el uso normal las carga la consulta de servicios).
- [ ] 4.3 Verificación manual (requiere confirmación del desarrollador con captura o descripción): en la base de
  Tepic, desasociar un contrato con registros en `CONTRATOS_FACTURAS_LIQ` muestra "El contrato esta facturado
  en liquidación , no puede desasociarse" y la fila sigue en la grilla. En PLENITEST no hay un caso así
  armado y no se crean datos en la base del cliente.

## Workflow follow-up

- Enviar el formulario 100385092 al VCS con `jkmate-form-checkout` al archivar.
- Mensaje de cierre al cliente (ticket #74950): incluir que, al quitar un contrato de un servicio de sepelio, el
  contrato y su propuesta quedan en el estado inicial de su tipo, no en el que tenían antes de asociarlos (no hay
  historial de estados para restaurarlo), así que conviene revisarlos después de quitarlos (ej. un contrato de
  inhumación). Decidido por el desarrollador: va en el cierre, no en un mensaje intermedio.
- En el cierre de la tarea 7142, mencionar el riesgo de design sobre el borrado de artículos y coberturas de
  contratos ya guardados, para evaluarlo aparte.
