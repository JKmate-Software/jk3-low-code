## Context

Ver proposal.md (Why). Estado actual relevado en DESARROLLO:

- La validación vive en `verificarCampos()` (`eventos/1111111731-FORM_SCRIPTS.js`, ~L315-338). Ya lee
  `$("#condicion_impuesto_venta").val()` (dominio `PROC_GET_DOMINIO('CONDICION_IMPUESTO_VENTA')`: `Gravado`,
  `Exento`, `No gravado`) y `FuncionesGrillas.data("GRILLA_ALICUOTAS").filas.length`. En teoría ya valida
  el estado final, así que el defecto no es obvio con solo leer el código.
- El getter `filas` (`api/cFuncionesGrillas.js`, `data(id)`) arma el array con
  `resultado[indices[idx]] = _data_`, usando los índices internos de DataTables. Esos índices no se
  compactan después de `row(idx).remove()` (`borrarFilaGrilla`), así que el array puede quedar **ralo** y
  su `.length` puede contar huecos de filas eliminadas. Es el candidato principal en el lado JS.
- El flag global `camposValidos` (FORM_SCRIPTS L3) solo se pone en `true` al final de `verificarCampos()` y
  nunca vuelve a `false`. `FORM_ONBEFOREUPDATERECORD`/`FORM_ONBEFOREINSERTRECORD` ignoran el `return false`
  de `verificarCampos()` y deciden por ese flag.
- El evento de columna `GRILLA_ALICUOTAS_DESPUESAGREGARFILAFORM` (orden 11349) tiene un `alert("asdasda")` de depuración, que se dispara en el
  caso Exento → Gravado.
- En DESARROLLO no hay triggers, excepciones ni SPs sobre `ARTICULOS`/`ARTICULOS_TIPOS_ALICUOTAS` que
  validen condición vs. alícuotas. La base de Oasis Norte puede tener uno propio, y no está accesible desde
  el MCP `jk3-DESARROLLO`.

## Goals / Non-Goals

**Goals:**
- Confirmar la causa raíz con una reproducción real antes de tocar código.
- Una única función de validación, pura respecto del DOM de la grilla, que cuente solo filas reales.
- Que el resultado de la validación decida el guardado, sin arrastrar estado de un intento anterior.

**Non-Goals:**
- Corregir el getter `filas` de `api/cFuncionesGrillas.js`: es API de plataforma compartida por todos los
  formularios, fuera del alcance de este formulario.
- Revisar el resto de las validaciones de `verificarCampos()` (subgrupo, código, descripción, bienes de uso).
- Cambiar la rama `PRJ_SANTA_ROSA`.

## Decisions

1. **Diagnóstico primero (acordado con el desarrollador).** Se reproducen los escenarios del spec en
   DESARROLLO con un artículo real `Gravado` con alícuotas (ej. `COD_ARTICULO = '0001'`), usando Claude in
   Chrome e inspeccionando `FuncionesGrillas.data("GRILLA_ALICUOTAS").filas` por consola antes de guardar.
   En paralelo, el desarrollador corre en la base de Oasis Norte la consulta de triggers sobre `ARTICULOS` y
   `ARTICULOS_TIPOS_ALICUOTAS` (ver tasks 1.2). El resultado define si se activa la rama condicional de BD.
2. **Contar filas vigentes con un helper.** Se agrega en `FORM_SCRIPTS` una función
   `contarAlicuotasVigentes()` que hace `filas.filter(fila => fila)` (descarta huecos/`undefined`). No filtra
   por tipo de impuesto: `verificarCampos()` corre antes de `guardarDatosGrilla()`, así que una fila recién
   agregada todavía puede no tener `COD_TIPO_ALICUOTA` en `_data_` (se descartó en el apply). También se agrega
   `validarCondicionImpuestoAlicuotas()`, que devuelve `true` o muestra el `BSAlert` y devuelve `false`.
   `verificarCampos()` la invoca en lugar de las tres comprobaciones inline actuales, con los mismos textos
   de mensaje. *Alternativa descartada*: corregir el getter en `cFuncionesGrillas.js`, porque impacta a
   toda la plataforma.
3. **Flag reseteado + retorno explícito.** `verificarCampos()` pone `camposValidos = false` al entrar y
   devuelve `camposValidos` al final. Los `onBefore*` hacen `if (!verificarCampos()) return false;`. Se
   mantiene la variable global por compatibilidad con otros usos. *Alternativa descartada*: eliminar el
   flag, porque es más invasivo y no aporta al fix.
4. **Código anterior comentado, no borrado**, con fecha y referencia a la tarea #6209 (convención JK3). El
   `alert("asdasda")` se comenta igual.
5. **Rama condicional de BD.** Solo si 1.2 encuentra un trigger que valida por sentencia contra lo persistido,
   el ajuste se redacta en `db-scripts/articulos/pendientes/` para esa instalación y no se ejecuta sin
   confirmación. Antes se corre `JKMT_DONDE_SE_USA` si el objeto es un SP.

**Resultado del diagnóstico (apply, 2026-09-30):** en la base de Oasis Norte solo existen `TR_ARTICULOS_INS` y
`TR_ARTICULOS_INS_HIST` (AFTER INSERT de stock e historial, sin validación de alícuotas). La causa queda en el
JS del formulario, así que la decisión 5 no se activa.

## Risks / Trade-offs

- [La reproducción en DESARROLLO no falla, porque el problema es propio de la base de Oasis Norte] → la
  rama condicional de BD (decisión 5). El fix JS igual queda como endurecimiento válido.
- [Resetear `camposValidos` cambia el comportamiento de guardados que hoy pasaban por el flag pegado en
  `true`] → es justamente el defecto. Se cubre con el escenario "Un guardado válido previo no habilita uno
  inválido posterior".

## Migration Plan

Solo JS de eventos, sin migración de datos. Rollback: descomentar el código anterior en los `.js` y
recompilar.
