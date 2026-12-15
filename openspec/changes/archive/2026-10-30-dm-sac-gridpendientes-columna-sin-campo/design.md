## Context

Ver proposal.md (Why). `gridPendientes` (control 1003887) se llena desde tres lugares:

- `seleccionarCliente` en `FORM_SCRIPTS.js` (≈ líneas 161-212), vía el enlace "Ver Gestiones" de
  `gridBuscar`: arma las columnas calculadas y cambia a la solapa `tbPenCli` o `tbIni`.
- `BTNFILTRARPENDIENTES_CLICK.js`: arma las columnas calculadas.
- `BTNBUSCLI_CLICK.js` (control 1003834): carga las filas crudas en 4 de sus 5 ramas (la de nombre no
  llena `gridPendientes`).

DataTables avisa una sola vez por dibujado, en la primera celda que falta. Por eso hoy se ve solo
`COL_1003887_1` (la columna "Acción"), aunque en las filas crudas faltan varias claves más.

## Goals / Non-Goals

**Goals:**
- Que ninguna carga de `gridPendientes` dispare el aviso tn/4.

**Non-Goals:**
- Unificar en una función de `FORM_SCRIPTS` el armado de las filas de pendientes, que hoy está
  duplicado en 5 o 6 lugares (opción B, descartada por el desarrollador).
- Tocar `PROC_GET_MENS_PEND_X_CLI`, `PROC_GET_MENS_PEND_X_CLI_Y_BAND` o sus webservices.
- Corregir otros problemas del mismo evento, como el `alert()` en los callbacks de error.

## Decisions

- **Opción A: comentar las llamadas en `BTNBUSCLI_CLICK.js` en vez de armar ahí las columnas.** La
  búsqueda ya obliga a pasar por "Ver Gestiones" para operar sobre el cliente, y `seleccionarCliente`
  llena la grilla completa. La rama de nombre ya funciona así. La alternativa B (extraer una función
  compartida y llamarla también desde la búsqueda) resuelve el mismo síntoma con más superficie de
  cambio, y queda para otro change si hiciera falta.
- **Comentar, no borrar.** Así lo pide la convención del IDE JK3: las 4 llamadas se dejan comentadas,
  con una línea `// 2026-10-29: comentado, gridPendientes se llena en seleccionarCliente ("Ver Gestiones")`.
  El evento se reescribe completo y se relee en frío contra el original (regla de "Escritura sobre el
  VFS").
- **`CAMPO` en la columna, no en la grilla.** Se usa `modificar_columna_grilla` con
  `CAMPO = "ACCION"`. La tool identifica la columna por `ordenColumna` (1-based), y en la grilla
  conviven `ORDEN` 15 y `POSICION` 0. Antes de aplicar, hay que confirmar a qué valor refiere la tool
  y verificar después en `form.json` que el cambio cayó en `CONTROL_GRID_1003887_15` y no en otra
  columna.
- **`CAMPO` `ACCION` del control grilla padre**: no tiene efecto. Vaciarlo (`modificar_control`) es
  opcional y solo se hace si, al compilar, se confirma que no altera el render.

## Risks / Trade-offs

- [El usuario esperaba ver los pendientes apenas elegía el cliente en el browser] → Hoy esa carga
  produce el aviso, así que no era un flujo usable. Ahora sigue el mismo camino que la búsqueda por
  nombre. Si el cliente lo pide, se resuelve con la opción B.
- [`ordenColumna` apunta a otra columna] → Verificar en frío en `form.json` y `form.html` (header
  `data-CAMPO="ACCION"` en `data-ID="CONTROL_GRID_1003887_15"`) y, si cayó en otra columna,
  corregirla con la misma tool.
- [Rollback] → Volver a `CAMPO = ""` con `modificar_columna_grilla` y descomentar las llamadas en
  `BTNBUSCLI_CLICK.js`. No hay cambios de BD.
