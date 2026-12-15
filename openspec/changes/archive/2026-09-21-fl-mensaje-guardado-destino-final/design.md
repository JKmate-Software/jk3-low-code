## Context

`guardarF()` en `100384967-funeraria_des_fin/eventos/100384967-FORM_SCRIPTS.js` ya llama, bajo
`existePrecompilador("PRJ_SANTA_ROSA")`, a `agregarMensajeModSepelio($("#lblCodSerSep").val(),
_cod_usuario, "Modificar destino final")` dentro del callback de éxito de
`Insertar_Dest_Final`/`Insertar_Dest_Final_Futuro`. `agregarMensajeModSepelio` es una función
compartida (definida en la plantilla, no en este formulario) que solo arma el payload e invoca
`WebserviceJKMT.Ejecutar("Insertar_Mensaje_x_Fuente", ...)` -- no hace falta tocarla ni duplicarla,
alcanza con variar el string de `MENSAJE` que se le pasa según el caso. El mismo patrón
(`existePrecompilador("PRJ_SANTA_ROSA")` + `agregarMensajeModSepelio`) ya se repite en
`100384970-funeraria_egr_sto`, así que el criterio de "alta vs. modificación" que se defina acá es
el que debería reutilizarse cuando este mismo pedido llegue a otros formularios (fuera de alcance
de este change tocar `funeraria_egr_sto`).

`cargarDatos()` (mismo archivo, se ejecuta al abrir el formulario) pide `Get_Ser_Calle_Ser_Sep` y
guarda la fila completa en la variable global `jsonData` antes de que el usuario edite nada --
incluye `COD_ENTIDAD_DESTINO`, que es `null` cuando el `SERVICIO_SEPELIO` todavía no tiene destino
final cargado. `guardarF()` nunca reasigna `jsonData`, así que en el momento de guardar sigue
reflejando el estado previo al guardado actual.

Ver proposal.md - Why. Ver specs/funeraria_des_fin/mensaje-guardado-destino-final/spec.md para el
contrato de comportamiento completo.

## Goals / Non-Goals

**Goals:**
- Elegir, dentro de `guardarF()`, el texto del mensaje según si `jsonData.COD_ENTIDAD_DESTINO` era
  `null` (alta) o no (modificación) antes de este guardado.
- Para el caso de alta, construir el mensaje con el nombre del destino final elegido, la fecha de
  salida de compromiso y la fecha de logística de salida.

**Non-Goals:**
- No se amplía el gate `existePrecompilador("PRJ_SANTA_ROSA")` a otros precompiladores/clientes.
- No se toca `agregarMensajeModSepelio` ni el webservice `Insertar_Mensaje_x_Fuente` -- se
  reutilizan tal cual.
- No se replica este criterio en `funeraria_egr_sto` ni en ningún otro formulario en este change.
- No se agrega manejo de error/rollback nuevo alrededor de la inserción del mensaje.

## Decisions

**Detección de alta vs. modificación: `jsonData.COD_ENTIDAD_DESTINO` antes de guardar, no el
`resultados` de `Insertar_Dest_Final`.** El SP `PROC_INGRESAR_DATOS_SERV_CALLE` es un `UPDATE` puro
sobre `SERVICIO_SEPELIO` (no distingue alta/modificación en su retorno, solo `COD_ERROR`), y
`jsonData` ya es el snapshot pre-guardado disponible en el mismo scope de `guardarF()` sin pedir
nada nuevo al servidor. Alternativa descartada: agregar un flag de "es alta" al webservice --
implicaría tocar `PROC_INGRESAR_DATOS_SERV_CALLE`/`Insertar_Dest_Final`, fuera de alcance para un
cambio que es puramente de historial/mensajería.

**Armado del mensaje de alta con el texto ya visible en pantalla (`$("#ddlDesFin_JKSEARCH")`,
`$("#FecSalCom")`, `$("#FecLogSal")`), no con los `parametros` enviados al SP.** Los campos de
fecha en `parametros` ya viajan normalizados (`moment(...).format('YYYY-MM-DD HH:mm')`) sin el
formato legible que tienen en pantalla (`DD/MM/YYYY hh:mm A`); leer los mismos controles que ya usa
`guardarF()` para armar `parametros` evita reformatear fecha dos veces con criterios distintos.

**Corrección durante implementación:** `ddlDesFin` no es un `<select>` nativo en runtime — el
widget `cJKSelect` (`api/jkselect.js`) reemplaza el control original por un
`<input type="hidden" id="ddlDesFin">` (guarda el código) más un input de búsqueda sibling
`#ddlDesFin_JKSEARCH` (guarda el texto visible, seteado por `selectItem(value, text)`). Por eso
`$("#ddlDesFin option:selected").text()` — la opción original de esta decisión, antes de verificar
el DOM real — no matchea nada y devuelve `""` en silencio (jQuery no tira error sobre un selector
sin resultados). El nombre del destino se obtiene con `$("#ddlDesFin_JKSEARCH").val()`, no con
`parametros.COD_ENTIDAD_DESTINO` (es solo el código).

**El mensaje de modificación se mantiene equivalente al actual (`"Modificar destino final"`).** El
pedido del desarrollador solo pidió enriquecer el caso de alta; no hay indicación de qué otro dato
agregar al caso de modificación, y el texto actual ya es correcto para ese caso -- ver proposal.md.

## Risks / Trade-offs

[Riesgo] Si alguno de los tres campos (`ddlDesFin`, `FecSalCom`, `FecLogSal`) está vacío en el
momento de guardar (el formulario no los exige como obligatorios) → Mitigación: armar el mensaje
igual, omitiendo o marcando como "sin dato" el campo vacío en vez de fallar o insertar `undefined`
en el texto.

[Riesgo] `jsonData` es una variable global mutable en `SCRIPT`; si en el futuro otro evento la
reasigna entre `cargarDatos()` y `guardarF()` (por ejemplo, tras un guardado exitoso previo en la
misma sesión sin recargar la página), la detección de alta vs. modificación quedaría desactualizada
→ Mitigación: ninguna nueva en este change -- hoy `guardarF()` ya asume que `jsonData` refleja el
estado cargado y navega (`location.href = URL`) después de guardar, por lo que la página siempre se
recarga entre un guardado y el siguiente.
