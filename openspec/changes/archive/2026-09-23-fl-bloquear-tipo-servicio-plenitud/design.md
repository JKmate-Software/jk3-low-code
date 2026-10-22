## Context

`ddlTipSer` es un select ajax de JK3 (`COD_TIPO_CONTROL` 17): en runtime el `<select id="ddlTipSer">`
nativo queda oculto y JK3 lo reemplaza visualmente por un `input hidden` (código real seleccionado)
más un `#ddlTipSer_JKSEARCH` de texto para buscar/mostrar la descripción (ver memoria
`cjkselect-ddlDesFin-no-es-select-nativo` sobre este mismo mecanismo en otro control). Deshabilitar
solo el `<select>` subyacente no bloquea la interacción real del usuario, que ocurre sobre el input
de búsqueda.

El formulario ya tiene un evento `onLoad` (`eventos/1118515015-FORM_ONLOAD.js`) que hoy fija el
valor inicial de `ddlTipSer` vía `JKSelectInstances["ddlTipSer"].selectItem(...)`. Ver proposal.md
por el motivo de negocio.

## Goals / Non-Goals

**Goals:**
- Bloquear la edición de `ddlTipSer` únicamente para la instalación `PRJ_PLENITUD`, cubriendo tanto
  el input oculto de código como el input de búsqueda de texto que expone JK3 para un select ajax.
- No afectar la carga/visualización del valor ya seleccionado.

**Non-Goals:**
- No se toca `PROC_GET_TIPO_SERVICIO` ni el dataset de opciones del control.
- No se generaliza el mecanismo de bloqueo a otros controles ni otros formularios — solo
  `ddlTipSer` en `funeraria_datos_generales`.

## Decisions

- **Detección de instalación:** usar el patrón multi-tenant estándar de JK3 por precompilador,
  `existePrecompilador("PRJ_PLENITUD")`, dentro del evento `onLoad` del formulario — es el mecanismo
  documentado y usado en otros formularios del repo para variar comportamiento por cliente
  (alternativa descartada: leer el nombre de instancia por un webservice/consulta a
  `CONFIGURACION_GENERAL`, innecesario habiendo un helper de precompilador ya resuelto en runtime).
- **Bloqueo del control:** en el mismo evento `onLoad`, cuando `existePrecompilador("PRJ_PLENITUD")`
  sea verdadero, llamar a `JKSelectInstances["ddlTipSer"].disabled()` (API oficial de JK3 para
  SelectAJAX, `skills/api/api-selectores.md`) en vez de deshabilitar por jQuery los inputs
  subyacentes — **corrección durante apply**: `$("#ddlTipSer_JKSEARCH").prop("disabled", true)` es un
  no-op, confirmado con el spec de Playwright (`funerariaDatosGenerales.spec.js`): ese input ya viene
  `disabled`/`readonly` en el markup base de todo select ajax (es de solo click, no de tipeo libre),
  así que el atributo nativo no controla si la interacción real (abrir el buscador) queda bloqueada.
  `instance.disabled()` sí lo hace, según su propia documentación ("se bloquean todas las
  interacciones").
- **Ubicación del cambio:** editar directamente `eventos/1118515015-FORM_ONLOAD.js` (evento ya
  existente) en vez de crear un evento nuevo — no se toca ningún control ni columna de grilla, por
  lo que no aplica ninguna tool MCP de estructura.

## Risks / Trade-offs

- [Riesgo] El id real del input de búsqueda generado por el select ajax puede no ser exactamente
  `#ddlTipSer_JKSEARCH` en este control puntual → Mitigación: antes de escribir el código definitivo
  en la fase de apply, inspeccionar el `ddlTipSer` ya renderizado en `form.html` (tras
  `compilar_y_previsualizar`) para confirmar el id/selector real del input de búsqueda, en vez de
  asumir el nombre por analogía con otro control.
- [Riesgo] Deshabilitar el input con `.prop("disabled", true)` puede no impedir la apertura del
  dropdown de búsqueda del select ajax si JK3 maneja la interacción por eventos de foco/click en vez
  de por el estado nativo `disabled` → Mitigación: verificar visualmente en el preview del
  formulario (`abrir_vista_previa_formulario`/`capturar_vista_previa_formulario`) que el control
  efectivamente no permite abrir ni escribir en el buscador estando en PRJ_PLENITUD.
