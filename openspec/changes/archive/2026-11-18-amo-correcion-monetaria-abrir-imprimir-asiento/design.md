## Context

Ver proposal.md (Why). Estado actual de `abm/correcion_monetaria` (100384993), según `form.json`:
`ddlEmp` (17), `txtFecDes` (27), `ddlEje` (17) y el botón GENERAR `CONTROL_FORM_10038878` (25), todos
`col-md-3`. Único evento: `CONTROL_FORM_10038878_CLICK`, que valida los tres campos, llama a
`Insertar_Indexar_Mes` (`select * from PROC_INDEXAR_MES(@FECHA, @COD_DATO_EJERCICIO, @COD_EMPRESA, @GRABA)`)
con `GRABA: 1` y solo muestra un `BSAlert`; el callback de error usa `alert()`.

`PROC_INDEXAR_MES` devuelve, entre otros, `ERROR` y `COD_ASIENTO` (puede devolver más de una fila: una por
cuenta indexada). `PROC_GET_ASIE_CONT_X_FILTRO` (dataset de `crAsientosContablesModulos`) recibe
`PCOD_ASIENTO` y `COD_FILTRO`.

Patrón de referencia: `abrirAsientoModulos` en el `SCRIPT` del formulario 1002011537 abre un modal con
`backdrop: 'static'` y carga un iframe en `#<MODAL> #Contenedor_Pagina` con
`WebapiJKMT.webcliente + '/abm/asientos_modulos?estado=3&clave=...&modoabm=1'`. Acá se apunta a
`/abm/ingreso_asientos` en lugar de `asientos_modulos`.

Observación: `Insertar_Indexar_Mes` no figura en `listar_webservices_del_formulario` ni en
`dependencias.json`, aunque el evento GENERAR ya lo invoca.

## Goals / Non-Goals

**Goals:**
- Lógica en funciones del evento `SCRIPT` del formulario; los eventos de controles solo las invocan.
- Estado del asiento generado en un único lugar (hidden `COD_ASIENTO_GENERADO`).

**Non-Goals:**
- Reabrir/reimprimir asientos de sesiones anteriores.
- Cambiar `PROC_INDEXAR_MES`, el webservice o el reporte.

## Decisions

1. **Funciones en `SCRIPT` (evento de formulario) + eventos delgados.** Funciones nuevas (camelCase):
   `generarAsientoAjuste()`, `abrirAsientoGenerado(codAsiento)`, `imprimirAsientoGenerado()` y
   `limpiarAsientoGenerado()`. `CONTROL_FORM_10038878_CLICK` pasa a llamar `generarAsientoAjuste()`; el
   click de IMPRIMIR llama `imprimirAsientoGenerado()`; los change de `ddlEmp`/`ddlEje`/`txtFecDes` llaman
   `limpiarAsientoGenerado()`. Sigue `jk3-javascript-conventions` (funciones solo en `SCRIPT`, eventos sin
   lógica extensa). Alternativa descartada: dejar toda la lógica inline en el click (duplicaría la limpieza
   en tres eventos).
2. **El código viejo de GENERAR se comenta, no se borra**, con fecha y código de desarrollador (convención
   JK3: no borrar código).
3. **Hidden (tipo 4) en vez de variable JS global** para `COD_ASIENTO_GENERADO`: lo pide la tarea, queda
   inspeccionable en el DOM y evita variables implícitas.
4. **Toma del `COD_ASIENTO`:** se valida que el array no esté vacío; si `resultados[0].ERROR` no es vacío se
   muestra el error; si no, se toma el primer `COD_ASIENTO` no nulo del resultado (las filas comparten el
   mismo asiento). Sin `COD_ASIENTO` → `BSAlert` "No se generó el asiento" y no se abre el modal.
5. **Modal:** control tipo 33 `MODALASIENTO` con htmlbox tipo 29 `Contenedor_Pagina` (`col-md-12`), mismo
   patrón y selectores que `abrirAsientoModulos`; variables con `let` (el patrón de referencia usa `url`
   implícita — no copiarlo así).
6. **Botón IMPRIMIR** tipo 25, `col-md-3`, junto a GENERAR; arranca deshabilitado (en `SCRIPT`/onLoad con
   `$("#<ID>").prop("disabled", true)`) y se habilita solo tras un GENERAR exitoso.
7. **Impresión:** `ReporteJKMT.stimulsoft('crAsientosContablesModulos', { PCOD_ASIENTO: codAsiento },
   'ASIENTO DE AJUSTE', false)`, sumando `COD_EMPRESA_ENTRADA: $("#ddlEmp").val()` para el encabezado de
   empresa (`PROC_GET_EMPRESA_REPORT`, segundo dataset del reporte; agregado con confirmación del
   desarrollador 2026-10-05, no altera el filtro por asiento) — `COD_FILTRO` se omite (nulo = `undefined`/omitido, no `null`). La grafía
   `ReporteJKMT.stimulsoft` se verificó contra `api/cReporteJKMT.js` del formulario.
8. **Dependencias:** linkear `crAsientosContablesModulos` con `linkear_reporte_formulario` (lo pide la
   tarea). `Insertar_Indexar_Mes` faltante: se presenta la tabla al desarrollador y se linkea con
   `linkear_webservice_formulario` solo con confirmación explícita (regla del repo para dependencias
   faltantes).

## Risks / Trade-offs

- [El reporte puede declarar sus parámetros con otro nombre que el SP — el otro uso conocido pasa
  `COD_EMPRESA_ENTRADA` y `COD_FILTRO`] → antes de codificar la impresión, revisar los parámetros del
  reporte con `obtener_json_reporte`/`listar_webservices_del_reporte` y usar el nombre real de
  `PCOD_ASIENTO`.
- [`ingreso_asientos` dentro de un iframe puede tener problemas conocidos de grilla (botón Agregar)] → se
  abre en `estado=3` (consulta), donde no se edita; no afecta este change.
- [`PROC_INDEXAR_MES` con GRABA=1 es una operación con efecto real] → no se cambia su invocación; el testing
  se hace en la instancia DESARROLLO.

## Migration Plan

Sin migración de datos. Rollback: descomentar el código original del click de GENERAR y eliminar los
controles/eventos nuevos con `eliminar_control`.
