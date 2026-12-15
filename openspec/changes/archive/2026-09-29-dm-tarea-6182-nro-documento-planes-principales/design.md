## Context

- `PLANES_PRINCIPALES` no es una grilla JK3: es un HTMLBOX (`COD_TIPO_CONTROL` 29, `COD_PROCESO_SISTEMA_CONTROL` 100841693) cuyo `TEXTO` contiene una `<table id="tabla_planes_principales">` con `<thead>` fijo y `<tbody>` vacío. `FORM_SCRIPTS` -> `generarDatosContrato()` llena las filas con `$(...).append('<tr>...')`.
- Camino activo: `FORM_ONLOAD` -> `generarDatosContrato(CodConfiguracion)` -> `ws_crm_mostrat_planes_contrato_tmp` (`SELECT * FROM PROC_PLANES_CONTRATO_VENTASSTMP(@COD_CONFIGURACION, @PRINCIPALES, @ADICIONALES_GRP, @ADICIONALES_IND)`), con `PRINCIPALES: 1`.
- Hay dos variantes de fila en `generarDatosContrato()`: `PRJ_COL_JDPAZ` (agrega `LOCALIDAD_PRESTACION`; `inicializarFormJardines()` muestra `#col_ciudad_prestacion` y renombra `#col_importe`/`#col_fecha_habilit`) y el resto.
- `generarDatosContratoJardines()` usa `ws_crm_mostrat_planes_contrato_ss` (`PROC_PLANES_CONTRATO_VENTASS`, que ya devuelve `NRO_DOCUMENTO`). No se invoca desde ningún lado.
- `PRE_CONFIG_CLIENTE.TIPO_DOCUMENTO` es `VARCHAR(20)` y `NRO_DOCUMENTO` es `VARCHAR(35)`.

## Goals / Non-Goals

**Goals:**
- Sumar el dato al SP de forma aditiva, sin tocar lo que ya reciben sus consumidores.
- Mantener alineados encabezados y celdas en las dos variantes (JDPAZ y resto).

**Non-Goals:**
- Mostrar el documento en las tablas de adicionales grupales o individuales.
- Cambiar `PROC_PLANES_CONTRATO_VENTASS` o los reportes consumidores.
- Refactorizar la construcción de filas (concatenación de strings) a plantillas.
- Limpiar las copias de `CONFIG_CLIENTE_SERV_ADIC_TEMP` o corregir los SPs que las insertan.
- Cambiar lo que `PROC_PLANES_CONTRATO_VENTASSTMP` devuelve a los reportes (más allá de `NRO_DOCUMENTO`).
- Corregir `PROC_GET_BENEFICIARIOS`.

## Decisions

1. **Extender `PROC_PLANES_CONTRATO_VENTASSTMP` en vez de crear un SP/webservice nuevo.**
   Alternativa descartada: un SP aparte con los documentos, cruzado en JS por `COD_CLIENTE`/`ORDEN`. Sumaría otra llamada, más código de cruce y un objeto más para mantener. Agregar un campo de resultado al final es riesgo BAJO: todos los consumidores usan `SELECT *` y leen por nombre.
2. **`NRO_DOCUMENTO VARCHAR(60)`, al final del `RETURNS`.**
   El máximo posible es 20 + 1 + 35 = 56 caracteres, así que `VARCHAR(50)` podía truncar o dar error de conversión. Se usa el mismo nombre que en `PROC_PLANES_CONTRATO_VENTASS` para que el JS de ambos caminos lea el mismo campo.
3. **Formato: `IIF(COALESCE(CL.TIPO_DOCUMENTO, '') <> '', CL.TIPO_DOCUMENTO || ' ', '') || CL.NRO_DOCUMENTO`.**
   Es el mismo criterio que el SP hermano, pero con `COALESCE` explícito para que un tipo nulo no dependa de la evaluación de `NULL <> ''`. Si `NRO_DOCUMENTO` es nulo, el resultado es `NULL`, y el JS lo muestra vacío.
