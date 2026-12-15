## 1. Comparación DESARROLLO vs producción de Plenitud

- [x] 1.1 Comparar `FORM_SCRIPTS` (tipo 1030) del proceso 1000010288 en DESARROLLO (versión vigente, mayor ID; hoy
  173382) contra `plenitud-prod` (`firebird-clientes`, solo lectura; hoy ID 43766). Hacer lo mismo con el evento BLUR
  de la columna `IMPORTE_A_PAGAR` (`DET_PROC_SIS_CONTROL_EVENTOS`, ID 34401 en DESARROLLO). Dejar en
  `docs/explorations/70190-diff-form-scripts-pago-masivo.md` la lista de funciones con diferencias, marcando cuáles son
  del importe numérico y cuáles son ajenas. Verificación: el documento existe y cubre todas las funciones distintas.
- [x] 1.2 Revisar la lista con el desarrollador. Si hay diferencias ajenas que no deban llegar a Plenitud, parar y
  acordar qué hacer antes de seguir. Verificación: ok explícito del desarrollador sobre la lista. Resultado
  (2026-12-10): el desarrollador eligió desplegar el formulario completo y validarlo antes en `plenitud-test` (design.md,
  decisión 4; checklist en la task 6.1).

## 2. Preparar el formulario

- [x] 2.1 Tomar 1000010288 `abm/pago_masivo_proveedores` con `jkmate-form-checkout` (está en SOLICITUD APROBADA) y leer
  su `AGENTS.md`. Verificación: `JK3-ADA/Forms/1000010288-pago_masivo_proveedores/` montado y el `.js` de `FORM_SCRIPTS`
  en `eventos/` coincide con la versión vigente en BD.

## 3. Corrección del JS (`FORM_SCRIPTS`, evento existente, edición del `.js` en `eventos/`)

- [x] 3.1 Declarar `parseFechaSegura(fechaStr)` en el nivel superior del script. Texto con `/` →
  `new Date(anio, mes - 1, dia)` (hora local); otro valor → `new Date(fechaStr)`. Quitar la declaración anidada de
  `SeleccionarGridSemiPago`, que pasa a usar la global. Verificación: una sola declaración de `parseFechaSegura` en el
  `.js` y `SeleccionarGridSemiPago` sin otros cambios (diff contra el original).
- [x] 3.2 En `actualizarImporteAPagar`, reemplazar los seis `new Date(...FECHA_VENCIMIENTO)` por
  `parseFechaSegura(...)`: `fechaVencimientoActual`, `cuotasSaltadas`, los dos del `sort`, `fechaActual` y
  `fechaUltimo`. Verificación: no queda ningún `new Date(` aplicado a `FECHA_VENCIMIENTO` en la función.
- [x] 3.3 Confirmar que `actualizarImporteAPagar`, `actualizarTotalAcumulado` y `GuardarGrillaPagosMasivos` manejan
  `IMPORTE_A_PAGAR` como número: sin `formatearNumeroinicio`/`formatearNumero` sobre el valor guardado en la fila ni
  `.replace` de separadores. Ajustar solo si la task 1.1 mostró que todavía convierten texto. Verificación: diff de esas
  tres funciones contra la versión de DESARROLLO.
- [x] 3.4 Releer en frío el `FORM_SCRIPTS` completo contra el original y confirmar que los únicos cambios son los de
  3.1–3.3. Después correr `compilar_y_previsualizar` (`exitoso: true`) y releer `form.json` buscando el evento.
  Verificación: diff limitado a esas funciones y compilación OK.

## 4. Prueba funcional en DESARROLLO

- [x] 4.1 Con datos de prueba de un proveedor con un comprobante de dos o más cuotas, ejecutar los escenarios de
  `specs/pago_masivo_proveedores/edicion-importe-a-pagar/spec.md`:
  - parcial en la última cuota, con vencimiento de día > 12 y de día ≤ 12;
  - parcial en una cuota que no es la última;
  - cuota anterior sin seleccionar;
  - importe mayor que el saldo;
  - importe con miles (1.250.000,00), **tipeado en la celda** tal como lo haría el usuario (con separadores);
  - comprobante de una sola cuota.
  
  Verificación: cada escenario da el resultado de la spec. Para el de miles, revisar `SEMI_PAGOS_MASIVOS.IMPORTE_A_PAGAR`
  después de `btnProcesar` con un `SELECT` en DESARROLLO. Si el importe tipeado se lee mal (por ejemplo 1,25), parar:
  el ajuste de `CONTROL_GRID_100011965_9_ONOBTENERVALOR` es alcance nuevo y se acuerda antes (design.md, Riesgos).

  Cierre (2026-12-10): el desarrollador la dio por correcta.
  - Confirmados en `plenitud-test`, con comprobantes de una cuota: parcial con día > 12 y ≤ 12, tope al saldo y
    decimales con coma. La celda `jk_Moneda` no admite puntos.
  - No verificados con datos reales: los escenarios de varias cuotas (no hay ninguno pendiente en `plenitud-test` ni en
    prod) y el `SELECT` de `SEMI_PAGOS_MASIVOS` después de procesar.

