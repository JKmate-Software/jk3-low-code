## Context

La motivación está en proposal.md (Why). El reporte Delphi (`workspace/Orden de Servicio al Prestador/ReporteOrdenServicioColombia.pas/.dfm`)
arma el contenido en memoria con tres datasets encadenados por fila principal. En JK3 todo ese contenido tiene que
salir de un único SP plano, porque Stimulsoft lo consume como dataset de webservice.

Firmas verificadas en DESARROLLO (Firebird 3.0.11):
- `LIST_SERV_SEPELIO_PRESTADOR_ART(COD_COMPROBANTE_PROVEEDOR)` devuelve `COD_SERVICIO_SEPELIO`, `DETALLE_SERVICIO`,
  `PRECIO_COSTO`, `CONVENIO_ARTICULO` y otras columnas.
- `PROC_GET_DATOS_SERVICIO_CALLE(COD_SERVICIO_SEPELIO)` devuelve `CODIGO`, `FECHA_SERVICIO`, `TIPO_SERVICIO`, `VENDEDOR`,
  `USUARIO_FINALIZO_SERV`, `DOMICILIO_SALA`, `LOCALIDAD_MISA`, `LOCALIDAD_CEMENTERIO` y otras columnas.
- `PROC_GET_EXTINTOS_SERV_SEPELIO(COD_SERVICIO_SEPELIO)` devuelve `NOMBRE_COMPLETO`, `FECHA_FALLECIMIENTO` y
  `NRO_DOCUMENTO`.
- Molde `CR_OrdenDeCompra` (11112131): datasets `PROC_GET_EMPRESA_REPORT` (111121067) y `PROC_GETDATOS_COMP_PROV`.

## Goals / Non-Goals

**Goals:**
- SP de solo lectura, set-based en lo posible, con un único contrato de salida estable para Stimulsoft.

**Non-Goals:**
- Ningún formulario invoca todavía el reporte. Integrarlo a un formulario y armar `TABLA_TEMPORAL_FILTRO` queda fuera
  del change.
- No se modifica ninguno de los tres SP reutilizados.

## Decisions

1. **Nombre `PROC_REP_ORD_SERV_PRESTADOR_CO` (30 caracteres).** El nombre de la tarea tiene 32 y supera el límite de 31
   de Firebird 3. El desarrollador eligió esta variante. El prefijo `PROC_REP_` sigue el de los SP de reporte existentes
   (`PROC_REP_FACTURACION_DETALLE`, etc.).
2. **Parámetros `COD_COMPROBANTE_PROVEEDOR` y `FILTRO` sin prefijo `P_`.** Es un desvío consciente de
   firebird-conventions: la tarea fija esos nombres como contrato del webservice, y los parámetros del webservice se
   registran con el nombre exacto del SP. Como Firebird no admite un parámetro de salida con el mismo nombre que uno de
   entrada, la columna de salida con el código de la orden se llama `COD_COMP_PROV` (decisión del desarrollador en apply).
3. **Sin contrato `RESULTADO`/`MENSAJE_ERROR`.** Es un SP de reporte que devuelve filas a Stimulsoft, igual que los
   `PROC_REP_*` existentes. No hay operación con éxito o error que informar, y una fila de error ensuciaría el dataset.
4. **Ambos parámetros nulos devuelven cero filas.** En Delphi, sin ningún filtro la query no tenía `WHERE` y traía todas
   las órdenes. Se descarta ese comportamiento por riesgo de rendimiento y porque no tiene uso real.
5. **No hay `JOIN` a `DET_COMPROBANTES_PROVEEDORES`.** El Delphi lo usaba con `DISTINCT` sin leer ninguna columna, y su
   único efecto era excluir órdenes sin detalle. Se elimina para que el `JOIN` no multiplique filas.
