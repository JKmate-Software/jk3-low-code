**Tarea JKmate:** #6199 -- Alta masiva de inicio de mantenimiento de criptas con primer cargo proporcional (TK 69365)
**Ticket JKmate:** #69365

## Why

En Tepic, el mantenimiento de una cripta construida se da de alta hoy desde "Alta cuotas periodicas
mantenimiento" (`abm/alta_cuotas_periodicas_mant`), de a un contrato por vez. El importe del primer
cargo se calcula por fuera y se tipea a mano, y nada impide darle dos veces el mantenimiento a la
misma cripta. Cuando una obra termina con muchas criptas a la vez, la carga es lenta y propensa a
errores.

El año de mantenimiento que se cobra es calendario, pero la configuración de cuota periódica vence en
el aniversario de su `FECHA_INICIO`. Por eso la configuración tiene que arrancar el 01/01 del año
siguiente, y la parte del año en curso tiene que ir como un primer cargo proporcional.

## What Changes

- Formulario nuevo `abm/mantenimiento_criptas` (proceso 111741704, ya creado por el desarrollador y
  vacío). En este change se arma completo: sus controles, sus eventos y sus dependencias.
  - Filtros: manzana (`PARCELA.COD_MANZANA`), ubicación desde/hasta (`PARCELA.UBICACION_LETRA` +
    `UBICACION_NUMERO`) y fecha de construcción desde/hasta (`COSTOS_PARCELAS.FECHA_DESDE`).
  - Cabecera de la tanda: plantilla de cuota periódica (la elige el operador), fecha de inicio (se
    normaliza al día 1 del mes) y casilla "Iniciar el año siguiente".
  - Grilla con selección múltiple (todas / ninguna) de las criptas candidatas. Muestra contrato,
    cliente, ubicación, fecha de construcción, precio anual y primer cargo. El primer cargo se
    puede editar en cada línea.
  - Botón "Generar mantenimiento": manda todas las líneas seleccionadas en una sola llamada (BLOB) y
    al terminar muestra un resumen con las líneas procesadas y las excluidas, cada una con su motivo.
- Solo aparecen como candidatas las criptas que cumplen todo esto: tienen la obra finalizada
  (`COSTOS_PARCELAS.OBRA_FINALIZADA = 1`), su contrato de venta (`CONTRATOS`) está activo
  (`ESTADOS_CONTRATOS.ACTIVO = 1`) y no tienen el mantenimiento iniciado (la propuesta del contrato
  no tiene una configuración activa de la categoría). No se usan precontratos.
- Primer cargo sugerido = precio anual del artículo de mantenimiento en la lista de precios de la
  plantilla / 12 × los meses que van desde el mes de inicio (inclusive) hasta diciembre.
- La fuente del precio es la **lista de precios del artículo** (`LISTAS_PRECIOS_ARTICULOS` /
  `DET_LISTAS_PRECIOS_ARTICULOS`), no `CAT_CUOTAS_SERVICIOS.IMPORTE`: de ahí salen el primer cargo, el
  `IMPORTE` de la configuración, `CUOTAS_PERIODICAS_SERVICIOS` y `CONFIG_CUOTAS_PER_FECHAIMPORTE`. Si
  algún artículo de mantenimiento no tiene precio de lista, la cripta queda excluida con su motivo.
- La configuración se graba con `USAR_PRECIOS_CATEGORIA = 0` (las plantillas de mantenimiento tienen
  1). Así, el proceso anual también cobra el precio de lista, desde `CONFIG_CUOTAS_PER_FECHAIMPORTE`,
  y no el de `CAT_CUOTAS_SERVICIOS`.
- Solo se aceptan plantillas anuales (`PERIODO_CUOTA = 1`, `TIEMPO_PERIODO_CUOTA = 'Año'`): el combo
  ofrece solo esas y el SP rechaza cualquier otra.
- Por cada línea que se confirma:
  - se crea la configuración de cuota periódica con `FECHA_INICIO` = 01/01 del año siguiente y el
    medio de cobro vacío;
  - se crea la cuota 1 de esa misma configuración, pendiente y sin comprobante, por el primer cargo.
    Si se marcó "Iniciar el año siguiente", no se genera ninguna cuota.
