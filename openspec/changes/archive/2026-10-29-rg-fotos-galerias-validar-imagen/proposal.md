**Ticket JKmate:** #75183 -- Fotos Galerías: combo "Id. Galería" vacío - falta procedimiento PROC_MM_GET_GALERIA_MOV

## Why

En Fotos Galerías (`abm/galerias_imagenes_mov`), si el usuario aprieta Guardar sin haber subido la imagen,
antes de que termine la subida o con una subida fallida, el insert llega con `IMAGEN` nulo y la base lo
rechaza con un error técnico (`validation error for column "GALERIA_IMAGENES_MOV"."IMAGEN", value "*** null
***" At procedure 'SIS_INSJK3_REGISTRO'`). Lo reportó Jardines del Recuerdo Honduras al cargar las fotos del
CRM, después de publicar `PROC_MM_GET_GALERIA_MOV` (causa original del ticket, resuelta sin desarrollo; ver
`docs/explorations/75183-fotos-galerias-combo-vacio-validacion.md`).

## What Changes

- Antes de insertar o modificar, el formulario valida que haya una galería elegida y una imagen subida
  (ruta cargada); si falta alguna, avisa con un mensaje claro y no guarda.
- Mientras se sube la imagen, Guardar y Subir quedan deshabilitados y se rehabilitan al terminar.
- Si la subida falla (error de la llamada o respuesta sin URL), se avisa al usuario y la ruta no se
  completa.

## Capabilities

### New Capabilities
- `galerias_imagenes_mov/validacion-imagen`: validación de galería e imagen antes de guardar una foto y
  manejo de la subida de la imagen en Fotos Galerías.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1002011615-galerias_imagenes_mov/` (Fotos Galerias), hoy no montado
  en la instancia. Eventos existentes: `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD` y
  `FORM_SCRIPTS` (función `subirArchivo()`).
- **Tools MCP:** `tomar_formulario_inspeccion` (montar el formulario) y `compilar_y_previsualizar`. Sin cambios
  de controles ni eventos nuevos: se edita el `.js` de eventos existentes.
- **Base de datos:** sin cambios de esquema ni SPs (no hay scripts en `db-scripts/`).
- **Dependencias:** ninguna nueva en `dependencias/dependencias.json` (la subida usa el controlador
  `archivos/recibirarchivobase64` vía `WebapiJKMT.llamada`, como hoy).
- **CRM:** sin cambios. `crm_galerias` y `crm_galeria` solo leen lo que guarda este ABM.
- **Clientes:** el cambio aplica a todos los clientes que usan el formulario al publicarlo.
