**Tarea JKmate:** #7110 -- Agregar Saldo final y sección de resultado de la conciliación en PeriodosConciliacionesBancarias (como desktop)

# Proposal

## Why

En `abm/PeriodosConciliacionesBancarias` el usuario no puede ver ni corregir el saldo final del
período (`CONCILIACIONES_BANCARIAS.SALDO_FINAL` existe pero no tiene control) ni ve cómo quedó la
conciliación. En la Ficha de Conciliaciones Bancarias de desktop ambas cosas están a la vista
(Saldo Final y el recuadro Conciliado / Pendientes / Total Conciliación), y el cliente quiere lo
mismo en JK3.

## What Changes

- Nuevo input **Saldo final** (`SALDO_FINAL`) en la sección 2 "Extracto del banco", editable y
  **no obligatorio**, con el mismo control que `saldoincial`: clase `jk_Moneda` (que da el formato)
  y admite "-" inicial (`permitirSaldoConSigno`) para cuentas en sobregiro.
- Nueva sección 5 **"Resultado de la conciliación"** (solo lectura) con una tabla Debe / Haber /
  Total por fila, igual que desktop:
  - **Conciliado**: movimientos del sistema conciliados en el período (`DET_CONCILIACIONES_BANCARIAS`).
  - **Pendientes**: partidas cargadas a mano en la solapa Pendientes (`DET_CONCILIACIONES_PENDIENTES`).
  - **Total Conciliación**: `SALDO_INICIAL` + Debe conciliado - Haber conciliado.
  - **Pendientes Conciliación**: `DEBE_PENDIENTE_CONCILIAR` / `HABER_PENDIENTE_CONCILIAR` del período.
- Nuevo SP de solo lectura `PROC_GET_TOTALES_CONCILIACION` (con su webservice) que devuelve esos
  importes para un período, consumido desde `FORM_ONLOADRECORD`.
- En un alta, la sección de resultado se muestra en cero, sin llamar al SP.

Fuera de alcance: Saldo Contable de desktop, botones "Cargar Movimientos De Fondos" / "Relacionar
datos del banco", la grilla de movimientos (`abm/PreConciliaciones`) y cualquier cambio en la lógica
de conciliación o cierre.

## Capabilities

### New Capabilities
- `PeriodosConciliacionesBancarias/resultado-conciliacion`: totales del resultado de la conciliación
  de un período (Conciliado, Pendientes, Total Conciliación, Pendientes Conciliación) y cómo se
  calculan y muestran.

### Modified Capabilities
- `PeriodosConciliacionesBancarias/periodo-conciliacion-bancaria`: la sección "Extracto del banco"
  suma el Saldo final editable y opcional; la pantalla pasa a tener cinco secciones.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210214-PeriodosConciliacionesBancarias/` (`abm/PeriodosConciliacionesBancarias`,
  tabla `CONCILIACIONES_BANCARIAS`). Hoy tomado por SANTAROSAPROD.
  - Controles nuevos: input `saldoFinal` (`SALDO_FINAL`), HTMLBOX `secResultadoConciliacion`
    (encabezado de sección) y 10 STATIC `jk_Moneda` con los importes (ver design.md, decisión 2).
  - Eventos: keypress nuevo en `saldoFinal`; se reescriben completos `FORM_SCRIPTS`,
    `FORM_ONLOADRECORD` y `FORM_ONAFTERNEWRECORD`.
- **Tools MCP**: `crear_control`, `modificar_control`/`mover_control` (orden de los controles),
  `crear_evento_control`, `crear_webservice_desde_procedure` (crea y linkea),
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema (las columnas ya existen). Un SP nuevo, solo lectura:
  `db-scripts/PeriodosConciliacionesBancarias/pendientes/01-PROC_GET_TOTALES_CONCILIACION.sql`.
  No se modifica ningún objeto existente, por eso no hay consumidores afectados.
- **Dependencias** a declarar en `dependencias/dependencias.json`: webservice
  `PROC_GET_TOTALES_CONCILIACION` (nuevo).
