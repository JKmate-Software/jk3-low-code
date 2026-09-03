## Why

En `abm/ConsultaMostradorServiciosSociales`, la columna `ACCION` de la grilla `grddocumentos`
(solapa "Documentos") dispara `verarchivo(ruta)` al hacer clic. Esa función solo sabe manejar `ruta`
como una ruta de archivo de red (`\\192.168.10.x\...`, `Y:\...`) que resuelve server-side vía
`getftp`, con ramas específicas para `PRJ_FUTURO` y `PRJ_ODONTOS`. En un entorno con solo
`PRJ_ROVIEDO` activo, el proc que alimenta la grilla devuelve directamente una URL (`http(s)://...`)
en lugar de una ruta de archivo, y ninguna rama la contempla: cae en el `else` final
(`FOLDER: "visaciones"`), que intenta un `getftp` sobre una URL y no abre nada.

## What Changes

- Agregar en `verarchivo(ruta)` (`eventos/1000010134-FORM_SCRIPTS.js`) una detección genérica al
  inicio de la función: si `ruta` empieza con `http://` o `https://`, abrirla directo con
  `window.open(ruta, "Reporte", "left=300,width=800,height=800,scrollbars=NO")` (mismo patrón que ya
  usan las demás ramas) y salir, sin evaluar `PRJ_FUTURO`/`PRJ_ODONTOS`. No depende de un
  precompilador puntual — cubre cualquier entorno que devuelva URL directa, sin agregar una rama por
  cliente cada vez.
- No se modifica `cargaescaneo()` ni `GRDDOCUMENTOS_ONPINTARCELDA`: en el entorno afectado (sin
  `PRJ_ODONTOS`), el botón ya se arma con `onclick="verarchivo(RUTA)"` tal cual hoy — el fix vive
  enteramente dentro de `verarchivo`.

## Capabilities

### New Capabilities

- `consulta_mostrador_servicios_sociales/apertura-documentos-url-directa`: no existe spec previo
  para este formulario (el spec de `visualizacion-documentos-cliente` de un change anterior todavía
  no fue sincronizado a `openspec/specs/`). Se documenta el comportamiento esperado de
  `verarchivo`: cuando el valor recibido ya es una URL absoluta, debe abrirse directamente en una
  ventana nueva, sin pasar por la resolución de archivo server-side (`getftp`).

### Modified Capabilities

Ninguna.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-FORM_SCRIPTS.js`
  (función `verarchivo`, evento de formulario `FORM_SCRIPTS`).
- **Tools MCP para el cambio estructural**: ninguna — es código de un evento de formulario ya
  existente, se edita el `.js` directamente. Requiere `compilar_y_previsualizar` (`formId
  1000010134`) para que el servidor tome el código actualizado del evento.
- **Cambios de BD**: sin cambios de esquema. No se toca ningún procedure, tabla, vista ni trigger.
- **Dependencias nuevas**: ninguna. El webservice `escaneosClientes` que alimenta la grilla no
  cambia su contrato.
