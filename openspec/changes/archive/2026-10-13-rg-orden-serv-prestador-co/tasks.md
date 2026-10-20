## 1. Stored procedure

- [x] 1.1 Relevar con `extract_ddl` el tipo y la longitud de las columnas fuente: `DETALLE_SERVICIO`, `PRECIO_COSTO`,
      `CONVENIO_ARTICULO`, `CODIGO`, `TIPO_SERVICIO`, `VENDEDOR`, `USUARIO_FINALIZO_SERV`, `DOMICILIO_SALA`,
      `LOCALIDAD_MISA`, `LOCALIDAD_CEMENTERIO`, `NOMBRE_COMPLETO`, `NRO_DOCUMENTO`, `FECHA_FALLECIMIENTO`, más las de
      `COMPROBANTES_PROVEEDORES`, `PROVEEDORES` y `TIPOS_COMPROBANTES`. Verificar: hay una tabla de tipos anotada para
      declarar los `RETURNS`.
- [x] 1.2 Escribir el script `CREATE PROCEDURE PROC_REP_ORD_SERV_PRESTADOR_CO` en
      `db-scripts/orden_serv_prestador_co/pendientes/PROC_REP_ORD_SERV_PRESTADOR_CO.sql`, siguiendo design.md
      (Decisiones 1-8): encabezado Nombre/Descripción/Última modificación, filtro por comprobante o por
      `TABLA_TEMPORAL_FILTRO`, pares izquierda/derecha, `TOTAL` y fila única sin artículos. Verificar: el archivo existe
      y ningún identificador supera los 31 caracteres. **No ejecutarlo**: la ejecución queda sujeta a la confirmación
      explícita del desarrollador (flujo de `db-scripts/README.md`).
- [x] 1.3 Una vez aplicado el script con confirmación, validar con `query_database` (solo `SELECT`):
      - La firma en `RDB$PROCEDURE_PARAMETERS`.
      - `SELECT * FROM PROC_REP_ORD_SERV_PRESTADOR_CO(<cod O-0001-00036620>, NULL)`: `TOTAL` = 2461000 y artículos
        alternados como en el PDF 01209583.
      - O-0001-00036644: `TOTAL` = 3790000 y `USUARIO_FINALIZO_SERV` nulo sin error.
      - Una orden sin artículos devuelve una fila con `TOTAL` = 0.
      - Ambos parámetros nulos devuelven cero filas.

      Si DESARROLLO no tiene esas órdenes, pedirle al desarrollador el caso o la base con datos de Colombia.

      Resultado (07/10/2026): en DESARROLLO se verificaron la firma, la orden sin artículos y ambos nulos. Las órdenes
      36620/36644 y el `FILTRO` los validó el desarrollador en la base de Colombia. Allí `PROC_GET_DATOS_SERVICIO_CALLE`
      devuelve `LOCALIDAD_CEMENTERIO` (no `LOCALIDAD_CEEMENTERIO` como el .dfm). Script movido a
      `aplicados/20261007-PROC_REP_ORD_SERV_PRESTADOR_CO.sql`.

## 2. Webservice

- [x] 2.1 El desarrollador da de alta a mano, en el IDE JK3, el webservice `PROC_REP_ORD_SERV_PRESTADOR_CO` (mismo
      nombre que el SP, sin formulario). Verificar con `consultar_webservice_por_nombre` que existe, que tiene los
      parámetros `COD_COMPROBANTE_PROVEEDOR` y `FILTRO`, y anotar su `COD_METODO_WEBSERVICE`. Resultado: `COD_METODO_WEBSERVICE` = 111741940.

## 3. Reporte Web Stimulsoft

- [x] 3.1 El desarrollador crea el Reporte Web en el IDE clonando `CR_OrdenDeCompra` (11112131) y lo diseña según el
      spec y design.md (Decisión 10). Verificar con `consultar_reporte_por_nombre` que existe y anotar su
      `COD_REPORTE_WEB`.
- [x] 3.2 Verificar con `listar_webservices_del_reporte` que los datasets son `PROC_GET_EMPRESA_REPORT` (111121067) y
      `PROC_REP_ORD_SERV_PRESTADOR_CO`. Si falta alguno, asignarlo con `agregar_webservice_reporte`. Si sobra
      `PROC_GETDATOS_COMP_PROV`, heredado del molde, quitarlo con `quitar_webservice_reporte`, previa confirmación del
      desarrollador.
      Resultado: el desarrollador quitó `PROC_GET_EMPRESA_REPORT`. El logo y la razón social salen de `INFO_EMPRESA`
      (empresa de la sesión), lo que resuelve la Open Question de `COD_EMPRESA_ENTRADA`.
- [x] 3.3 Revisar el JSON del reporte que entrega el desarrollador (archivo `.json` o `obtener_json_reporte`). Hay que
      chequear:
      - Agrupación por `COD_COMP_PROV` con `NewPageBefore`.
      - Data band con `DETALLE_IZQ`/`DETALLE_DER`.
      - Pie con `PrintAtBottom`.
      - Todos los campos del contrato bien referenciados, incluido `LOCALIDAD_CEMENTERIO` con una sola E.
      - Cultura es-CO, formato de fecha "d MMMM yyyy" y total con coma decimal y 2 decimales.
      - Rótulos, texto legal, línea "BOGOTA - POPAYAN…" y "Fm-Cs-0.1 Ver.2" iguales al PDF.
      - Cómo se resuelve `COD_EMPRESA_ENTRADA` (Open Question de design.md).

      Entregable: una lista de diferencias o un OK.
      Resultado: se entregaron dos rondas de diferencias; el desarrollador aplicó las correcciones y confirmó el JSON final.

## 4. Verificación

- [x] 4.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de
      `playwright/formularios.json`, y el reporte no tiene un formulario que lo invoque.
- [x] 4.2 Verificación manual: previsualizar el reporte (`abrir_vista_previa_reporte`/`capturar_vista_previa_reporte`)
      para las órdenes O-0001-00036620 y O-0001-00036644 y compararlo contra `Orden 01209583.PDF` y
      `Orden 01209599.PDF`: datos, columnas de artículos, Valor Autorizado, fecha en castellano y pie. Probar también un
      `FILTRO` con dos órdenes (una por página). El desarrollador confirma con captura. Resultado: confirmado por el desarrollador.