## 5. Cierre del formulario

- [x] 5.1 Enviar el formulario al VCS con `jkmate-form-checkout` (envía y libera), con ok del desarrollador.
  Verificación: `buscar_formulario_vcs` muestra el formulario liberado.

## 6. Validación en plenitud-test (antes de producción)

- [x] 6.1 Con el formulario completo desplegado en `plenitud-test`, el desarrollador valida, además de los escenarios de
  la 4.1:
  - sin `PRJ_FUTURO` (Plenitud) no se ven la solapa "Asignar Periodos de pagos", el filtro "Periodos de pago", el check
    "Sin periodos asignados" ni las columnas `PERIODO_PAGO`/`COD_PERIODO_PAGO` (grupo 7);
  - Listar con el filtro de subcategoría: lista sin error;
  - total seleccionado (`txtImporteSeleccionado`): se muestra `toFixed(2)`, sin separador de miles;
  - procesar un lote (`btnProcesar`): genera las órdenes y la fecha de pago queda como espera el usuario.
  
  Verificación: confirmación del desarrollador, ítem por ítem (captura o descripción).

  Avance (2026-12-10, confirmado por el desarrollador en `plenitud-test`, comprobantes de una cuota):
  - OK: parcial con vencimiento de día > 12 y de día ≤ 12, sin mensaje; tope al saldo con su mensaje.
  - OK: importe con decimales tipeado como `1500,50`, total 1500.50. La celda `jk_Moneda` no admite puntos.
  - Pendiente: procesar un lote; asignar/desasignar período; filtros nuevos; formato del total.
  - Sin datos para probar: comprobantes de varias cuotas. No hay ninguno pendiente en `plenitud-test` ni en prod.

  Cierre (2026-12-10): el desarrollador la dio por correcta, sin detallar cada ítem pendiente. Queda bajo su
  responsabilidad validar en `plenitud-test` lo de períodos ocultos, listar, formato del total y procesar un lote antes
  de pasar a producción.

## 7. Períodos de pago solo para PRJ_FUTURO (alcance agregado el 2026-12-10)

- [x] 7.1 Volver a tomar 1000010288 con `jkmate-form-checkout`. Verificación: carpeta montada y los `.js` de
  `FORM_SCRIPTS`/`FORM_ONLOAD` iguales a las versiones enviadas.
- [x] 7.2 `FORM_ONLOAD` (evento existente, edición del `.js`): con `!existePrecompilador("PRJ_FUTURO")`, ocultar la
  solapa `CONTROL_FORM_11250666` (su `li` y el panel), los contenedores de `periodopagofiltro` y `SOLO_PERIODO_ASIG`
  (destildándolo), y las columnas `PERIODO_PAGO` y `COD_PERIODO_PAGO` (`DataTable().column(th).visible(false)`).
  Verificación: diff limitado a ese bloque y sintaxis OK.
- [x] 7.3 `FORM_SCRIPTS`, `cargarPagosMasivosFiltros`: enviar `PCOD_PERIODO_PAGO`/`SOLO_PERIODO_ASIG` solo con
  `PRJ_FUTURO`. Verificación: diff limitado a ese bloque y sintaxis OK.
- [x] 7.4 Escribir los dos eventos, confirmar la versión nueva en `PROCESOS_SISTEMAS_EVENTOS` (mayor ID, largo igual al
  archivo), releerlos en frío, `compilar_y_previsualizar` (`exitoso: true`) y releer `form.html` buscando
  `CONTROL_FORM_11250666`, `periodopagofiltro` y `SOLO_PERIODO_ASIG`. Verificación: todo coincide.
- [x] 7.5 Enviar el formulario al VCS con ok del desarrollador. Verificación: liberado y sin carpeta montada.

## Testing automatizado (Playwright)

- `pago_masivo_proveedores` (1000010288) ya está en `playwright/formularios.json`: lo cubre el smoke genérico
  (`playwright/specs/_smoke.spec.js`) con `npm test -- -g "pago_masivo_proveedores"`. No hace falta un spec nuevo. El
  smoke solo confirma que el formulario abre y responde, no valida las reglas del importe.

## Verificación manual

- Los escenarios de la task 4.1 dependen de datos (comprobantes con cuotas, fechas y saldos concretos) que el smoke no
  arma. El desarrollador confirma cada uno con captura del mensaje o de su ausencia y del total en
  `txtImporteSeleccionado`.
- Antes de producción, repetir el escenario de la última cuota con vencimiento de día > 12 en `plenitud-test`, que es
  el caso que reportó el cliente.
