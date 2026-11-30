## Context

Ver proposal.md (Why) y specs/refacturar_comprobante/refacturacion-comprobante/spec.md. Estado relevado el 2026-11-30:

- **El VFS en disco está desactualizado.** Los `.js` de `eventos/` (09:18) no coinciden con la última
  versión guardada en BD (12:05):

  | Evento | Disco | BD (`PROCESOS_SIS_CONTROL_EVENTOS` / `PROCESOS_SISTEMAS_EVENTOS`) |
  |---|---|---|
  | `GRILLA_COMPROBANTES_SELECCIONFILA` | 39 bytes | 880 |
  | `BTNREFACTURAR_CLICK` | 1005 | 1942 |
  | `FORM_SCRIPTS` | sin `getDatosClientes` | 3831 |

  El código de partida es el de la BD.
- Los controles de datos del receptor ya existen en `form.json`:

  | ID | Control | Tipo |
  |---|---|---|
  | `CLIENTE` | 1117412550 | 1 |
  | `NRO_DOCUMENTO` | 1117412551 | 1 |
  | `USO_CFDI33` | 1117412552 | 17 |
  | `REGIMEN_FISCAL_MEX` | 1117412553 | 17 |
  | `CODIGO_POSTAL` | 1117412554 | 1 |
  | `FILTRO` | 1117412555 | 4 |
  | `chkMantenerAsientoContable` | 1117412556 | 2 |
  | `spinner` | 1117411285 | 38 |
  | `fecha_refacturar` | 1117411283 | 27 |
- `PROC_REFACTURAR_COMP` en DESARROLLO declara `PCOD_TALONARIO`, `PNRO_COMPROBANTE`, `PCOD_USUARIO`,
  `PFECHA_NUEVA`, `PCOD_CFDI_MOTIVO_CANCEL_CFDI`, `PMANTENER_ASIENTO_CONTABLE` y
  `PFILTRO_DATOS_COMP`. Arranca con `RESULTADO=0` y nunca lo cambia. En facturas hijas hace un
  `SUSPEND` por crédito antes del `SUSPEND` final.
- `BTNREFACTURAR_CLICK` lee la fila con
  `FuncionesGrillas.data(id).fila[FuncionesGrillas.seleccionado(id)]`. Según `skills/api/api-grillas.md`,
  la propiedad es `.filas` y `seleccionado` devuelve la clave del registro, no un índice: la expresión
  no devuelve la fila de forma confiable.
- La SELGRID no se inicializa en `FORM_ONLOAD`. Si se presiona Refacturar antes de filtrar, la consulta
  de selección crea una DataTable por defecto (memoria `selgrid-inicializar-en-onload`).

## Goals / Non-Goals

**Goals:**
- Corregir los 18 puntos de la revisión y los 3 defectos que surgieron al verificarla (`RESULTADO` del
  SP, `PCOD_USUARIO`, lectura de la fila).
- Que los objetos de BD que usa el formulario viajen a TEPIC por la vía de migraciones.

**Non-Goals:**
- Cambiar la firma de `PROC_REFACTURAR_COMP`, `PROC_INS_SEMI_FIL_DATCOMP` o
  `PROC_UPD_SEMI_FIL_DATCOMP`.
- Revisar la lógica contable o de facturas hijas del SP. Solo se agrega `RESULTADO = 1`.
- Renombrar `PROC_GET_CLIENTES_FILTRO` a `BROW_*` (lo usan otros formularios).
- Timbrar el comprobante nuevo.

## Decisions

1. **Base de código = BD, escritura con `crear_evento_*` y el código completo.** Como el disco no
   refleja la BD, editar el `.js` partiría de una versión vieja. Cada evento se reescribe entero con
   `crear_evento_control` / `crear_evento_formulario`, que inserta una nueva versión
   (`COD_MODIFICACION + 1`). Después se compila y se relee en frío contra la BD. Alternativa
   descartada: refrescar el VFS y editar con Edit. Depende de un refresh que no controlamos y el
   resultado es el mismo.

2. **Fila seleccionada en una variable de `FORM_SCRIPTS`.** Se declara
   `let filaSeleccionadaRefacturar = null;`. `GRILLA_COMPROBANTES_SELECCIONFILA` la asigna con `fila`
   cuando `checked` es verdadero y la pone en `null` al deseleccionar. `BTNREFACTURAR_CLICK` solo lee
   esa variable. Así se elimina la mezcla de `fila`, `data` y `row` (punto 16) y el uso incorrecto de
   `seleccionado` como índice. Alternativa descartada: `seleccionado` + `buscarFila`. La clave de la
   grilla es compuesta (`COD_TALONARIO` + `NRO_COMPROBANTE`) y no está claro qué devuelve.

3. **Funciones en `FORM_SCRIPTS`; los eventos solo las llaman** (convención JK3):
   - `limpiarDatosReceptor()`: vacía `#FILTRO`, `#CLIENTE`, `#NRO_DOCUMENTO` y `#CODIGO_POSTAL`, y
     limpia `USO_CFDI33` y `REGIMEN_FISCAL_MEX` con `JKSelectInstances[...]`.
   - `cargarDatosReceptor(fila)`: llama a `PROC_GENERAR_FILTRO` y, encadenado, a
     `PROC_INS_SEMI_FIL_DATCOMP`. Valida un array vacío y `datosClientes[0].RESULTADO`.
   - `getDatosClientes(datos)`: se mantiene; recibe la fila ya validada.
   - `filtrarComprobantes()`: la lógica actual de `BTNFILTRAR_CLICK`, reutilizable para recargar
     después de refacturar.
   - `refacturarComprobante()`: valida, confirma con `BSConfirm`, llama a UPD y después a REFACTURAR.
   - `verComprobante(codTalonario, nroComprobante)`: se mantiene.

   Cada llamada a `WebserviceJKMT.Ejecutar` recibe su propio objeto de parámetros (EVT-02) y las
   llamadas son asíncronas (`true`).