4. **Reseteo a `NULL` en los bloques de adicionales.**
   Ninguno de los dos `SELECT ... INTO` de adicionales asigna `NRO_DOCUMENTO`, así que se agrega `NRO_DOCUMENTO = NULL;` junto al reseteo existente de `COD_CLIENTE`/`CLIENTE`/... después del bloque de principales. Así no arrastra el valor del último integrante.
5. **Encabezado con `id="col_nro_documento"`,** siguiendo el patrón de las otras columnas con id (`col_importe`, `col_fecha_habilit`), por si una variante futura necesita renombrarlo o ocultarlo.
6. **JS:** celda `'<td>' + (resultados[i].NRO_DOCUMENTO ?? "") + '</td>'`, insertada entre `DESCRIPCION` e `IMPORTE` en ambas variantes. Si el runtime JK3 no soporta `??`, usar `resultados[i].NRO_DOCUMENTO == null ? "" : resultados[i].NRO_DOCUMENTO`, que es el patrón ya usado en el archivo para `HABILITACION`; conviene usar este directamente por consistencia. `generarDatosContratoJardines()` recibe la misma celda (su SP ya devuelve el campo), para que la tabla quede coherente si se reactiva.

7. **SP nuevo para la tabla de adicionales individuales, en vez de deduplicar el SP compartido.**
   La primera versión agregaba un `NOT EXISTS` al bloque `ADICIONALES_IND` de `PROC_PLANES_CONTRATO_VENTASSTMP` y se quedaba con el menor `ORDEN_DET_CFG`. Se revierte por dos motivos:
   - ocultaba contrataciones reales: en 642731 las dos filas del plan 46 tienen beneficiarios distintos;
   - cambiaba los reportes, y el requisito es no tocarlos.

   `PROC_LIST_ADIC_IND_CONTRATO_TMP(COD_CONFIGURACION)` devuelve una fila por `(ORDEN, COD_PLAN_SERVICIO_SOCIAL)` con `ORDEN`, `COD_CLIENTE`, `CLIENTE`, `COD_PLAN_SERVICIO_SOCIAL`, `DESCRIPCION`, `IMPORTE` (suma), `HABILITACION` (mínima), `NUEVO` (máximo, con la misma expresión que el SP compartido) y `CANT_BENEFICIARIOS`. Una fila cuenta si:
   `NOT EXISTS (fila activa del mismo COD_CONFIGURACION + ORDEN + COD_PLAN_SERVICIO_SOCIAL con ORDEN_DET_CFG menor)`
   `OR EXISTS (SELECT 1 FROM CONFIG_CUOTA_PER_BENEF_TEMP B WHERE B.COD_CONFIGURACION = C.COD_CONFIGURACION AND B.ORDEN_CONFCUOPERCLI = C.ORDEN AND B.ORDEN_CONFCLISERVADIC = C.ORDEN_DET_CFG)`.
   Alternativas descartadas:
   - Mantener la deduplicación en el SP compartido: rompe "no tocar reportes".
   - Sumar todas las filas: las copias sin beneficiario a veces repiten el importe (642721: 38000 + 38000) y lo inflarían.
   - Agrupar solo en JS: habría que devolver `ORDEN_DET_CFG` y la marca de beneficiario desde el SP compartido, y eso vuelve a tocar su firma.
8. **Beneficiarios con `PROC_LIST_BENEF_ADIC_IND_TMP(COD_CONFIGURACION, ORDEN, COD_PLAN_SERVICIO_SOCIAL)`.**
   Devuelve `NOMBRE`, `DOCUMENTO` (`TIPO_DOCUMENTO || ' ' || NRO_DOCUMENTO`, mismo criterio que la decisión 3), `CATEGORIA` (`CAT_AFILIADO.DESCRIPCION` por `COD_CAT_AFILADO`) y `MONTO_ASEGURADO`, de `CONFIG_CUOTA_PER_BENEF_TEMP` cruzada con las filas activas de `CONFIG_CLIENTE_SERV_ADIC_TEMP` de ese integrante y plan. El join usa las tres columnas: `ORDEN_DET_CFG` se repite entre integrantes de un mismo contrato (651661 tiene 5 filas con `ORDEN_DET_CFG = 1`). `PROC_GET_BENEFICIARIOS` no sirve: su `SUSPEND` quedó dentro del `ELSE IF`, así que nunca devuelve beneficiarios de adicionales, y cruza sin `ORDEN`.
