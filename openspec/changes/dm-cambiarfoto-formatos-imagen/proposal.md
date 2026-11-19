## Why

El formulario `abm/cambiarfoto` ("MI PERFIL") no le dice al usuario qué tipos de imagen puede subir, y hoy en la
práctica solo procesa bien los PNG. Al elegir un archivo, `$("#fotoarchivo").change` (en
`eventos/1000110206-FORM_SCRIPTS.js`) extrae el base64 con `split('data:image/png;base64,')[1]`. Con un JPG o un
BMP el prefijo no coincide y se envía `undefined` a `SetFotoCliente`. `PROC_SET_FOTO_CLIENTE` hace
`UPDATE CLIENTES SET FOTO = :FOTO` sin validar y devuelve `ROW_COUNT`, así que lo más probable es que la foto
actual se borre sin que aparezca ningún error. `guardarfoto()` (la captura con cámara) corta por el mismo prefijo,
pero la imagen se genera con `toDataURL('image/webp')`. Agregar solo la leyenda prometería algo que el sistema
no cumple.

## What Changes

- Se agrega en el HTMLBOX `CONTROL_FORM_10001873`, junto a la opción "Elegir imagen existente", la leyenda
  "Formatos permitidos: PNG, JPG o BMP". También se corrige el error de tipeo "Eliger imagen existente".
- Se agrega `accept=".png,.jpg,.jpeg,.bmp"` al `input#fotoarchivo` (dentro del mismo HTMLBOX), para que el
  selector de archivos ofrezca solo esos tipos.
- En `$("#fotoarchivo").change`: si el archivo no es PNG, JPG/JPEG o BMP, se muestra un mensaje con `BSAlert`
  y no se llama a `SetFotoCliente`. El base64 se toma de lo que sigue a la primera `,` del dataURL, sin
  depender del tipo.
- En `guardarfoto()`: el base64 se extrae de la misma forma y la captura de la cámara (`screenshotButton.onclick`
  en el HTMLBOX `CONTROL_FORM_10001875`) se genera como `image/png`, coherente con la leyenda.
- Se agrega una salvaguarda: si el base64 queda vacío, no se llama a `SetFotoCliente` (así no se pisa la foto
  existente con NULL).

## Capabilities

### New Capabilities
- `cambiarfoto/foto-perfil-formatos-imagen`: formatos de imagen aceptados al cambiar la foto de perfil del
  cliente (archivo o cámara), la leyenda que los informa y el rechazo de los formatos no admitidos.

### Modified Capabilities
_Ninguna._

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1000110206-cambiarfoto/`
  - HTMLBOX `CONTROL_FORM_10001873` (leyenda, typo, atributo `accept` del `input#fotoarchivo`).
  - HTMLBOX `CONTROL_FORM_10001875`, hijo del modal `actualizarfoto` (formato de la captura de cámara).
  - `eventos/1000110206-FORM_SCRIPTS.js` (`$("#fotoarchivo").change`, `guardarfoto()`). Es un evento
    existente: se edita el `.js` completo.
- **Tools MCP**: `modificar_control` (propiedad `TEXTO` de `CONTROL_FORM_10001873` y `CONTROL_FORM_10001875`),
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `SetFotoCliente` → `PROC_SET_FOTO_CLIENTE` no se modifica, así que no aplica
  `JKMT_DONDE_SE_USA`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`. Este formulario ya usa `SetFotoCliente`
  y `getfotocliente`; si no están declarados, queda fuera de alcance.
