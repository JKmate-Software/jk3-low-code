## Why

En `crm_datos_afiliados` (1002011645), en instalaciones México, el campo código postal (`codigo_postal`) es editable
a mano y no se completa según la colonia (`COD_BARRIO`) elegida. Esto permite guardar un CP inconsistente con la
colonia en `DOMICILIOS.CODIGO_POSTAL`. El CP debe salir siempre del maestro de colonias (`BARRIOS.CODIGO_POSTAL`) y
el usuario no debe poder modificarlo.

## What Changes

- Al seleccionar una colonia en `COD_BARRIO` (evento `COD_BARRIO_ONSELECTITEM`), con precompilador `PRJ_MEXICO`, se
  consulta el webservice `PROC_GET_BARRIOS_X_LOCAL_PROV` y se precarga `CODIGO_POSTAL` en `codigo_postal`. El
  bloque viejo comentado (condicionado a `PRJ_TEPIC`) se reemplaza por esta lógica.
- Al cambiar o limpiar la colonia, el CP anterior se limpia antes de cargar el nuevo. Si la colonia no tiene CP
  cargado, el campo queda vacío.
- `codigo_postal` queda **siempre de solo lectura** (deshabilitado), aunque esté vacío.
- Al traer un cliente existente (`CONTROL_FORM_100202534_CLICKBUSCAR`) o copiar la colonia del titular
  (`CHECKBARRIOTITULAR_CLICK`), el CP que se muestra es el de la colonia, no el guardado del cliente.
- El guardado (`CONTROL_FORM_100202585_CLICK` → `ws_crm_crear_cliente_a_precontrato` →
  `PROC_SET_PRECONTRATO_CLI_MOV`) **no cambia**: ya envía `CODIGO_POSTAL` leyendo el campo con `.val()`.

## Capabilities

### New Capabilities
- `crm_datos_afiliados/codigo-postal-por-colonia`: el CP del domicilio del afiliado se deriva de la colonia elegida
  y es de solo lectura (instalaciones México).

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011645-crm_datos_afiliados/eventos/`
  - `1002011645-FORM_SCRIPTS.js`: nueva función que carga el CP según la colonia y bloqueo de `codigo_postal` en
    `inicializarCamposMexico()`.
  - `1002011645-100202533-COD_BARRIO_ONSELECTITEM.js`: llamada a la nueva función. El bloque viejo queda comentado
    con una nota fechada.
  - `1002011645-100202534-CONTROL_FORM_100202534_CLICKBUSCAR.js` y
    `1002011645-10084281-CHECKBARRIOTITULAR_CLICK.js`: el CP se toma de la colonia, no del cliente.
  - `1002011645-10084294-COD_LOCALIDAD_ONSELECTITEM.js`: limpiar el CP cuando se limpia la colonia.
- **Tools MCP:** ninguna estructural. Solo se editan `.js` de eventos que ya existen; `compilar_y_previsualizar`
  al final; `linkear_webservice_formulario` para la dependencia.
- **BD:** sin cambios de esquema. Se consume sin modificar el SP existente `PROC_GET_BARRIOS_X_LOCAL_PROV`, que ya
  devuelve `CODIGO_POSTAL`.
- **Dependencias nuevas en `dependencias.json`:** webservice `PROC_GET_BARRIOS_X_LOCAL_PROV`
  (`COD_METODO_WEBSERVICE` 111741489). Hoy no está linkeado al formulario; se linkea con confirmación del
  desarrollador.
- **Otras instalaciones (no México):** sin cambios visibles. `codigo_postal` sigue oculto.
