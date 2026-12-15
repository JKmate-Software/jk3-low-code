**Tarea JKmate:** #5884 — [Ticket 74327] Ajuste formatos Funeraria - VALOR CHAR
**Ticket JKmate:** #74327 (referencia mencionada en la tarea; no verificada en el sistema de tickets — la tarea aclara "no encontrado, verificar número/origen")

## Why

En los checklists de Funeraria (`100385004-formulario_servicio_sepelios`, generador embebido
`1000010306-generador_automatico_formularios`), un item con valor por defecto configurado
(`VALOR_DEFECTO_CHAR`) y sin ninguna variable asociada (`ITEMS_TEMAS.COD_VARIABLE IS NULL`) muestra
ese default un instante al crearse el control y después queda en blanco. El SP
`PROC_GET_VALORES_VARIABLE` resuelve el valor de cada item con `LEFT JOIN VARIABLES`/
`LEFT JOIN VARIABLES_FORMATOS` y siempre devuelve `VALOR_CHAR` (y el resto de las columnas
`VALOR_*`) coalesceado a un valor "vacío" en vez de `NULL`, tanto si el item no tiene variable
asociada como si la tiene pero todavía no se guardó nada — el JS que consume esto no tiene forma de
distinguir ambos casos y termina pisando el default también cuando no debería. Afecta a cualquier
TIPO de item (Caracter, Memo, Lógico, Numérico, Entero, Fecha), no solo a los de tipo Caracter que
reportó originalmente el ticket 74327: de 103 items `TIPO='Caracter'` en `ITEMS_TEMAS`, 70 no tienen
variable asociada; de 41 `TIPO='Lógico'`, los 41; los 4 `TIPO='Memo'` tampoco.

## What Changes

- Modificar el stored procedure `PROC_GET_VALORES_VARIABLE`: agregar `AND IT.COD_VARIABLE IS NOT
  NULL` a su `WHERE` (hoy es solo `WHERE FTIC.MACRO = :MACRO_ENTRA`). El SP deja de devolver fila
  para items sin variable asociada, sin importar el TIPO.
- Ningún cambio de código JS ni de otro objeto de BD. `FRAMEFORMGEN_llenarFormulario` (el JS que
  pinta los valores) no se toca — sigue recibiendo menos filas del mismo webservice, sin cambiar su
  lógica.

## Capabilities

### New Capabilities

- `formulario_servicio_sepelios/valor-defecto-items-sin-variable`: el checklist debe respetar el
  valor por defecto de un item cuando ese item no tiene ninguna variable asociada, en vez de
  pisarlo con un valor vacío resuelto por el mecanismo de variables. No existe spec previa para
  este formulario en `openspec/specs/`, así que se documenta como capability nueva.

### Modified Capabilities

(ninguna)

## Impact

- **Código/formulario afectado**: ninguno — no hay cambios de estructura de formulario ni de JS de
  eventos. El único formulario cuyo comportamiento observable cambia es
  `100385004-formulario_servicio_sepelios` (vía el embebido `1000010306-generador_automatico_formularios`),
  porque es el único consumidor confirmado del webservice `PROC_GET_VALORES_VARIABLE` (verificado
  contra `METODOS_WEBSERVICES`/`PROC_SIST_METODOS_WEBSERVICES` en la instancia real — no hay otro
  formulario ni proceso linkeado a ese webservice).
- **Tools MCP**: ninguna — este change no crea ni modifica controles, eventos, webservices,
  browsers ni reportes vía MCP. Es puramente un cambio de SQL en un stored procedure existente.
- **Cambios de BD**: sí — `CREATE OR ALTER PROCEDURE PROC_GET_VALORES_VARIABLE` (modificación de un
  procedure existente, agrega una condición al `WHERE`; misma firma de parámetros y mismas columnas
  de `RETURNS`). Script en `db-scripts/formulario_servicio_sepelios/pendientes/`, pendiente de
  confirmación del desarrollador antes de ejecutarse.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json` de ningún formulario.
- **Consumidores del SP modificado** (verificado con `JKMT_DONDE_SE_USA('PROC_GET_VALORES_VARIABLE', NULL, NULL, NULL)`
  contra la instancia real): un único consumidor, `abm/formulario_servicio_sepelios` (evento
  `FORM_SCRIPTS`, función `cargarVariables()`) — riesgo **MEDIO** (cambia solo lógica interna del
  SP — qué filas devuelve según `COD_VARIABLE` — misma firma de parámetros y mismas columnas de
  `RETURNS`, sin agregar/quitar/renombrar ningún campo).
- **Fuera de alcance (explícito)**: no se toca `FRAMEFORMGEN_llenarFormulario` ni ningún otro JS de
  `1000010306-generador_automatico_formularios`/`100385004-formulario_servicio_sepelios`. No se toca
  el camino de `Get_Resp_Form_Ser_Sep`/`PROC_GET_RESP_FORM_HIST_SERVSEP` (respuestas ya guardadas del
  checklist, vía `HIST_FORM_TEMAS_ITEMS_TEMAS`), que ya funciona correctamente hoy y es independiente
  de este fix.
