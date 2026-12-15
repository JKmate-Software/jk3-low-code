**Tarea JKmate:** #7155 -- Vaciar formulario abm/pruebaAdjuntos y armar prototipo de edición de foto de perfil

## Why

Antes de llevar la edición de foto de perfil a un formulario real, se necesita validar la UX de
carga, recorte y zoom de un avatar circular. `abm/pruebaAdjuntos` no tiene uso productivo y ya
funciona como sandbox de prototipos descartables del equipo (chat de prueba, vista de
notificaciones), así que se reutiliza una vez más: se vacía por completo y se arma desde cero el
prototipo de foto de perfil.

## What Changes

- Eliminar todos los controles y eventos actuales de `abm/pruebaAdjuntos` (170421180), incluyendo
  los dos prototipos previos ya documentados en OpenSpec (`CHAT_PRUEBA` y la vista de notificaciones
  reales por `?testNotificacion`). **BREAKING** para quien dependa de esos prototipos: quedan
  reemplazados por el nuevo sandbox de foto de perfil.
- Agregar breadcrumb + título estándar ("Perfil"), igual que el resto de los formularios del
  sistema.
- Agregar una primera opción "Foto de perfil" que abre una modal de recorte de avatar.
- La modal permite elegir una imagen, previsualizarla dentro de un cuadrado con un círculo de
  recorte superpuesto, moverla/arrastrarla y hacerle zoom; el recorte final se calcula 100%
  client-side como un cuadrado (1:1).
- Al confirmar, el avatar de la pantalla principal se actualiza con la imagen recortada solo en
  memoria/preview (sin persistencia en base de datos ni envío a webservice).

## Capabilities

### New Capabilities
- `prueba_adjuntos/prototipo-recorte-foto-perfil`: vaciado completo del formulario y nuevo
  prototipo de carga + recorte circular (1:1) de foto de perfil, 100% client-side.

### Modified Capabilities
- `prueba_adjuntos/salto-linea-mensaje-chat-prueba`: se elimina por completo (el chat `CHAT_PRUEBA`
  que describe deja de existir en el formulario).
- `prueba_adjuntos/vista-notificaciones-reales`: se elimina por completo (la vista de notificaciones
  por `?testNotificacion` deja de existir en el formulario).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421180-pruebaAdjuntos/` (`abm/pruebaAdjuntos`),
  controles y eventos existentes (`CHAT_PRUEBA`, `BUTTON_ADJ_ARCHIVOS`, `CHATBTNENVIAR`,
  `FORM_onLoad`/`FORM_onUnload`/`FORM_SCRIPTS`) — todos se eliminan y se reemplazan.
- **Tools MCP**: `eliminar_control` (y equivalentes de eventos) para vaciar; `crear_control` /
  `mover_control` / `crear_evento_formulario` / `crear_evento_control` para el prototipo nuevo;
  `compilar_y_previsualizar` después de cada tanda.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT/UPDATE — el recorte es 100%
  client-side y no se persiste.
- **Dependencias**: a evaluar durante el diseño si se linkea alguna librería JS de crop/zoom ya
  referenciada en otros formularios del proyecto (ninguna dependencia de webservice/browser/reporte
  nueva prevista, ya que no hay backend involucrado).
- **Specs previas afectadas**: `openspec/specs/prueba_adjuntos/salto-linea-mensaje-chat-prueba/
  spec.md` y `openspec/specs/prueba_adjuntos/vista-notificaciones-reales/spec.md` se remueven al
  archivar este change — este change incluye sus delta specs con `REMOVED Requirements`.
