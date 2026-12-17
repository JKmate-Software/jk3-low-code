## 1. SP de formato

- [x] 1.1 Aplicar en DESARROLLO `db-scripts/abm_config_cuotas_periodicas/pendientes/01-proc-get-cuotas-periodicas-fmt.sql` (crea `PROC_GET_CUOTAS_PERIODICAS_FMT`; `jkmate-apply` pide el ok antes). Verificar con `SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_GET_CUOTAS_PERIODICAS_FMT'` = 1.
- [x] 1.2 Elegir en DESARROLLO un `PCOD_CONFIGURACION` real con cuotas con centavos y con cuotas pagas y pendientes. Correr `SELECT * FROM PROC_GET_CUOTAS_PERIODICAS_FMT(<cod>)` y verificar:
  - misma cantidad de filas que `PROC_GET_CUOTAS_PERIODICAS(<cod>)`;
  - `MONTO_FMT` y `TOTAL_FMT` con 2 decimales y los separadores de la moneda (`1.240,00` en PESOS ARG);
  - `*_GRAL_FMT` iguales a las sumas de `TOTAL`, `TOTAL_CANCELADO`, `TOTAL_PEND` y `TOTAL_PEND_FECHA`;
  - sin símbolo de moneda.
- [x] 1.3 Verificar que `PROC_GET_CUOTAS_PERIODICAS` sigue igual: firma de salida idéntica (`RDB$PROCEDURE_PARAMETERS`) y mismo resultado para el `<cod>` de 1.2.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_GET_CUOTAS_PERIODICAS_FMT` con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_GET_CUOTAS_PERIODICAS_FMT`, `formId: 100841022`: la tool exige un formulario; queda linkeado a `abm_config_cuotas_periodicas`, tomado para este change y que se envía junto con el webservice). Verificar con `consultar_webservice_por_nombre` y `consultar_parametros_webservice`: debe tener un solo parámetro, `PCOD_CONFIGURACION`.
- [x] 2.2 Asignarlo al reporte 1008416 con `agregar_webservice_reporte` y quitar `PROC_GET_CUOTAS_PERIODICAS` (COD_METODO_WEBSERVICE 1111651) con `quitar_webservice_reporte`. Verificar con `listar_webservices_del_reporte`: deben quedar `PROC_GET_CUOTAS_PERIODICAS_FMT` y `PROC_GET_EMPRESA_X_COD`.

## 3. Diseño del reporte

- [x] 3.1 Guardar el JSON actual del reporte (`obtener_json_reporte` 1008416) en `db-scripts/abm_config_cuotas_periodicas/rollback/ReporteConfigCuotasPeriodicas-rollback.json`. Verificar que el archivo existe y parsea como JSON.
- [x] 3.2 Con `modificar_json_reporte`, renombrar el dataset a `PROC_GET_CUOTAS_PERIODICAS_FMT` (`Name`, `Alias`, `NameInSource` y `DataSourceName` de la banda), reemplazar todas las expresiones `{PROC_GET_CUOTAS_PERIODICAS.*}` y agregar al Dictionary las columnas `*_FMT` y `*_GRAL_FMT`. Verificar con `obtener_json_reporte`: 0 ocurrencias de `PROC_GET_CUOTAS_PERIODICAS.` y de `"PROC_GET_CUOTAS_PERIODICAS"`.
- [x] 3.3 Importes de fila: `Text5` → `{…MONTO_FMT}`, `Text42` → `{…PUNITORIO_FMT}`, `Text50` → `{…DESCUENTO_FMT}` y `Text41` → `{…TOTAL_FMT}`, sin `TextFormat` y con `HorAlignment: Right`. Verificar en el JSON que ninguno tiene `StiNumberFormatService`.
- [x] 3.4 Pie: `Text70` → `{…TOTAL_GRAL_FMT}`, `Text34` → `{…TOTAL_CANCELADO_GRAL_FMT}`, `Text40` → `{…TOTAL_PEND_GRAL_FMT}` y `Text43` → `{…TOTAL_PEND_FECHA_GRAL_FMT}`, sin `Sum()` ni `TextFormat`. Verificar en el JSON que no queda ningún `Sum(` sobre el dataset.
- [x] 3.5 Ensanchar las columnas de importes de fila (Monto, Punitorio, Descuento y Total), junto con sus encabezados (`Text3`, `Text32`, `Text48` y `Text31`), tomando el espacio de columnas de texto, para que entre `99,999.99` en font 6. Verificar con `capturar_vista_previa_reporte` (`PCOD_CONFIGURACION` de 1.2) que ningún importe se corta y que las columnas no se superponen.

## 4. Tepic

- [x] 4.1 Comparar `REPORTES_WEB.REPORTE` de 1008416 en tepic-test (última `COD_MODIFICACION`) con el JSON de 3.1, por `firebird-clientes` y en solo lectura. Si difiere en algo más que el formato, anotar las diferencias en este change y ajustar el diseño sobre la copia de Tepic antes de instalar.
- [x] 4.2 Dejar las instrucciones de instalación en Tepic en `docs/tickets/2026-12-17-75737-instalacion-tepic.md`:
  - el script de 1.1, que se aplica a mano en tepic-test y después en producción;
  - el webservice;
  - el reporte por la central / VCS.

  Verificar con el desarrollador que la instalación se hizo.
- [x] 4.3 En tepic-test, abrir `abm/abm_config_cuotas_periodicas` con la configuración 25551 (ROMERO CHAVEZ GEORGINA EDITH) y el botón `CONTROL_FORM_111749659`. Verificar que la cuota 18 pago 15 muestra `108.16`, que los importes con miles salen como `1,240.00` y que los totales del pie tienen centavos.

## Testing automatizado (Playwright)

- `abm_config_cuotas_periodicas` (100841022) ya está en `playwright/formularios.json`: lo cubre el smoke genérico y no hace falta escribir un spec. Correr `npm test -- -g "abm_config_cuotas_periodicas"`. El smoke no abre el PDF: no valida el formato.

## Verificación manual

- El formato del PDF (decimales, separadores, anchos) es visual y no lo cubre el smoke. Verificarlo en la vista previa de 3.5 y en Tepic en 4.3, con captura confirmada por el desarrollador.
