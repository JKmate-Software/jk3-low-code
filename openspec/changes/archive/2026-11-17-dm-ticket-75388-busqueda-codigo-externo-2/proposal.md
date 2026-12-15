**Ticket JKmate:** #75388 -- Creación de campo en consulta de mostrador MEXICO

## Why

En la Consulta Mostrador de Servicios Sociales, el personal de Plenitud México necesita ubicar un
contrato por el código con el que se identificaba en el sistema anterior. Ese código quedó migrado en
`CONFIG_CUOTAS_PERIODICAS.CODIGO_EXTERNO_2` (el `CONTRATO` de `MMECONTRATOS`, único) y en
`CONFIG_CUOTAS_PERIODICAS.CODIGO` (el `CODIGO` de `MMECONTRATOS`, que puede repetirse). Hoy el buscador
"Código Externo" (`SEARCH_COD_EXT`) no funciona: envía `ENTRADA_CODIGO_EXTERNO`, un parámetro que
`CONSULTA_CO_TITULAR_FILTRO_JK3` no tiene. Además, el campo "Código Externo" de la solapa Datos de
Certificado queda vacío porque toma `fila.CODIGO`, una columna que ese browser no devuelve.

## What Changes

- El buscador `SEARCH_COD_EXT` pasa a llamarse "Código / Cód. Externo 2" (`col-md-2` → `col-md-3`) y
  busca por valor exacto en `CODIGO_EXTERNO_2` o en `CODIGO`, respetando el check "Sólo Activo".
- Los valores de relleno (vacío, solo ceros, `NA`, `N/A`, `S/N`) se rechazan con el mensaje "Código
  no válido para búsqueda". Si no hay coincidencias, se avisa con "No se encontraron contratos con ese
  código".
- Con un solo contrato encontrado, la consulta se carga directamente, igual que al buscar por
  Solicitud. Con varios, se abre una ventana para elegir el contrato.
- En la solapa Datos de Certificado, "Código Externo" (`codigoExterno`) pasa a `col-md-6` y muestra
  `CODIGO` correctamente. Se agrega al lado "Código Externo 2" (`codigoExterno2`, `col-md-6`), que
  muestra `CODIGO_EXTERNO_2`.
- No se modifica `CONSULTA_CO_TITULAR_FILTRO_JK3`: toda la lógica nueva va en objetos nuevos.
- Textos para México (`PRJ_MEXICO`, pedido del cliente): en `FORM_SCRIPTS`, como ya se hace con RFC,
  el buscador se muestra como "Código ISSSTE / Contrato Planes", `codigoExterno` como "Código ISSSTE"
  y `codigoExterno2` como "Contrato Planes". La estructura conserva las etiquetas genéricas para el
  resto de los clientes. Las columnas del browser `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` se titulan
  "Contrato Planes" y "Código ISSSTE" para todos: un browser no admite textos por cliente desde el JS
  y esos datos son propios de México.

## Capabilities

### New Capabilities
- `consulta_mostrador_servicios_sociales/busqueda-codigo-externo`: búsqueda de contratos por
  `CODIGO` o `CODIGO_EXTERNO_2` desde la consulta mostrador y visualización de ambos códigos en la
  ficha.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/`
  (`abm/ConsultaMostradorServiciosSociales`, proceso del ticket 100139036).
  - `eventos/1000010134-111748328-SEARCH_COD_EXT_CLICKBUSCAR.js`: reescrito.
  - `eventos/1000010134-FORM_SCRIPTS.js`: función nueva `buscarPorCodigoExterno`; `llenarcampos`
    carga los dos códigos; bloque `PRJ_MEXICO` con los textos del cliente.
- **Tools MCP para el cambio estructural:**
  - `modificar_control`: `SEARCH_COD_EXT` (título y `RESPONSIVE`) y `codigoExterno` (`RESPONSIVE`).
  - `crear_control` + `mover_control`: control nuevo `codigoExterno2`.
  - `crear_webservice_desde_procedure`: los dos SPs nuevos.
  - `crear_browser` + `linkear_browser_formulario`: browser nuevo.
  - `modificar_columna_salida_browser`: títulos de las columnas `CODIGO_EXTERNO_2` y `CODIGO`.
  - `compilar_y_previsualizar`.
- **Cambios de BD (scripts en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/`):**
  - `IDX_CONFIG_CUOTAS_PERIODICASCOD.sql`: índice sobre `CONFIG_CUOTAS_PERIODICAS.CODIGO`, solo si
    no hay uno. Existe en Plenitud México pero falta en DESARROLLO.
  - `PROC_LIST_CONFIG_X_COD_EXTERNO.sql`: SP nuevo de búsqueda.
  - `PROC_GET_CODIGOS_EXT_CONFIG.sql`: SP nuevo para obtener los dos códigos de una configuración.
- **Dependencias nuevas a declarar en `dependencias.json`:**
  - webservices `PROC_LIST_CONFIG_X_COD_EXTERNO` y `PROC_GET_CODIGOS_EXT_CONFIG`;
  - browser `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO`.
- **Objetos existentes modificados:** ningún SP, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`. `CONSULTA_CO_TITULAR_FILTRO_JK3` sigue igual, así que `abm/ficha_visaciones`
  no se ve afectado.
- **Otras instalaciones:** el cambio es genérico. En las bases donde `CODIGO_EXTERNO_2` está vacío
  (p. ej. Plenitud Colombia), la búsqueda funciona solo por `CODIGO` y "Código Externo 2" queda vacío.