9. **Modal con controles JK3:** `MODAL` (tipo 33) `MODAL_BENEFICIARIOS` en la raíz del formulario, y adentro `SELGRID` (tipo 20) `GRD_BENEFICIARIOS` `col-md-12`, con columnas `NOMBRE`, `DOCUMENTO`, `CATEGORIA` y `MONTO_ASEGURADO`. `verBeneficiarios(orden, codPlan)` llama al webservice, llena la grilla con `FuncionesGrillas.llenarGrilla` y abre la modal con `$("#MODAL_BENEFICIARIOS").modal("show")`. La selección se oculta con `FuncionesGrillas.ocultarSeleccion`, igual que en la grilla `DOCUMENTOS`. El botón sigue el patrón de `btnVerDocumentos` (`onclick` con parámetros).
10. **Naming y contrato de los SPs nuevos:** `PROC_LIST_` por ser listados (`firebird-conventions`); `PROC_LIST_ADIC_IND_CONTRATO_TMP` tiene 31 caracteres, el máximo. Webservices con el mismo nombre del SP, creados con `crear_webservice_desde_procedure` (`jk3-javascript-conventions`). Son datasets de solo lectura: se sigue el patrón de los SPs de dataset que ya usa este formulario, sin el contrato `RESULTADO`/`MENSAJE_ERROR`, que en el ecosistema está pensado para altas, bajas y validaciones.

## Risks / Trade-offs

- [Un consumidor lee los campos del SP por posición] -> El campo va al final, así que las posiciones existentes no cambian. Verificar igual con un reporte representativo (`crm_reporte_contrato_tmp`) después de aplicar el script.
- [El `ALTER` del SP compartido impacta a todos los clientes de la instancia al aplicarse] -> Es un cambio aditivo. Se aplica primero en DESARROLLO y se valida antes de propagarlo.
- [La regla de "fila que cuenta" se validó con pocos datos: en DESARROLLO hay solo 5 beneficiarios cargados] -> Validar en otro entorno con más beneficiarios, usando la consulta de ejemplos de prueba, antes de darla por buena.
- [Una copia sin beneficiario podría ser en realidad una contratación sin beneficiario cargado todavía] -> No se puede distinguir con los datos. Se asume copia porque no tiene `COD_GRUPO_PLAN`/`COD_PRODUCTO`; si aparece un contraejemplo, se revisa la regla.
- [Entre la deduplicación y su reversión, los reportes mostraron una fila por integrante y plan] -> Fue el mismo día en DESARROLLO. El script de reversión restaura el bloque original; se verifica con 642721 (vuelven las dos filas).
- [El documento queda en blanco si `PRE_CONFIG_CLIENTE` no lo tiene cargado para agregados CRM] -> Es el comportamiento esperado (celda vacía). No se busca el dato en `CLIENTES`.

## Migration Plan

Orden en otros entornos: aplicar solo el script de `NRO_DOCUMENTO` y el de los SPs nuevos (el de deduplicación y su reversión se anulan entre sí y no hace falta llevarlos). Después, crear los webservices, los controles y el JS.


1. Aplicar el `ALTER PROCEDURE` desde `db-scripts/visualizacion_datos_contratos_ss2/pendientes/`, con confirmación del desarrollador.
2. Aplicar los cambios del HTMLBOX y del JS, y compilar.
3. Rollback: reaplicar el DDL anterior del SP (se guarda como comentario en el mismo script) y revertir el `TEXTO` del HTMLBOX y el JS. Hacerlo al revés (primero el formulario, después el SP) evita que el JS lea un campo inexistente, aunque en ese caso solo mostraría celdas vacías.