6. **Estructura del SP.** Hay un `FOR SELECT` externo sobre `COMPROBANTES_PROVEEDORES PC` con `JOIN PROVEEDORES` y
   `JOIN TIPOS_COMPROBANTES`, más el `JOIN TABLA_TEMPORAL_FILTRO` cuando `FILTRO` no es nulo. El filtro se puede resolver
   con dos `FOR SELECT` o con una condición `(:FILTRO IS NULL AND PC.COD_COMPROBANTE_PROVEEDOR = :COD...) OR EXISTS(...)`;
   se prefiere `EXISTS` sobre `TABLA_TEMPORAL_FILTRO` para no duplicar el bloque. En apply se resolvió con una tabla
   derivada (`SELECT :COD_COMPROBANTE_PROVEEDOR FROM RDB$DATABASE WHERE :FILTRO IS NULL UNION SELECT CLAVE_UNICA FROM
   TABLA_TEMPORAL_FILTRO WHERE FILTRO = :FILTRO`) que hace de driver del `JOIN` a `COMPROBANTES_PROVEEDORES`. Tampoco
   duplica el bloque y, a diferencia del `OR ... EXISTS`, permite usar la PK y no recorrer toda la tabla. El `UNION`
   deduplica las claves repetidas del filtro. Para cada orden:
   - Se calcula `TOTAL = COALESCE(SUM(PRECIO_COSTO), 0)` sobre `LIST_SERV_SEPELIO_PRESTADOR_ART`.
   - Se toman `COD_SERVICIO_SEPELIO` y `CONVENIO_ARTICULO` del primer artículo (`SELECT FIRST 1`).
   - Con ese servicio se leen `SELECT FIRST 1` de `PROC_GET_DATOS_SERVICIO_CALLE` y de `PROC_GET_EXTINTOS_SERV_SEPELIO`.
   - Un `FOR SELECT` interno recorre los artículos con un contador: en los impares carga `DETALLE_IZQ`; en los pares
     carga `DETALLE_DER` y hace `SUSPEND`. Al terminar, si quedó un impar pendiente o no hubo artículos, hace un `SUSPEND`
     final (con `ORDEN_PAR` = 1 y detalle nulo en el caso sin artículos).
   - Antes de cada orden se resetean las variables, para que no arrastren valores de la orden anterior.
7. **`CONVENIO_ARTICULO` del primer artículo.** En Delphi, `Txt_Prestador` quedaba posicionado en el último artículo
   después del `repeat`. Se toma el primero, coherente con `COD_SERVICIO_SEPELIO`. En una orden todos los artículos son
   del mismo prestador, así que no hay diferencia visible.
8. **Tipos de salida.** `FECHA_SERVICIO` va como `CAST(... AS DATE)` y `TOTAL` como `DECIMAL(18,3)` (firebird-conventions).
   El resto de las columnas copian tipo y longitud de las columnas fuente; en apply se verifican con `extract_ddl`.
9. **Webservice y reporte en el IDE.** `crear_webservice_desde_procedure` exige un `formId` y no hay formulario. Por
   eso el desarrollador crea a mano el webservice (mismo nombre que el SP, según jk3-javascript-conventions) y el Reporte
   Web (clonado de 11112131). Si los datasets no quedan asignados, se completan con `agregar_webservice_reporte`.
10. **Diseño Stimulsoft.** Lleva:
    - Un `GroupHeaderBand` por `COD_COMP_PROV` con `NewPageBefore`, que contiene la cabecera de servicio,
      fallecido y entidad.
    - Un `DataBand` con dos textos (`DETALLE_IZQ`, `DETALLE_DER`).
    - Un `GroupFooterBand` con `PrintAtBottom` para el pie: Nro. Orden Proveedor, Funcionario Autoriza, Valor
      Autorizado, texto legal y "Fm-Cs-0.1 Ver.2". Reemplaza al `rbPageFooter` de Delphi.

    La cultura del reporte es es-CO. El formato de fecha es `{Format("{0:d MMMM yyyy}", FECHA_SERVICIO)}` y el de total
    usa 2 decimales con coma.

## Risks / Trade-offs

- [DESARROLLO no tiene órdenes con artículos de sepelio] → La verificación del SP con datos reales necesita un caso
  cargado o una base con datos de Colombia. Las órdenes de los criterios de aceptación (O-0001-00036620/36644) se
  buscan primero ahí. Si no aparecen, se le pide al desarrollador la base o el caso; no se insertan datos por cuenta propia.
- [Orden de artículos] → `LIST_SERV_SEPELIO_PRESTADOR_ART` no garantiza `ORDER BY`, y la columna en la que cae cada
  artículo depende de ese orden. Se respeta el orden del SP fuente, igual que Delphi. Si el PDF no coincide, se revisa
  ese SP sin modificarlo dentro de este change.
- [`COD_EMPRESA` para `PROC_GET_EMPRESA_REPORT` en lotes multiempresa] → Se replica el mecanismo del molde 11112131.
  Si el molde lo recibe como parámetro único, un lote con varias empresas mostraría un solo logo, lo que es aceptable
  porque un lote de órdenes de prestador es de una sola empresa.
- [Texto legal fijo en el diseño] → Está atado a Jardines de Paz, igual que en Delphi, que también lo tenía fijo.

## Open Questions

- Cómo inyecta el molde 11112131 el parámetro `COD_EMPRESA_ENTRADA` de `PROC_GET_EMPRESA_REPORT`. Se resuelve al
  revisar el JSON del reporte y no cambia ni el SP ni las tareas.
