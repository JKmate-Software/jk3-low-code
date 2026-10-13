## Context

Motivación en `proposal.md` — Why. Estado técnico relevado (DESARROLLO, 2026-10-09):

- Grilla `CONTROL_FORM_5541` (control 5540): columnas DEBE/HABER con `CLASE = jk_Numero`, edición
  inline (`agregarFilaInline`). El valor tipeado queda como string crudo en el `_data_` de la fila de
  DataTables; las filas cargadas de la base traen formato de máquina (`"184.5000"`, `"123200.00"`).
- Flujo de guardado en runtime: global `guardar()` → `FORM_ONBEFOREUPDATERECORD()` → `ABMForm.guardar()`,
  que serializa `#form-abm` (incluye el hidden `#GRID_DATA_5540`) y postea a `abm/guardar`. Verificado
  con Playwright: modificar `_data_` de la fila + `#GRID_DATA_5540` antes de ese punto llega al backend.
- Formato de empresa: `inicializarFormatoMoneda()` (apiJKMT.js) carga `D_SEPARADOR_DECIMAL`,
  `D_SEPARADOR_MILES`, `D_CANT_DECIMALES` desde `PROC_GET_FORMATO__MONEDA` (MONEDAS de `MONEDA_COR`, con
  fallback `SEPARDECIM`/`SEPARMILES`). `formatearNumeroVisual`/`formatearNumeroVisualSinMoneda` son
  globales; `normalizarNumero` no (queda dentro de un closure: `typeof` = `undefined`).
- `formatearNumeroinicio` (legacy, usado por los totales en la versión de Tepic) reemplaza `.` por `,`
  fijo: origen del `214,02` que ve Tepic con config de punto decimal.
- `stDebe`/`stHaber`/`stDiferencia` son `jk_Moneda`: el override de `$.fn.val` formatea al setear un
  valor de máquina.

## Goals / Non-Goals

**Goals:**
- Un único criterio de interpretación de importes (guardado, totales, visualización) basado en el
  formato de la empresa.

**Non-Goals:**
- Corregir el editor inline `jk_Numero` ni `abm/guardar` (plataforma, se reportan aparte).
- Cambiar otras grillas o formularios que usen `formatearNumeroinicio`.
- Optimizar la llamada a `obtenerCalculosDetalle()` por celda desde `ONPINTARCELDA` (comportamiento
  existente; se mantiene).

## Decisions

**1. `parsearImporte(texto)` propio en `FORM_SCRIPTS`, estricto, en vez de `normalizarNumero` de
plataforma.** `normalizarNumero` no es accesible y además es permisivo: con la config de Tepic convierte
`18,20` en `1820` (borra el separador de miles), justo el error silencioso que se quiere evitar.
Reglas (devuelve `Number` redondeado a 2 decimales, o `null` si no es interpretable):
- vacío / `null` / `undefined` → `0`;
- formato de máquina `^-?\d+(\.\d+)?$` → se acepta tal cual, salvo que la empresa use coma decimal y
  haya exactamente 3 dígitos tras el punto (`1.000` = mil), mismo criterio que la plataforma;
- formato de empresa estricto: `^-?(\d{1,3}(M\d{3})+|\d+)(D\d+)?$` con `M`/`D` = separadores de la
  empresa escapados → se quitan los `M` y `D` pasa a `.`;
- cualquier otra cosa → `null`.
Alternativa descartada: reemplazo fijo `,`→`.` (rompe empresas con coma de miles).

**2. Normalización en `normalizarImportesDetalle()` (FORM_SCRIPTS), llamada al inicio de
`FORM_ONBEFOREUPDATERECORD` y `FORM_ONBEFOREINSERTRECORD`.** Recorre las filas con `_ESTADO_ != 3`,
parsea DEBE/HABER; ante el primer `null` muestra `BSAlert` (ítem, columna, valor, ejemplo armado con
`formatearNumeroVisualSinMoneda("1234.56")`) y devuelve `false`. Si todo es válido escribe
`importe.toFixed(2)` en el `_data_` de cada fila (vía `DataTable().row(idx).data()`) y actualiza
`#GRID_DATA_5540`. Va antes de `PROC_IMPUTAC_DET_MOD_ASEMI` para no recalcular imputaciones de un
guardado que se va a cancelar. Alternativa descartada: validar en `CONTROL_FORM_5541_EDITARFILAFORM` —
en edición inline ese evento no se garantiza (las filas se agregan con `agregarFilaInline`).

**3. Visualización en `CONTROL_FORM_5541_ONPINTARCELDA`** para `columna` DEBE/HABER:
`formatearImporte(valor)` = `formatearNumeroVisualSinMoneda(parsearImporte(valor).toFixed(D_CANT_DECIMALES))`;
si el valor no es interpretable se devuelve tal cual (el usuario ve lo que tipeó y el guardado lo
bloquea). Se mantiene `return valor;` al final para el resto de columnas.

**4. Totales formateados con `formatearNumeroVisual` sobre los `jk_Moneda`.** `obtenerCalculosDetalle()`
suma con `parsearImporte` (inválido = 0), excluye `_ESTADO_ = 3` y setea el total ya formateado
(`formatearTotal()` = `formatearNumeroVisual(toFixed(2))`). Se probó primero setear `toFixed(2)` y dejar que
el override de `.val()` formatee, pero al cargar el registro ese override todavía no está activo y los
totales se veían crudos; con el valor formateado se ven bien en ambos casos (el override lo re-normaliza si
está activo). Se abandona `formatearNumeroinicio` (código comentado con fecha, no borrado).

## Risks / Trade-offs

- [La versión de plataforma de Tepic puede no tener el override de `.val()` para `jk_Moneda`] → los
  totales se verían en formato de máquina (`214.02`), que con la config de Tepic coincide con el formato
  de la empresa; en DESARROLLO sí está verificado.
- [La plataforma podría formatear `jk_Numero` por clase después de `ONPINTARCELDA` (doble formato)] →
  verificar en DESARROLLO al implementar; si la celda ya sale formateada por clase, `formatearImporte`
  no se aplica y la task lo registra.
- [Parseo estricto rechaza entradas que antes "pasaban"] → es el comportamiento elegido: hoy esas
  entradas fallan en el backend o pierden la fila.
- [Desplegar a Tepic arrastra cambios de mayo–octubre 2026] → revisar con el equipo qué incluye esa
  diferencia antes de desplegar.

## Migration Plan

Implementar y validar en DESARROLLO; luego desplegar la versión completa del formulario
`1111111530` a Tepic y validar allí con el asiento 415877. Rollback: restaurar la versión previa de los
eventos desde el historial `PROCESOS_SISTEMAS_EVENTOS`.

## Open Questions

- Mecanismo y responsable del despliegue del formulario a Tepic (no cambia specs ni tasks).