- Stored procedures nuevos (dos públicos y uno privado), separados del alta individual.
  `PROC_INSERT_CONFIG_MANT` no se toca.

## Capabilities

### New Capabilities
- `mantenimiento_criptas/alta-masiva-mantenimiento-criptas`: búsqueda de las criptas construidas sin
  mantenimiento, cálculo del primer cargo proporcional y alta masiva de sus configuraciones de
  mantenimiento, con resumen de procesadas y excluidas.

### Modified Capabilities
(ninguna)

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/111741704-mantenimiento_criptas/` (`abm/mantenimiento_criptas`): hoy está vacío.
  Se agregan los controles, los eventos (`onLoad`, `SCRIPT` y los clicks de los botones) y las
  dependencias. El nombre, la categoría de proceso (1073741828) y los módulos del proceso **no se
  modifican**: quedaron así por pedido externo.
- Los duplicados 111741705, 111741706 y 111741707 no se usan. Su borrado está fuera de este change
  (hay un script aparte en `db-scripts/mantenimiento_criptas/pendientes/`, que se corre solo si el
  desarrollador lo decide).
- `abm/alta_cuotas_periodicas_mant` (111741591) y `PROC_INSERT_CONFIG_MANT`: **sin cambios**. Como
  no se modifica ningún SP, webservice, browser ni reporte existente, no hay consumidores previos
  que relevar con `JKMT_DONDE_SE_USA`.

**Tools MCP**
- `crear_control` / `agregar_columna_grilla` para la estructura, y `crear_evento_formulario` /
  `crear_evento_control` para los eventos.
- `crear_webservice_desde_procedure` para los dos SP nuevos (crea el webservice y lo linkea en la
  misma llamada).
- `compilar_y_previsualizar` al final de cada tanda de cambios.

**Cambios de BD**
- Tres SP nuevos, que se escriben en `db-scripts/mantenimiento_criptas/pendientes/` y se ejecutan
  solo con confirmación explícita del desarrollador:
  - `PRV_GET_CRIPTA_INI_MANT` (privado): la regla de candidata y el precio anual;
  - `PROC_LIST_CRIPTAS_INI_MANT`: la consulta de candidatas;
  - `PROC_INS_MANT_CRIPTAS_MASIVO`: el alta masiva, con las líneas en un BLOB.
- Sin cambios de esquema. Se escriben datos en tablas que ya existen: `CONFIG_CUOTAS_PERIODICAS`,
  `CUOTAS_PERIODICAS_SERVICIOS`, `CONFIG_CUOTAS_PER_FECHAIMPORTE`, `CUOTAS_PERIODICAS`,
  y `MENSAJES_CLIENTES`.
- Se leen, sin modificarlas: `COSTOS_PARCELAS`, `PARCELA`, `CONTRATOS_PARCELAS`, `CONTRATOS`,
  `ESTADOS_CONTRATOS`, `CONTRATOS_CLIENTES`, `PROPUESTA`,
  `PLANTILLAS_CUOTAS_PERIODICAS`, `CAT_CUOTAS_PERIODICAS`, `CAT_CUOTAS_SERVICIOS`,
  `LISTAS_PRECIOS_ARTICULOS` y `DET_LISTAS_PRECIOS_ARTICULOS`.

**Dependencias nuevas en `dependencias.json`**
- Webservices `PROC_LIST_CRIPTAS_INI_MANT` y `PROC_INS_MANT_CRIPTAS_MASIVO` (nuevos).
- El combo de plantillas reusa el origen de datos del alta actual, `PROC_GET_PLANTILLAS_CAT_CUO_MAN`,
  filtrado a plantillas anuales. Es un dataset del control: no hace falta linkear un webservice.

**Instancia**
- Destino: Tepic. DESARROLLO no tiene casos representativos: de 581 parcelas con obra finalizada,
  solo 1 tiene contrato activo. La prueba funcional se
  hace con datos de Tepic (ver `design.md`, Riesgos).
- Tepic no es accesible desde este repo (solo está el MCP `jk3-DESARROLLO`). Los datos de Tepic los
  verifica el desarrollador antes de aplicar los scripts allá (tarea 1.1).
