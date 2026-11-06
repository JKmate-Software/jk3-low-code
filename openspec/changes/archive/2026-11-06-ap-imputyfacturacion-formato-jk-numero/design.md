# Design

## Context

Ver `proposal.md` (Why). Estado relevante:

- `jk_Numero`/`jk_Moneda` (en `api/apiJKMT.js`, librería de plataforma) cambian cómo funcionan `$.fn.val()` y
  `$.fn.text()` en los controles que llevan esas clases:
  - **Escritura**: guarda un valor real en formato máquina (`"1234.5"`) y muestra el texto formateado según
    `PROC_GET_FORMATO__MONEDA(NULL)`, que es la moneda corriente.
  - **Lectura**: `.val()` devuelve ese valor real como **texto**.
  - **Recorte**: `normalizarNumero` trunca a `D_CANT_DECIMALES`, no redondea.
- Esquema viejo, con formato argentino fijo:
  - `formatearNumeroinicio(n)`: reemplaza `.`→`,` y aplica `SeparadordeMiles`.
  - `formatearNumero(s)`: borra `.` y reemplaza `,`→`.`.
  - Aplicado sobre un valor real de `jk_Numero`, `formatearNumero` borra el punto decimal.
- `PROC_CONSULTA_DEUDA_AGRUP_SEMI` arma `SEMI_PAGOS_MOSTRADOR` y en el `FOR` final devuelve
  `PUNITORIO = PUNITORIO + CALC_PUNITORIO`, que viene de `NUMERIC(18,5)`, y `CALC_GASTOS` en `NUMERIC(18,5)`.
  Solo redondea con el precompilador `FACT_SIN_DECIMAL`. Firebird ajusta los decimales al asignar a los
  `NUMERIC(18,2)` de salida, pero `CALC_GASTOS` sale con 5 decimales, y una moneda con
  `CANT_DECIMALES` distinto de 2 no se respeta.
- Convenciones del repo: CTRL-02, GRID-02 y EVT-01 de `docs/convenciones/preferencias-formularios.md`. Este
  formulario ya figura en EVT-01 como "a corregir".

## Goals / Non-Goals

**Goals:**
- Un solo esquema de formato en el formulario: clases `jk_Numero` (grilla) y `jk_Moneda` (importes fuera de
  grilla).
- Que todo valor numérico guardado en `FuncionesGrillas.fila(...)` sea un `number`, nunca texto.

**Non-Goals:**
- Modificar `api/apiJKMT.js` (`normalizarNumero`, `formatearNumero`, `formatearNumeroinicio`), que es de
  plataforma y compartido.
- El SP de PRJ_ODONTOS (`WS_PROC_CONSULTA_DEUDA_AGRUPSEMJK3` → `PROC_CONSULTA_DEUDA_AGRUPSEMJK3`), que no existe
  en DESARROLLO.
- Otros formularios que usan el esquema viejo.

## Decisions

1. **Clases, no formateo por código.**
   - Grilla con `jk_Numero` (GRID-02) y controles de importe con `jk_Moneda` (CTRL-02). `ordenarnum` se
     reemplaza, no se suma.
   - Descartado: corregir solo `CONTROL_GRID_11096_12_ONOBTENERVALOR`. Arregla el `NaN`, pero deja el formato
     argentino fijo para las instalaciones con punto decimal.
2. **Eventos de grilla.**
   - `GRILLACUOTAS_ONPINTARCELDA` deja de formatear importes y devuelve `valor`. Se conservan las ramas de
     fechas.
   - `ONOBTENERVALOR` de `_11`, `_12` y `_16` devuelve `parseFloat(valor)`, o 0 si viene vacío o no es
     numérico. El valor ya llega en formato máquina.
   - `KEYUP` de `_11` y `_16` queda solo con Enter → `validarDatos`: se saca `SeparadordeMiles` y el agregado de
     `,` con la tecla 110.
   - `KEYPRESS` de `_11` y `_16` deja de llamar a `validaNumericos` y devuelve `true`, porque `jk_Numero` ya
     filtra el teclado. No existe tool para borrar un evento, así que se deja inocuo.
