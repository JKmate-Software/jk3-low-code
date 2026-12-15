**Tarea JKmate:** #6212 -- Grilla Mis Tickets Interno: modo reducido con checkbox independiente en filtros

## Why

La grilla `GRID_MISTICKETS` de `abm/misTicketsInterno` muestra hoy columnas con formato verboso
(prefijo `#T-`, texto completo sin truncar, icono de calendario, prefijo "hace" en la fecha
relativa) que ocupan mucho espacio horizontal. Los usuarios que necesitan ver más filas de un
vistazo no tienen forma de compactar la tabla sin perder la información completa de cada celda.

## What Changes

- Agregar un checkbox `chk_modo_reducido` en la fila de filtros de `abm/misTicketsInterno`
  (dentro de `CONTROL_FORM_17042222`, después de `filtro-fecha-hasta`), que alterna un "modo
  reducido" de presentación en `GRID_MISTICKETS`.
- En modo reducido: `NRO` muestra solo el número; `ASUNTO`, `CLIENTE`, `RESPONSABLE` y `ULTIMA
  AGENDA` truncan con "..." por encima de un ancho máximo en `%` y muestran un tooltip/popover
  Bootstrap con el texto completo al hacer hover; `ULTIMA AGENDA` oculta el ícono de calendario;
  `ACTUALIZADO` quita el prefijo "hace"; cualquier "SIN ASIGNADO" se muestra como "-".
- El checkbox es una preferencia de visualización desacoplada del mecanismo de filtros: no suma al
  contador de filtros activos de `BTN_LIMPIAR` ni se resetea al presionarlo.

## Capabilities

### New Capabilities
- `misTicketsInterno/vista-reducida-grilla`: modo de presentación compacto para
  `GRID_MISTICKETS`, activado por un checkbox independiente del resto de los filtros.

### Modified Capabilities
(ninguna — `misTicketsInterno/filtros-siempre-visibles` ya enumera explícitamente los filtros que
cuenta `BTN_LIMPIAR` y el checkbox nuevo no pertenece a esa lista, por lo que su comportamiento no
requiere cambiar ningún requisito existente)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-abm_misTicketsInterno/` (nombre
  exacto a confirmar con `obtener_estado_formulario` al aplicar), archivo
  `eventos/170421179-FORM_SCRIPTS.js` (bloque que arma `resultados` antes de
  `FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS", ...)`, aprox. líneas 290-333; y la
  función que cuenta filtros activos para `BTN_LIMPIAR`/evento `BTN_LIMPIAR_CLICK`).
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo checkbox
  `chk_modo_reducido`, `COD_TIPO_CONTROL` 2, dentro de `CONTROL_FORM_17042222`, `ORDEN` > 130);
  `compilar_y_previsualizar` después de la tanda de cambios estructurales.
- **Cambios de BD**: sin cambios de esquema — el modo reducido es puramente de presentación sobre
  datos ya recibidos del mismo webservice/procedure.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo al
  formulario.
