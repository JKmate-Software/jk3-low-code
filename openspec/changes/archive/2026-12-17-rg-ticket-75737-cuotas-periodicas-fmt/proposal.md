**Tarea JKmate:** #7318 -- Formatear importes del estado de cuenta de mantenimiento según la moneda (ReporteConfigCuotasPeriodicas)
**Ticket JKmate:** #75737 -- No muestra decimales en los estados de cuenta de mantenimiento

## Why

El estado de cuenta de mantenimiento (reporte Stimulsoft `ReporteConfigCuotasPeriodicas`, COD 1008416)
redondea los importes a enteros: una cuota de 108.16 sale como 108, aunque Imputación y Facturación
muestra los centavos. Pasa en Desarrollo Urbano de Tepic (moneda MXN, con centavos). El reporte tiene un
formato numérico fijo de 0 decimales con separador decimal `,`, que no respeta la moneda de la base.

## What Changes

- SP nuevo `PROC_GET_CUOTAS_PERIODICAS_FMT`. Envuelve a `PROC_GET_CUOTAS_PERIODICAS`, que no se
  modifica, y devuelve sus mismas columnas más:
  - los importes ya formateados (`*_FMT`), con los decimales y separadores de la moneda de la
    configuración de la cuota periódica (`CONFIG_CUOTAS_PERIODICAS.COD_MONEDA`, sin símbolo), vía
    `FORMATO_IMPORTES_CON_SEP`;
  - los totales del pie ya calculados y formateados (`*_GRAL_FMT`), repetidos en cada fila.
- Webservice nuevo `PROC_GET_CUOTAS_PERIODICAS_FMT`. Reemplaza a `PROC_GET_CUOTAS_PERIODICAS` como
  dataset del reporte. El webservice anterior se desvincula del reporte, pero no se borra: lo usan
  otros formularios.
- Rediseño de `ReporteConfigCuotasPeriodicas`:
  - las referencias del dataset apuntan al nuevo;
  - Monto, Punitorio, Descuento y Total salen de las columnas `*_FMT`, sin `TextFormat` numérico;
  - los totales del pie salen de `*_GRAL_FMT` en lugar de `Sum()`;
  - se ajustan los anchos para que entren importes con centavos.
- Sin cambios en los parámetros de entrada del reporte (`PCOD_CONFIGURACION`, `COD_EMPRESA_ENTRADA`)
  ni en los formularios que lo abren.

## Capabilities

### New Capabilities
- `abm_config_cuotas_periodicas/estado-cuenta-mantenimiento`: estado de cuenta de una configuración
  de cuotas periódicas (mantenimiento) con los importes en el formato de su moneda.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**:
  - Reporte `ReporteConfigCuotasPeriodicas` (COD_REPORTE_WEB 1008416): JSON Stimulsoft y webservices
    asignados.
  - En Tepic lo abre el botón `CONTROL_FORM_111749659` de `abm/abm_config_cuotas_periodicas` (proceso
    100841022). En DESARROLLO ese formulario no llama al reporte. No se modifica ningún formulario.
- **Tools MCP**:
  - `crear_webservice_desde_procedure` (webservice nuevo).
  - `agregar_webservice_reporte` y `quitar_webservice_reporte` (dataset del reporte).
  - `obtener_json_reporte` y `modificar_json_reporte` (diseño).
  - `capturar_vista_previa_reporte` (verificación).
- **BD**: SP nuevo `PROC_GET_CUOTAS_PERIODICAS_FMT`, en
  `db-scripts/abm_config_cuotas_periodicas/pendientes/01-proc-get-cuotas-periodicas-fmt.sql`. Sin
  cambios de esquema. `PROC_GET_CUOTAS_PERIODICAS` y `FORMATO_IMPORTES_CON_SEP` no se modifican.
- **Dependencias nuevas**: ninguna en `dependencias.json`, porque el webservice se asigna al reporte,
  no a un formulario.
- **Consumidores del reporte modificado** (`JKMT_DONDE_SE_USA`, riesgo **MEDIO**: cambia la lógica
  interna, misma firma de entrada):
  - en DESARROLLO: `abm/ver_grupo_afiliados`, `abm/ConsultaMostradorServiciosSociales`,
    `abm/consultageneralcliente`, `abm/ficha_visaciones` y `abm/infoparcelas`;
  - en tepic-test: además `abm/abm_config_cuotas_periodicas`.

  Todos van a ver los importes con los decimales y separadores de la moneda de su base: en DESARROLLO,
  `1.240,00` en lugar de `1,240`. Futuro y Odontos, que en la grilla de Cuotas Periódicas fuerzan 0
  decimales por precompilador, quedan fuera de alcance por decisión del desarrollador.
- **Instalación en Tepic**: hay que instalar el SP, el webservice y el reporte. Antes, comparar la
  copia del reporte en Tepic con la de DESARROLLO. En Tepic, `PROC_GET_CUOTAS_PERIODICAS` devuelve
  además `COD_PROPUESTA` y `COD_VENDEDOR`: el SP nuevo solo lee las columnas comunes a las dos bases.