3. **Lecturas y escrituras en `FORM_SCRIPTS`.**
   - `validarDatos`: `parseFloat(X.val())`, sin `formatearNumero`. La línea 3373 (PRJ_ODONTOS) compara contra
     `Number(fila.CANCELA)`.
   - `SumaTatal`: escribe los totales con `.val(número)`, sin `formatearNumeroinicio`.
   - `pTotal` es HTML embebido y oculto: recibe el número crudo y no lleva clase.
   - `BTNPAGOCUENTA_CLICK`: `$("#txtPagoCuenta").val(Number(SALDO_A_FAVOR))`.
   - Las líneas 2465–2466 (`parseFloat($("#lblPunitorios").val())`) no cambian: con `jk_Moneda`, `.val()`
     devuelve el valor real.
4. **Sumas.** En `CheckSel_CheckedChanged` (1862 y 1873) y `SeleccionarPago` (862 y 869), cada término pasa por
   `Number(...)`. Es una defensa ante un valor en texto que llegue por otro camino.
5. **Redondeo en el SP.**
   - `PROC_CONSULTA_DEUDA_AGRUP_SEMI` lee `CANT_DECIMALES` de `PROC_GET_FORMATO__MONEDA(NULL)`, la misma moneda
     que usan las clases.
   - En el `FOR` final aplica `ROUND(..., :CANT_DEC)` a `MONTO`, `CAPITAL`, `INTERES`, `PUNITORIO`, `GASTOS`,
     `DESCUENTO`, `TOTAL`, `CALC_PUNITORIO` y `CALC_GASTOS`.
   - La firma y el resto de la lógica (incluidos `FACT_SIN_DECIMAL` y el parche `CAPITAL = CAPITAL + INTERES`)
     no cambian.
   - Descartado: redondear en JS. Lo decidió el desarrollador, para corregir en el origen.
6. **Excepción provisoria: `GRDDEVENGAMIENTO`.**
   - Los dos `GRDDEVENGAMIENTO_ONPINTARCELDA` arman el pie de totales como HTML (`<th>...</th>`), donde las
     clases no actúan.
   - Se reemplaza `formatearNumeroinicio(valor.toFixed())` por `formatearNumeroVisualSinMoneda(valor.toFixed(D_CANT_DECIMALES))`,
     que respeta la configuración.
   - **Deuda:** pasar ese pie a un esquema por clase (p. ej. un control o una celda con `jk_Numero` escrita con
     `.text()`). Queda comentado en el evento con el formato de workaround del repo y anotado acá.
7. **Código reemplazado.** Se comenta con fecha, en vez de borrarse (convención JS), salvo las ramas triviales
   de `ONPINTARCELDA` y los `KEYUP`, que se reescriben enteros.

## Risks / Trade-offs

- [`jk_Moneda` agrega el `PREFIJO` en los totales del pie, que hoy no lo muestran] → Es lo decidido por CTRL-02.
  Hay que verificarlo visualmente en el pie.
- [Algún camino escribe en `fila.X` un texto formateado que no pasa por los eventos tocados] → Las sumas usan
  `Number(...)`, y la verificación en Chrome alterna la selección varias veces con PRJ_TEPIC.
- [El SP corre en todas las instalaciones] → Con `CANT_DECIMALES` 2, el redondeo no cambia los importes
  actuales salvo `CALC_GASTOS`. El rollback se extrae antes de aplicar.
- [`lblcancelar` es editable (INPUT TEXT) y no tiene eventos propios en el formulario] → `jk_Moneda` acepta
  ingreso; no se agrega lógica nueva.

## Migration Plan

1. Extraer el rollback del SP y aplicar el script (`jkmate-apply`, con confirmación).
2. Cambiar las clases con las tools MCP y editar los eventos.
3. Correr `compilar_y_previsualizar` y verificar en frío.
4. Rollback: reaplicar `rollback/<fecha>-proc-consulta-deuda-agrup-semi-redondeo-rollback.sql` y restaurar los
   eventos con la versión anterior (`COD_MODIFICACION`).
