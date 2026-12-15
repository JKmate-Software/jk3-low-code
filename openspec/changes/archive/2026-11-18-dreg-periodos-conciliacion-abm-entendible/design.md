# Design

## Context

- Formulario `JK3-ADA/Forms/1111210214-PeriodosConciliacionesBancarias/`, ABM sobre
  `CONCILIACIONES_BANCARIAS`. Hoy los 9 controles activos se compilan en una sola fila: Cuenta
  (`ddlCuentasDeFondos`, SELECT AJAX 17, dataset `PROC_GET_CUENTAS_BANCOS`), Banco
  (`lblNombreBanco`, STATIC 6), Acumula (`CONTROL_FORM_111121377`, check), Extracto desde/hasta
  (`CONTROL_FORM_111121379`/`111121378`, INPUT DATE2 27), Pendientes desde/hasta
  (`CONTROL_FORM_111121388`/`111121387`), Saldo inicial (`saldoincial`, INPUT TEXT 1, `jk_Moneda`,
  único `REQUERIDO`) y el HTMLBOX `CONTROL_FORM_111123244` (solo un `<style>` con `.ordenarnum`).
  El control `CONTROL_FORM_111121386` ("Pendientes", tipo 13) cuelga de un padre inactivo y no se
  compila: no se toca.
- Tabla (verificada en `futuro64-test`; DESARROLLO no respondía al proponer, se reverifica en la
  task 1.1): NOT NULL en `COD_CUENTA_FONDO`, `FECHA_EXTRACTO_DESDE/HASTA`, `SALDO_INICIAL`,
  `FECHA_PENDIENTE_HASTA`, `NRO_CONCILIACION`, `ACUMULA_SALDO_CARTOLA`. Los campos de cierre
  (`FECHA_CIERRE`, `HORA_CIERRE`, `COD_USUARIO_CIERRE`, `SALDO_FINAL`) los completa la
  conciliación, no este ABM.
- `ACUMULA_SALDO_CARTOLA` solo lo lee `PROC_GET_TOTAL_SEMI_CARTOLA_BA`: con 0 suma al saldo final
  de la cartola también `CARTOLAS_BANCOS` del período; con 1, solo `SEMI_CARTOLAS_BANCOS`.
- Lección del paso 1: `crear_control`/`mover_control` renumeran los hermanos con
  `PROC_SET_ORDEN_CONTROL`, que no copia `SELECCION`, `BUSCADOR`, `*_VAR*`. Este formulario no tiene
  grillas, pero tras los movimientos se revisa que ningún control haya perdido propiedades.

## Goals / Non-Goals

**Goals:**
- Que se entienda qué es cada fecha y cada dato sin ayuda externa.
- Que un período mal cargado (fechas invertidas, superpuesto, cerrado) no se pueda guardar, con un
  mensaje que diga qué corregir.
- Admitir el saldo inicial negativo.

**Non-Goals:**
- Modificar datos existentes (períodos superpuestos o con saldo negativo quedan como están).
- Cambiar el comportamiento de `ACUMULA_SALDO_CARTOLA` o del cierre del período.
- Quitar `formatearNumero` del saldo (EVT-01): queda para otro change, ver Riesgos.
- Reabrir períodos cerrados.

## Decisions

**D1 — Secciones con HTMLBOX de título.** Cuatro HTMLBOX nuevos (`COD_TIPO_CONTROL` 29,
`col-md-12`) con un encabezado cada uno: `secCuentaPeriodo`, `secExtractoBanco`,
`secMovimientosSistema`, `secOpcionAvanzada`. Las clases CSS (`.pcb-*`) se agregan al HTMLBOX de
estilos existente `CONTROL_FORM_111123244`, conservando `.ordenarnum`. Acentos como entidades HTML
(en el paso 1 `form.html` mostró `?` con acentos literales). Alternativa descartada: el control
tipo 13 de título, cuyo render no está verificado.

Orden y anchos finales (con `mover_control` y `RESPONSIVE`):

| # | Control | Ancho |
|---|---|---|
| 1 | Guía `ayudaPeriodoConciliacion` (nuevo) | col-md-12 |
| 2 | `secCuentaPeriodo` (incluye `#estadoPeriodo`) | col-md-12 |
| 3 | `ddlCuentasDeFondos` | col-md-6 |
| 4 | `lblNombreBanco` | col-md-6 |
| 5 | `secExtractoBanco` | col-md-12 |
| 6 | `CONTROL_FORM_111121379` extracto desde | col-md-4 |
| 7 | `CONTROL_FORM_111121378` extracto hasta | col-md-4 |
| 8 | `saldoincial` | col-md-4 |
| 9 | `secMovimientosSistema` | col-md-12 |
| 10 | `CONTROL_FORM_111121388` pendientes desde | col-md-4 |
| 11 | `CONTROL_FORM_111121387` pendientes hasta | col-md-4 |
| 12 | `secOpcionAvanzada` | col-md-12 |
| 13 | `CONTROL_FORM_111121377` acumula | col-md-12 |
| 14 | `CONTROL_FORM_111123244` estilos | col-md-12 |

