## Context

Ver proposal.md - Why. Flujo actual en `1000010192-historias_clinicas`:

```
ARCHIVOINFORME_CHANGE -> FileReader.readAsDataURL (async) -> contenidoarchivo / extensionarchivo (globales)
CONTROL_FORM_11160718_CLICK -> show #spinnerArchivos -> validarInforme() -> enviararchivoa()
enviararchivoa() -> WebapiJKMT.llamada(archivos/recibirarchivobase64) -- completado --> guardararchivo()
guardararchivo() -> WebserviceJKMT.Ejecutar('setinsertarchivoinformeshc') -> hide spinner (solo éxito / error)
```

`WebapiJKMT.llamada` acepta `error` como callback de falla de red o de API (`skills/api/api-webapi.md`); hoy no se pasa. Los PDF en general suben bien en CAPS (`ARCHIVOS_INFORMES_H_C` tiene altas del 16/10/2026), así que la falla es puntual por archivo y el problema a resolver acá es que el usuario se entere.

## Goals / Non-Goals

**Goals:** que toda salida del flujo oculte el spinner y comunique el resultado; evitar el envío con el contenido incompleto.

**Non-Goals:** diagnosticar ni corregir el rechazo del servidor (límite de request, validación de tipo), cambiar el tope de 20 MB, tocar `1000010168-adjuntarinforme`.

## Decisions

- **Validar respuesta además de usar `error`**: el server puede contestar HTTP 200 con `codError` en el cuerpo, por lo que `completado` debe chequear que exista `resultado.URL` antes de seguir. Se considera falla cualquier respuesta sin `URL`; el mensaje a mostrar es `resultado.error` si existe, si no uno genérico. Alternativa descartada: confiar solo en `error` (no cubre el 200 con error).
- **Estado de lectura explícito**: en `ARCHIVOINFORME_CHANGE` resetear `contenidoarchivo = ""` al iniciar la lectura y asignarlo en `onload`; el click verifica `contenidoarchivo !== ""` antes de mostrar el spinner. Alternativa descartada: deshabilitar el botón durante la lectura (requiere tocar estado del control y re-habilitarlo en todos los caminos; mayor superficie).
- **Variables**: declarar `extensionarchivo` en `FORM_SCRIPTS` junto a `contenidoarchivo` (hoy es implícita), con `var`, según `jk3-javascript-conventions`.
- **Mensajes**: siempre `BSAlert`, nunca `alert`/`console.log` como única salida.
- **Sin cambios estructurales**: solo se editan eventos existentes; no se usan `crear_evento_*` ni `crear_control`.

## Risks / Trade-offs

- [Pérdida de código al reescribir `1000010192-FORM_SCRIPTS.js` (>1000 líneas) en el VFS] -> editar con Edit puntual o Write del archivo completo, nunca append por shell; releer en frío contra el original antes de compilar y comparar cantidad de funciones.
- [La versión de DESARROLLO difiere de la de CAPS] -> antes de publicar, comparar los tres eventos con la base de CAPS.
- [El problema de fondo (rechazo de ese PDF) sigue ocurriendo] -> aceptado: el change solo garantiza el feedback; el diagnóstico del límite del server se sigue aparte con la captura de Network.

## Open Questions

- Límite real de tamaño de request/campo de formulario del server de CAPS (define si después se ajusta el tope de 20 MB; no afecta este change).