4. **Valores de los SELECT AJAX** con `JKSelectInstances["USO_CFDI33"]` y
   `JKSelectInstances["REGIMEN_FISCAL_MEX"]`, la misma API que usa `getDatosClientes`. La forma exacta
   de leer el valor seleccionado (getter de la instancia o `$("#USO_CFDI33").val()`) se confirma en
   `skills/` o en `api/jkselect.js` durante la implementación. Los vacíos se envían como `undefined`
   (memoria `ws-parametros-null-undefined`).

5. **Ver comprobante sin `onclick` inline.** `BTN_VER_COMP` se arma como
   `<i class='fas fa-eye btnVerComprobante' data-fila='[INDICE]'>`, con el índice de la fila en el
   resultado. En `FORM_SCRIPTS` un handler delegado lo lee:

   ```js
   $(document).on("click", "#GRILLA_COMPROBANTES .btnVerComprobante", ...)
   ```

   y resuelve la fila con `FuncionesGrillas.data("GRILLA_COMPROBANTES").filas[indice]`. Así ningún
   dato del comprobante entra en el HTML. Si `.filas` no conserva el orden original del resultado (por
   ejemplo, con el buscador activo), se usa `data-talonario`/`data-nro` con el valor escapado
   mediante `$("<i>").attr(...)`. Se decide al probar.

6. **Recarga después de refacturar** llamando a `filtrarComprobantes()` con los filtros que están en
   pantalla. Como `verComprobante` filtra `CO.ANULADO = 0` y el SP marca el original con
   `ANULADO = 1`, el comprobante refacturado desaparece de la grilla.

7. **SP: `RESULTADO = 1` al pasar las validaciones de anulado y cancelado**, antes de generar el
   nuevo número. Así también las filas por crédito de facturas hijas salen con 1. Los rechazos siguen
   saliendo con 0 y `MENSAJE`. Se usa `CREATE OR ALTER` con el cuerpo actual de DESARROLLO más esa
   línea y el encabezado de comentario de la convención. El script parte de la versión vigente
   (auditoría 1380 del 18/11), no de una reescritura.

8. **`fecha_refacturar`**: deja de asignarse en la selección de fila. Su título pasa a ser "Fecha de
   la nueva factura" (`modificar_control`). El valor inicial (hoy) ya se asigna en `FORM_SCRIPTS`.

9. **Grilla vacía en `FORM_ONLOAD`** con `FuncionesGrillas.llenarGrillaConPost("GRILLA_COMPROBANTES", [])`,
   para que la selección consultada antes de filtrar no cree una DataTable por defecto.

## Risks / Trade-offs

- [Riesgo] Otro desarrollador guardó versiones en la BD hoy a las 12:05. Si sigue trabajando en el
  formulario, una nueva versión nuestra puede pisar la suya. → Mitigación: antes de escribir cada
  evento, releer su última versión en BD y compararla con la que se usó de base. Si cambió, parar y
  avisar.
- [Riesgo] `PROC_REFACTURAR_COMP` hace DELETE de asientos y varios UPDATE; un error a mitad de camino
  depende de la transacción del webservice. → Fuera de alcance; el change no cambia esa lógica.
- [Trade-off] El SP sigue devolviendo varias filas en facturas hijas. El formulario lee solo
  `resultados[0]`, que trae `RESULTADO` y `NUEVO_NRO_COMPROBANTE`.
- [Riesgo] TEPIC puede no tener tampoco `PROC_GENERAR_FILTRO`, los webservices nuevos o
  `CFDI_MOTIVO_CANCEL_COMP` con datos. → Mitigación: task de relevamiento de solo lectura en TEPIC con
  `firebird-clientes`, antes del archive, para completar la lista de objetos a migrar.

## Migration Plan

1. En DESARROLLO: rollback del SP, aplicar el script con confirmación (`jkmate-apply`), luego los
   eventos y la compilación.
2. En el archive (`jkmate-archive`): adoptar en el change las filas de `DB_AUDITORIA_CAMBIOS` sin
   change de los objetos listados en proposal.md (Impact) y subir la migración a
   ClienteFlutterMigraciones, cada paso con su confirmación. Los webservices y el browser viajan con
   la publicación del formulario y sus dependencias.
3. Rollback: aplicar `rollback/proc-refacturar-comp-rollback.sql` y volver a la versión anterior de
   cada evento (`COD_MODIFICACION` previo en la BD).

## Open Questions

- ¿Los webservices `PROC_INS_SEMI_FIL_DATCOMP`/`PROC_UPD_SEMI_FIL_DATCOMP` llegan a TEPIC con la
  publicación del formulario o hay que darlos de alta aparte? Se responde en el relevamiento previo al
  archive y no cambia lo que se implementa en DESARROLLO.