**D2 — Rótulos.** "Cuenta bancaria"; "Banco"; "Desde (fecha inicial del extracto)"; "Hasta (fecha
final del extracto)"; "Saldo inicial según el extracto"; "Desde (movimientos del sistema)";
"Hasta (movimientos del sistema)"; "Saldo final solo con la cartola importada" (límite de 50 caracteres del título).

**D3 — Estado del período.** Un `<span id="estadoPeriodo">` dentro de `secCuentaPeriodo`.
`FORM_ONLOADRECORD` llama `mostrarEstadoPeriodo(row)`: lee `FECHA_CIERRE` y `SALDO_FINAL` del
registro con una búsqueda de clave sin distinguir mayúsculas (el ABM entrega claves como
`coD_CUENTA_FONDO`/`horA_CIERRE`), y escribe "Abierto" o "Cerrado el dd/mm/aaaa · saldo final X"
(el importe sin formatear por código: se muestra con el formato que trae, EVT-01). Para el alta,
`FORM_ONAFTERNEWRECORD` (evento nuevo, código a confirmar en `skills/esquema-eventos.json`) escribe
"Nuevo".

**D4 — Validación en la base (BD-01).** SP nuevo `PROC_VAL_PERIODO_CONCILIACION` (30 caracteres),
solo lectura, contrato `RESULTADO`/`MENSAJE_ERROR` (todos los problemas, uno por línea, cortado a
500). Parámetros: `P_COD_CONCILIACION_BANCARIA` (NULL en un alta), `P_COD_CUENTA_FONDO`,
`P_FECHA_EXTRACTO_DESDE`, `P_FECHA_EXTRACTO_HASTA`, `P_FECHA_PENDIENTE_DESDE`,
`P_FECHA_PENDIENTE_HASTA` (`DATE`). Reglas: obligatorios presentes; desde ≤ hasta en ambos rangos;
superposición = otro período de la misma cuenta con `DESDE <= P_HASTA AND HASTA >= P_DESDE`
(hasta 3 listados con número y fechas); período existente con `FECHA_CIERRE` no nula → rechazo.
Fechas del mensaje en dd/mm/aaaa. Script en ISO-8859-1.

**D5 — JS.** En `FORM_SCRIPTS`:
- `validarPeriodoConciliacion()`: llamada síncrona a `PROC_VAL_PERIODO_CONCILIACION` (igual que
  `validarFormatoCartola` del paso 1), fechas con `moment(v, 'DD/MM/YYYY').format('YYYY-MM-DD')`,
  vacíos como `undefined`; la clave del período sale de `#abm-clave` solo cuando el estado del ABM
  es edición (formato exacto de la clave a confirmar en la task 3.4).
- `cargarBancoDeCuenta(codCuenta)`: reemplaza `CallWebService` por `WebserviceJKMT.Ejecutar` con
  `BSAlert` ante error; la usan `FORM_ONLOADRECORD` y `DDLCUENTASDEFONDOS_ONSELECTITEM`.
- `proponerPendientesHasta()`: si pendientes hasta está vacío, copia extracto hasta. Evento del
  control `CONTROL_FORM_111121378` con el tipo que figure en `relaciones_controles` para INPUT
  DATE2 (27).
- Se comentan, con fecha, `CargarBanco`, `carcarbancoselect`, `CalcularHoraDesdeEntero` y
  `validardts` (convención: no borrar código).
- `FORM_ONBEFOREINSERTRECORD`/`UPDATERECORD`: `if (!validarPeriodoConciliacion()) return false;`
  y mantienen la línea de `formatearNumero` del saldo tal como está.

**D6 — Saldo negativo.** Se quita la llamada a `validardts`. Si `validaNumericos` (KEYPRESS de
`saldoincial`, función global no incluida en `api/`) impide tipear `-`, el KEYPRESS pasa a una
función de `FORM_SCRIPTS` que permite un `-` inicial y delega el resto en `validaNumericos`.

**D7 — Obligatorios.** `REQUERIDO = 1` en `ddlCuentasDeFondos`, `CONTROL_FORM_111121379`,
`CONTROL_FORM_111121378`, `CONTROL_FORM_111121387` con `modificar_control`.

## Risks / Trade-offs

- [Períodos superpuestos o cerrados existentes ya no se pueden volver a guardar sin corregir] →
  es la regla pedida; el mensaje dice con qué período se pisan o desde cuándo está cerrado.
- [`formatearNumero` en `ONBEFORE*` contradice EVT-01] → se deja; quitarlo exige verificar cómo
  postea el ABM un `jk_Moneda`, fuera de este alcance.
- [`crear_control`/`mover_control` pueden borrar propiedades `*_VAR*` de los hermanos] → tras los
  movimientos se compara cada control contra su versión anterior en `PROCESOS_SISTEMAS_CONTROLES`.
- [DESARROLLO no respondía al proponer] → la task 1.1 reverifica la tabla y
  `PROC_GET_TOTAL_SEMI_CARTOLA_BA` en DESARROLLO antes de aplicar.
- [Superposición calculada solo sobre las fechas de extracto] → los rangos de pendientes pueden
  pisarse a propósito (arrastran movimientos no conciliados de meses anteriores).
