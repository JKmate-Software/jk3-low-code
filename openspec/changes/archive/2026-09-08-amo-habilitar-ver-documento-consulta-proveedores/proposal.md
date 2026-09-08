**Tarea JKmate:** #5935 -- ABM Proveedores: habilitar boton "Ver documento" en modo Consulta

## Why

En el ABM de Proveedores, pestaña Documentos, el ícono "Ver documento" (ojo) de la grilla
`GRILLA_ESCANEOS` queda inhabilitado en modo Consulta/Browse por un bloqueo de
`pointer-events` que se aplica a toda la fila en lugar de solo a los elementos editables. El
usuario no puede visualizar un adjunto ya cargado sin pasar a modo Edición, lo cual no tiene
justificación funcional (`verDocumento()` solo abre el archivo en una nueva pestaña, no
depende del estado del formulario).

## What Changes

- En `eventos/1111111647-FORM_ONLOADRECORD.js`, reemplazar el bloqueo de `pointer-events: none`
  aplicado vía `setTimeout` + selector jQuery a la fila completa de `GRILLA_ESCANEOS` por un
  toggle de clase (`grilla-solo-lectura`) sobre el contenedor de la grilla según
  `ABMForm.estado`. El bloqueo original tenía dos problemas, no solo uno: además de bloquear
  el ícono `#eye` (el reportado por el ticket), el mecanismo por `setTimeout` de una sola vez
  competía con el redibujado de la grilla al abrir la pestaña Documentos y en la práctica
  tampoco bloqueaba de forma confiable ni las celdas editables ni el ícono `#minus` (hallazgo
  durante la implementación, confirmado en vivo con Playwright y por el desarrollador). El
  reemplazo por clase CSS resuelve ambos: en `eventos/1111111647-FORM_SCRIPTS.js` se agrega una
  regla `<style>` (inyectada una sola vez) que aplica `pointer-events: none` a los
  inputs/selects/textarea y al ícono `#minus` de cualquier fila de `GRILLA_ESCANEOS` mientras el
  contenedor tenga la clase `grilla-solo-lectura` -- sin depender de timing, porque la regla se
  reaplica sola a cualquier fila que exista en cualquier momento. El ícono `#eye` (ver
  documento) queda explícitamente excluido del bloqueo en ambos modos.
- En la misma regla `<style>`, el ícono `#minus` además recibe `opacity: 0.65` (mismo tono que
  Bootstrap usa para un botón deshabilitado, ej. "Cargar") mientras está bloqueado en Consulta,
  y recupera su color original en Edición -- pedido explícito del desarrollador tras probar el
  fix en vivo, para que el ícono no se vea "activo" cuando en realidad no responde al click.
- El combo "Tipo de documento" de la grilla no es un `<select>` nativo -- es un widget de
  búsqueda propio con un `<input>` de texto y dos `<button>` (desplegar/limpiar). El selector
  original de la regla `<style>` (que solo cubría `input, select, textarea`) no bloqueaba esos
  botones; se agregó `button` al selector para que el desplegable tampoco se pueda abrir en
  modo Consulta -- pedido explícito del desarrollador tras probar el fix en vivo.

## Capabilities

### New Capabilities
- `proveedores/ver-documento-adjunto-modo-consulta`: el botón "Ver documento" de la grilla de
  adjuntos del ABM de Proveedores debe permitir abrir el archivo tanto en modo Edición como en
  modo Consulta/Browse.

### Modified Capabilities
(ninguna -- no existe spec previo para el ABM de Proveedores en este repo)

## Impact

- **Formulario/código afectado**: `JK3-ADA/Forms/1111111647-proveedores/eventos/1111111647-FORM_ONLOADRECORD.js`
  (bloque que antes aplicaba `pointer-events` sobre las filas de `GRILLA_ESCANEOS`, ahora un
  toggle de clase) y `eventos/1111111647-FORM_SCRIPTS.js` (nueva regla `<style>` inyectada una
  vez, junto al bloque preexistente `if (ABMForm.estado !== "3") { $("#minus")/$("#eye")
  .prop("disabled", true) }` que no se tocó -- ese `.prop('disabled')` sobre elementos `<i>` no
  tiene efecto real en el navegador, es código inerte preexistente, no relacionado con este fix).
- **Tools MCP**: ninguna -- es edición directa de un evento de formulario ya existente
  (`FORM_ONLOADRECORD`), no requiere `crear_evento_*`/`modificar_control` ni recompilación de
  estructura. Sí corresponde correr `compilar_y_previsualizar` después de guardar el `.js` para
  que la instancia tome el cambio.
- **Cambios de BD**: sin cambios de esquema (no hay tareas de BD en este change).
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json`
  (no se agrega ni cambia ningún webservice/browser/reporte).
