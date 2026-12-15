# Proposal

## Why

`abm/PeriodosConciliacionesBancarias` (1111210214) es el paso 2 del circuito de conciliación y hoy
es una sola fila de campos sin agrupar: no se distingue qué fechas son del extracto del banco y
cuáles de los movimientos del sistema, los obligatorios de la tabla no se marcan, se pueden cargar
períodos superpuestos de la misma cuenta (P-01), editar un período ya cerrado sin aviso (P-04) y no
se admite el saldo inicial negativo real de una cuenta en sobregiro (P-03; en FUTURO ya existe uno
que no se puede volver a guardar). Es el paso siguiente del plan de la auditoría
(`docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md`, §7.4 y §8), después
de `dreg-formatos-cartola-abm-entendible`.

## What Changes

- Pantalla agrupada en secciones con títulos: **Cuenta** (cuenta y banco), **Extracto del banco**
  (desde, hasta, saldo inicial según el extracto), **Movimientos del sistema a conciliar**
  (pendientes desde/hasta) y **Opción avanzada** (acumula saldo cartola), con rótulos que dicen
  qué es cada dato.
- Estado del período visible: "Abierto" o "Cerrado el <fecha> — saldo final <importe>".
- Obligatorios marcados en pantalla según la tabla: cuenta, extracto desde/hasta, pendientes hasta
  (además del saldo inicial, que ya lo estaba) (P-02).
- Validación al guardar en un SP nuevo `PROC_VAL_PERIODO_CONCILIACION`, con todos los problemas
  juntos: desde ≤ hasta en ambos rangos, sin superposición de fechas de extracto con otro período
  de la misma cuenta (indica con cuál) (P-01) y sin cambios sobre un período cerrado (P-04).
- **Comportamiento**: se permite el saldo inicial negativo (se quita la validación `>= 0`, P-03).
- Al cargar "Extracto hasta", se propone el mismo valor en "Pendientes hasta" si está vacío.
- Guía en pantalla (HTMLBOX) con el mismo estilo que la de formatos de cartola: qué es cada rango
  de fechas, con un ejemplo de período mensual.
- Limpieza del JS: `CallWebService` pasa a `WebserviceJKMT.Ejecutar` con aviso de errores; se
  comenta el código muerto (`#ucHoraCierre`, `CalcularHoraDesdeEntero`, `validardts`). El
  `formatearNumero` del saldo en los `ONBEFORE*` (EVT-01) **no se toca**: el ABM envía el valor
  del input al guardar y quitarlo podría cambiar cómo se graba el importe; queda para otro change.
- `ACUMULA_SALDO_CARTOLA` mantiene su comportamiento: solo cambia el rótulo y se explica en la guía.

## Capabilities

### New Capabilities
- `PeriodosConciliacionesBancarias/periodo-conciliacion-bancaria`: alta y edición de un período de
  conciliación bancaria por cuenta (rangos del extracto y de movimientos del sistema, saldo
  inicial, estado) y las reglas que se validan al guardarlo.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210214-PeriodosConciliacionesBancarias/` — controles
  `ddlCuentasDeFondos` (111121375), `lblNombreBanco` (111121376), `CONTROL_FORM_111121377`
  (acumula), `CONTROL_FORM_111121379`/`111121378` (extracto desde/hasta), `CONTROL_FORM_111121388`/
  `111121387` (pendientes desde/hasta), `saldoincial` (111121384), `CONTROL_FORM_111123244`
  (HTMLBOX de estilos). Eventos `FORM_SCRIPTS`, `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`,
  `FORM_ONBEFOREUPDATERECORD`, `CONTROL_FORM_111121384_KEYPRESS` y uno nuevo `onSelectItem`/cambio
  de "Extracto hasta".
- **Tools MCP**: `modificar_control` (títulos, `REQUERIDO`, `RESPONSIVE`), `crear_control` (títulos
  de sección, estado del período, guía), `mover_control`, `crear_evento_control`,
  `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD**: SP nuevo `PROC_VAL_PERIODO_CONCILIACION` (solo lectura, contrato `RESULTADO`/
  `MENSAJE_ERROR`), script en `db-scripts/PeriodosConciliacionesBancarias/pendientes/`. Sin
  cambios de esquema. No se modifica ningún objeto existente (`PROC_GET_BANCO_X_CONCILIACION` solo
  se sigue consumiendo).
- **Dependencias nuevas**: webservice `PROC_VAL_PERIODO_CONCILIACION`, a declarar en
  `dependencias/dependencias.json`.
- **Datos existentes**: no se modifican. Los períodos superpuestos ya cargados siguen como están,
  pero no se podrán volver a guardar sin corregir las fechas; los cerrados ya no se podrán editar
  desde este ABM.
- **Riesgo**: ninguno sobre otros formularios. `abm/ImportarCartola` y `abm/PreConciliaciones`
  leen `CONCILIACIONES_BANCARIAS` igual que hoy.
