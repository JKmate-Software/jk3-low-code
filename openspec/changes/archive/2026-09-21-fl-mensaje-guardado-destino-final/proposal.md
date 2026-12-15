**Tarea JKmate:** #6087 -- Insertar mensaje al guardar destino final (funeraria_des_fin)

## Why

Al guardar el destino final desde `funeraria_des_fin` (bajo `PRJ_SANTA_ROSA`), `guardarF()` ya
inserta un mensaje en el servicio de sepelio vía `agregarMensajeModSepelio`, pero siempre con el
texto fijo `"Modificar destino final"`, sin distinguir si es la primera carga de estos datos o una
modificación posterior de datos ya cargados. Para la primera carga ese texto es incorrecto y no
aporta información útil al historial del servicio: no dice cuál es el destino elegido ni cuándo
está programada la salida.

## What Changes

- En `guardarF()` de `funeraria_des_fin`, distinguir -- antes de armar el mensaje -- si el guardado
  es la primera carga de los datos de destino final o una modificación de datos ya existentes,
  usando el snapshot cargado por `cargarDatos()` en `jsonData` (ej. `jsonData.COD_ENTIDAD_DESTINO`
  nulo antes de guardar = primera carga).
- Cuando es primera carga: el mensaje insertado debe incluir, como mínimo, el destino final elegido
  (`ddlDesFin`), la fecha de salida de compromiso (`FecSalCom`) y la fecha de logística de salida
  (`FecLogSal`).
- Cuando es modificación de datos ya cargados: se mantiene un mensaje de modificación (equivalente al
  actual `"Modificar destino final"`).
- Sin cambios en el gate `existePrecompilador("PRJ_SANTA_ROSA")` que ya envuelve esta inserción de
  mensaje -- fuera de alcance de este change ampliarlo a otros precompiladores.

## Capabilities

### New Capabilities
- `funeraria_des_fin/mensaje-guardado-destino-final`: mensaje de historial diferenciado (alta vs.
  modificación, con datos del destino) al guardar destino final.

### Modified Capabilities
(ninguna -- no existe spec previa para este comportamiento; el mensaje fijo actual no estaba
especificado)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100384967-funeraria_des_fin/eventos/100384967-FORM_SCRIPTS.js`,
  función `guardarF()` (editar el `.js` de evento ya existente directamente, sin tools MCP de
  estructura).
- **Tools MCP para el cambio estructural**: ninguna -- es edición de código de un evento ya
  existente (`SCRIPT`/`FORM_SCRIPTS.js`), no un control/columna nuevo.
- **Cambios de BD**: sin cambios de esquema. Se reutiliza el webservice ya linkeado
  `Insertar_Mensaje_x_Fuente` (mismo mecanismo que usa `agregarMensajeModSepelio`) y la función
  compartida `agregarMensajeModSepelio` ya definida en la plantilla -- ningún SP/tabla nuevo.
- **Dependencias nuevas**: ninguna -- `agregarMensajeModSepelio` ya está disponible en este
  formulario (se usa hoy en `guardarF()`); no se linkea ningún webservice/browser/reporte nuevo.
