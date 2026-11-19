**Tarea JKmate:** #6653 -- Corregir usuario en reporte de Contactos de cobranza y vínculo con agenda en Consulta General de Cliente
**Ticket JKmate:** #75235 -- Error en consulta General del cliente

## Why

En la pestaña "Contactos de cobranza" de Consulta General de Cliente, Desarrollo Urbano de Tepic reporta
dos fallas: el reporte impreso muestra el nombre del cliente en la columna "Usuario", y los seguimientos
registrados no quedan vinculados a la agenda elegida. El diagnóstico (tarea #6622) ubicó ambas causas en
el formulario y en el reporte, no en los SPs: el reporte enlaza la columna al `NOMBRE` del cliente, y
`CATEGORIA_CC_ONSELECTITEM` descarta la categoría de cobranza de Tepic porque su código es `0`
(`if(value)`), así que `AGENDA_CC` queda sin opciones y `PROC_GRABAR_MENSAJE_EVENTO` nunca recibe
`COD_AGENDA`. En Tepic, 0 de 6316 mensajes de la categoría 0 tienen `COD_EVENTO`.

## What Changes

- Reporte `contactosCobranza` (COD_REPORTE_WEB 1117492): la columna "Usuario" (`Text10`) pasa a mostrar
  `ALIAS` (usuario que registró la gestión) y el encabezado suma el nombre del cliente. Se declaran
  `ALIAS` y `CATEGORIA` en el datasource `PROC_GET_MENSAJESCLIE_X_CLIE` (el SP ya las devuelve; `Text8`
  ya usa `CATEGORIA` sin que esté declarada).
- `CATEGORIA_CC_ONSELECTITEM`: la categoría se considera elegida aunque su código sea `0`, y al cambiar
  de categoría se limpia `AGENDA_CC`.
- `BTN_GUARDAR_CC_CLICK`:
  - `FECHA_HASTA` se manda solo si `HASTA_CC` tiene valor (deja de viajar `"Invalid date"`).
  - `HORA_CC` viaja: fecha `HASTA_CC` + `HORA_CC` en `FECHA_HASTA` y en `FECHA_HORA_AGENDA`.
  - Los callbacks de error usan `BSAlert` en lugar de `alert`.
- Verificar la categoría 2026 ("prueba cobranza", Tepic): 0 de 24 mensajes con evento. Si la causa no es
  la misma que la de la categoría 0, se documenta y se abre un change aparte.

## Capabilities

### New Capabilities

- `consultageneralcliente/contactos-cobranza`: registro de seguimientos de cobranza desde la pestaña
  "Contactos de cobranza" (categoría, agenda, fecha/hora) y su reporte impreso.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011519-consultageneralcliente/` (Consulta General de Cliente), pestaña
  `CONTROL_FORM_111746728`. Hoy no está tomado en esta instancia (`PROCESOS_SISTEMAS.COD_DESARROLLADOR`
  vacío): hay que tomarlo antes de editar eventos.
  - Eventos existentes a reescribir: `CATEGORIA_CC_ONSELECTITEM` (control 111746734, `onSelectItem`) y
    `BTN_GUARDAR_CC_CLICK` (control 111746738, `click`).
  - Sin controles nuevos ni cambios de estructura.
- **Reporte**: `contactosCobranza` (1117492), vía `obtener_json_reporte` / `modificar_json_reporte`.
  `JKMT_DONDE_SE_USA` (reporte): único consumidor `abm/consultageneralcliente` (botón Imprimir
  `CONTROL_FORM_111746742`), **riesgo BAJO** (solo se agregan columnas al datasource y se reenlaza una
  celda; ni el webservice `PROC_GET_MENSAJESCLIE_X_CLIE` ni el SP cambian).
- **Webservice** `PROC_GRABAR_MENSAJE_EVENTO` (111121092): `FECHA_EVENTO` y `FECHA_HASTA` pasan de VarChar
  longitud 8 a 18, igual que el SP (D7). Con 8, cualquier `YYYY-MM-DD` llegaba cortado (`"2026-11-"`) y el
  INSERT en `EVENTOS` fallaba con `conversion error`: todo guardado con agenda daba error, también antes de
  este change (encontrado al probar en DESARROLLO). Riesgo formal **ALTO** (cambia el dominio de dos
  parámetros), en la práctica bajo: solo se usan cuando viene `COD_AGENDA > 0`, lo que hoy entra en 8
  caracteres no cambia y lo más largo deja de cortarse. Consumidores (`JKMT_DONDE_SE_USA`):
  `abm/clientes` (`FORM_ONAFTERINSERTRECORD`, `FORM_ONAFTERUPDATERECORD`, `FORM_SCRIPTS`),
  `abm/AutorizarVenta`, `abm/AutorizarVentaTemporal`, `abm/crm_paso6`,
  `abm/ConsultaMostradorServiciosSociales` (`FORM_SCRIPTS`), `abm/autorizar_contrato_credito` y
  `abm/visualizar_estado_ventaxvendedor` (`BTN_GUARDAR_CLICK`), `abm/ficha_visaciones`, y en este
  formulario `BTN_GUARDAR_AGENDA_CLICK` y `OBS_GUARDAR_CLICK` (mandan `FECHA_EVENTO` como `MM/DD/YYYY`, que
  hoy se corta a `MM/DD/YY`). Hay que replicar el cambio en la base de Tepic.
- **Tools MCP**: `tomar_formulario_inspeccion`, `crear_evento_control` (o edición directa del `.js` de
  `eventos/`, ambos eventos ya existen), `obtener_json_reporte`, `modificar_json_reporte`,
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `PROC_GET_MENSAJESCLIE_X_CLIE`, `PROC_GRABAR_MENSAJE_EVENTO` y
  `PROC_GET_AGENDA_EVENTOS_X_CAT` quedan iguales. Solo un fixture descartable en
  `db-scripts/consultageneralcliente/datos-prueba/` para reproducir la categoría 0 en DESARROLLO.
- **Dependencias**: ninguna nueva (los webservices y el reporte ya están en uso por el formulario).
- **Fuera de alcance**: vincular retroactivamente los mensajes ya grabados sin evento; la pestaña de
  mensajes generales (`BTN_AGENDAR` / `BTN_GUARDAR_AGENDA` / `MODAL_AGENDAR_NOTIF`).
