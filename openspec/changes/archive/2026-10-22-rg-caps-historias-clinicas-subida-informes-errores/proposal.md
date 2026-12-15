## Why

En CAPS, al adjuntar un estudio desde `abm/historias_clinicas` (modal "Agregar Informe Médico"), cuando el controlador `archivos/recibirarchivobase64` rechaza el archivo (`codError -999`, "Este tipo de archivo no esta soportado...") el spinner `#spinnerArchivos` queda visible para siempre: `enviararchivoa()` no tiene callback `error` y `completado` no valida la respuesta. El usuario percibe que "tarda muchísimo" cuando en realidad la subida ya falló y nadie se lo informa. Además, si se presiona "Agregar Informe Médico" antes de que termine la lectura del archivo (FileReader asíncrono), se envía `ARCHIVO` vacío y el server responde el mismo error.

## What Changes

- `enviararchivoa()` (`FORM_SCRIPTS`): agregar callback `error` a `WebapiJKMT.llamada` y validar la respuesta en `completado`; si no hay `URL`, ocultar `#spinnerArchivos`, mostrar con `BSAlert` el mensaje devuelto por el server y no llamar a `guardararchivo()`.
- `guardararchivo()` (`FORM_SCRIPTS`): ocultar `#spinnerArchivos` también cuando `SALIDA === 1` (hoy solo se oculta en éxito o error de red).
- `ARCHIVOINFORME_CHANGE` + click de "Agregar Informe Médico" (`CONTROL_FORM_11160718_CLICK`): no permitir el envío mientras la lectura del archivo no terminó (`contenidoarchivo` vacío); avisar al usuario que espere.
- Fuera de alcance: modificar el tope de 20 MB del cliente (queda condicionado a confirmar el límite real de request del server de CAPS), la configuración IIS/.NET del server y el código muerto del formulario `1000010168-adjuntarinforme`.

## Capabilities

### New Capabilities
- `historias_clinicas/adjuntar-informe-medico`: subida de un archivo de estudio/informe al paciente desde el modal "Agregar Informe Médico", con feedback garantizado al usuario ante éxito o falla.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1000010192-historias_clinicas/eventos/`
  - `1000010192-FORM_SCRIPTS.js` (funciones `enviararchivoa`, `guardararchivo`).
  - `1000010192-11160715-ARCHIVOINFORME_CHANGE.js`.
  - `1000010192-11160718-CONTROL_FORM_11160718_CLICK.js`.
- **Tools MCP**: ninguna estructural (no se crean ni modifican controles ni eventos nuevos); edición directa de eventos existentes vía Edit/Write sobre el VFS + `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Sin cambios en el webservice `setinsertarchivoinformeshc` ni en el SP `INS_ARCHIVOS_INFORMES_H_C`, ni en el controlador `archivos/recibirarchivobase64`; no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Despliegue**: verificar que la versión del formulario en DESARROLLO coincida con la de CAPS antes de publicar.
