## Context

`abm/consultageneralcliente` (Honduras) no usa el mecanismo estándar de formato numérico de
`js/cFuncionesGrillas.js` (clases `jk_Moneda`/`jk_Numero`, aplicadas por
`#formatearValorSegunClase()`/`#formatearBaseGlobal()`/`inicializarFormateoNumerico()`). El
`CLASS` de las 10 columnas monetarias del formulario está vacío, el campo de cabecera `#SALDO` es
`input type="number"` (no admite separadores) y el alert de saldo a favor arma el texto a mano con
`"$" + formatearNumeroinicio(...)`. Ver `proposal.md` — Why para el detalle completo del estado
actual. Patrón de referencia ya vigente en el repo: módulo `ordenescompra`, que usa
`jk_Moneda`/`jk_Numero` en sus columnas de grilla.

## Goals / Non-Goals

**Goals:**
- Que el formato de todo importe visible en el formulario salga de la configuración de la
  instalación (`D_PREFIJO`/`D_SUFIJO`/`D_SEPARADOR_MILES`/`D_SEPARADOR_DECIMAL`/`D_CANT_DECIMALES`/
  `D_NEGATIVO_ENTRE_PARENTESIS`), no de código hardcodeado en el JS del formulario.
- Reusar el mecanismo estándar del framework en vez de escribir una función de formato propia.

**Non-Goals:**
- No se decide en este change si `formatearNumeroinicio()` existe como global del framework — es
  un punto a confirmar en el entorno real antes de implementar (ver "A confirmar" en la tarea
  JKmate #6098); el diseño ya asume que se deja de invocar si no existe, sin alternativa a
  desarrollar dentro de este change.
- No se toca ningún stored procedure/webservice (ver proposal.md — Impact).
- No se replica en otros clientes/jardines (alcance solo Honduras).

## Decisions

**1. Formato de grilla vía clase `CLASS=jk_Moneda`, no formateando el valor antes de llenar la
grilla.** Es el mecanismo que ya usa `ordenescompra` y el único soportado por
`inicializarFormateoNumerico()`: la grilla necesita el número crudo para poder tipar/ordenar la
columna correctamente (ver AC-09 de la tarea — orden numérico, no alfabético). Alternativa
descartada: seguir formateando el string en el JS de carga (`cargarCredCuoperPar()`,
`cargarCremacionesPropuesta()`, etc.) — es lo que ya hace mal el formulario hoy (`formatearTexto()`
solo envuelve en `<span>`, no ordena ni alinea bien, y le compite con el mecanismo del framework en
vez de usarlo).

**2. Al sacar el pseudo-formato del JS, comentar el código removido con fecha y desarrollador en
vez de borrarlo**, seguiendo la convención del repo para JS de eventos JK3 (`No borrar código —
comentarlo con fecha + desarrollador`). Aplica a las 4 líneas/bloques de `formatearTexto()`/wrapper
`<span>`/`formatearNumeroinicio()` que se quitan de `cargarCredCuoperPar()`,
`cargarCremacionesPropuesta()`, `cargarGRILLACUOTAS()` y `cargarPagosClientes()`.

**3. Campo `#SALDO`: cambiar el tipo de control (`INPUT INT` → texto de solo lectura) en vez de
forzar formato sobre un `input type="number"`.** Un `<input type="number">` no admite separador de
miles ni símbolo por definición del navegador (ver proposal.md), así que no hay forma de aplicar
`jk_Moneda` sin cambiar el tipo de control. Alternativa descartada: dejar el `input number` y
formatear solo visualmente con JS custom — reintroduce el mismo antipatrón que el resto del change
está eliminando (formato manual en vez de mecanismo estándar), y en un `input number` el navegador
igual rechazaría mostrar el valor formateado.

**4. Guarda de resultado vacío en `validarSaldoFavorCliente()` antes del cambio de formato, no
después.** El bug de `ReferenceError` silencioso (si `formatearNumeroinicio` no existe) y el de
`resultados[0]` sin chequear longitud son independientes del formato en sí, pero se corrigen en la
misma pasada porque están en la misma función y el fix de formato ya obliga a reescribir esas
líneas.

## Risks / Trade-offs

- [Cambiar `#SALDO` de `input number` a texto de solo lectura es un cambio de tipo de control, no
  solo de estilo] → Mitigación: el dato que expone sigue siendo el mismo (`resultados[0].SUM`), y
  el campo ya es de solo lectura en la práctica (se carga vía `cargarSaldoCliente()`, no hay
  evidencia de que el usuario lo edite); si algún handler dependiera de que sea `input[type=number]`
  específicamente (validación HTML5 nativa, `.val()` numérico en otro punto del formulario), haría
  falta revisarlo al implementar — no se detectó ningún caso así en el relevamiento de la tarea.
- [`formatearNumeroinicio()` no está en el repositorio — puede no existir como global del
  framework] → Mitigación: confirmar en el entorno real antes de tocar el JS (AC-03 de la tarea);
  si no existe, las dos llamadas actuales (alert y `cargarPagosClientes()`) quedan cubiertas por el
  nuevo formato vía `jk_Moneda`/formato global, así que no se pierde funcionalidad al dejar de
  invocarla.
- [Valores de `D_PREFIJO`/`D_SEPARADOR_MILES`/etc. mal configurados en la instalación de Honduras]
  → Mitigación: es un prerequisito a confirmar antes de implementar (ver tarea JKmate #6098); si
  están mal, corregirlos ahí es parte del alcance porque es el único punto de origen del símbolo de
  moneda — no hay fallback en el JS del formulario.

## Migration Plan

Cambio acotado a un único formulario (`abm/consultageneralcliente`, Honduras): sin plan de
migración de datos ni rollback especial — revertir es re-aplicar `CLASS` vacío a las columnas,
restaurar el JS comentado, y volver `#SALDO` a `INPUT INT` vía las mismas tools MCP
(`modificar_columna_grilla`/`modificar_control`) seguido de `compilar_y_previsualizar`.

## Open Questions

- Valores reales de `D_PREFIJO`/`D_SUFIJO`/`D_SEPARADOR_MILES`/`D_SEPARADOR_DECIMAL`/
  `D_CANT_DECIMALES` en la instalación de Honduras — no cambia el approach ni las specs, solo debe
  confirmarse antes de implementar tasks.md.
- Si `formatearNumeroinicio()` existe como global del framework — tampoco cambia el approach (en
  ambos casos se deja de invocar en el formulario), solo determina si además hay que revisar por
  qué está definida donde sea que esté.
