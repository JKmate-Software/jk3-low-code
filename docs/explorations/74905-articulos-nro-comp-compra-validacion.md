# Validación de ticket #74905 — Artículos (bienes de uso): Nro Comp Compra no busca facturas y no se guarda

**Veredicto:** Pedido bien planteado, con la necesidad ya confirmada por el cliente. Lo pedido
literalmente (un buscador en un campo único) no alcanza: se reemplaza por la grilla de la tarea D-6396.

Re-análisis del 2026-10-26, revisado el 2026-10-28 contra el ticket, la tarea D-6396 y DESARROLLO.
La validación original (2026-10-19) se hizo en sesión y no quedó guardada.

## Pedido literal
> 1. Configurar la búsqueda de facturas/comprobantes de compra en el control Nro Comp Compra.
> 2. Incluir el comprobante seleccionado en los parámetros de grabarBienesUsoWeb (alta y modificación)
>    para que quede guardado en el bien de uso.

El ticket lo abrió el usuario del cliente el 2026-10-02 con un diagnóstico técnico propio (control sin
fuente de datos, eventos que no envían el comprobante). El historial no tiene más mensajes del
cliente: solo cambios de estado y la agenda del 2026-10-19 con Roberto.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que el buscador `nro_comp_compra` encuentre facturas de compra y que el comprobante se grabe. |
| Solución implícita | Sí: un campo con un solo comprobante por bien (`BIENES_USO.COD_COMPROBANTE_PROVEEDOR`). |
| Objetivo / necesidad | Kevin (2026-10-19): "Es más que todo para referencia de con quién se compró y términos de garantía". |
| Contexto | Un bien puede tener varias facturas: "puede haber flete, instalación o complemento". "Si es de exportación no viene por artículo, viene por concepto o detalle" (dijo *exportación*; por el contexto serían compras importadas). |
| Reglas citadas | Ninguna. El comprobante no participa de la amortización, que usa `ARTICULOS.PRECIO_COMPRA - VALOR_RESIDUAL` (análisis del #74907). |
| Apertura | "Si complica lo dejamos manual". |

Las citas coinciden con las que registra la tarea D-6396 (sección Referencias). No figuran en el
historial del ticket.

## Señales de alerta
- **Supone 1 a 1, pero es 1 a N**: un bien tiene varias facturas (equipo, flete, instalación). El
  campo único no alcanza.
- **Pide un dato sin decir para qué**: ya está resuelto. Es solo de referencia (proveedor y
  garantía), sin impacto contable.
- **El pedido es una solución técnica escrita por el cliente** (nombra tablas, eventos y el
  webservice). Describe bien el síntoma, pero la forma de grabar que propone es la del campo único.
- **Efecto colateral detectado**: `PROC_GRABAR_BIENES_DE_USO_WEB` hace UPDATE de las 33 columnas.
  Todo lo que el formulario no manda (póliza, aseguradora, comprobante, `COD_TIPO_COMPROBANTE_DEP*`,
  `COD_REGLA_DISTRIBUCION*`) queda en NULL al modificar el bien. El empleado ya lo corrigió
  `rg-articulos-bienes-uso-nif-empleado-residual` (D-6392, archivado el 2026-10-27), que deja el
  resto para D-6396.

## Verificación en el sistema (DESARROLLO, 2026-10-28)
- `CONCEPTOS_COMPRAS_BIENES_USO` tiene 0 filas: ningún formulario web la escribe.
  - PK propia `COD_CONCEPTO_COMPRA_BU`, que asigna el trigger `CRE_CONCEPTO_COMPRA_BIEN_USO`. No es
    `COD_COMPROBANTE_PROVEEDOR` + `ORDEN`, como decía la versión del 2026-10-26 (la tarea ya lo tiene
    bien).
  - Obligatorios: `COD_BIEN_USO` (FK a `BIENES_USO`), `ORDEN` y `MONTO`. Opcionales:
    `COD_COMPROBANTE_PROVEEDOR` (FK a `COMPROBANTES_PROVEEDORES`), `FECHA`, `GARANTIA_HASTA`,
    `OBSERVACIONES`, `COD_CONCEPTO_COMPRA` (FK al catálogo `CONCEPTOS_COMPRAS`) y
    `COD_ACTIVIDAD_BIEN_USO` (FK a `ACTIVIDAD_SOBRE_BIEN_USO`).
- El SP `CONCEPTOS_BIENES_FACTURADOS` (el "reporte" que cita la tarea, no es un Reporte Web) es el
  único que lee la tabla, y define cómo se usa:
  - Recorre las líneas de `DET_COMPROBANTES_PROVEEDORES` de comprobantes no anulados en un rango de
    fechas y, por cada una, busca en `CONCEPTOS_COMPRAS_BIENES_USO` por `COD_COMPROBANTE_PROVEEDOR`
    + `ORDEN`. **`ORDEN` es el renglón de la factura**, aunque no tenga FK.
  - Hace INNER JOIN con `CONCEPTOS_COMPRAS` y filtra `ASOCIA_BIEN_USO = 1`. Por eso **no lista** las
    líneas cargadas por artículo (sin concepto), las de conceptos sin el flag ni las filas sin
    factura. En DESARROLLO ninguno de los 390 conceptos tiene el flag, así que hoy no devolvería
    nada.
  - Consecuencia: una fila sin factura (respaldo manual dentro de la grilla) es posible en la tabla,
    pero queda fuera de ese SP. Si el respaldo B se usa, conviene que vaya en campos propios y no en
    filas huérfanas.
- `ACTIVIDAD_SOBRE_BIEN_USO` (3 filas): proveedor, número y comprobante, fecha, categoría y
  `CON_CARGO`. Podría ser el lugar previsto para la instalación o el complemento posterior. No se
  verificó quién la escribe, y la tarea no la menciona.
- `BIENES_USO`: 0 de 882 bienes tienen `COD_COMPROBANTE_PROVEEDOR`, así que no hay nada que migrar.
- `PROC_GRABAR_BIENES_DE_USO_WEB` hace UPDATE de todas las columnas, y el INSERT si no actualiza
  ninguna fila.
- Sin verificar:
  - La base del cliente (Inmobiliaria de Cortes, Honduras): no está registrada en `firebird-clientes`.
    Queda por ver si allí hay filas en `CONCEPTOS_COMPRAS_BIENES_USO` (las cargaría el Delphi) o
    conceptos con `ASOCIA_BIEN_USO = 1`.
  - El formulario Delphi equivalente (la nota interna del #74907 pide conseguirlo).

## Alternativas

| # | Alternativa | Resuelve | Riesgo |
|---|---|---|---|
| A | Lo pedido tal cual: buscador en `nro_comp_compra` y grabarlo en `BIENES_USO` | Solo un comprobante por bien | No cubre el flete ni la instalación, y la garantía queda sin lugar |
| B | Manual: proveedor, número de factura y garantía como texto | Referencia básica | Datos sin vínculo real con la factura ni el proveedor, que se duplican y se desactualizan |
| **C (recomendada, D-6396)** | Grilla "Comprobantes de compra" sobre `CONCEPTOS_COMPRAS_BIENES_USO`, con buscador de líneas de facturas no anuladas, monto, garantía y observaciones | Varias facturas, por artículo o por concepto, y la garantía por línea | La FK a `BIENES_USO` en el alta (la fila del bien tiene que existir antes que sus comprobantes). Cada fila tiene que apuntar a un renglón real (`COD_COMPROBANTE_PROVEEDOR` + `ORDEN`). Lo que grabe C no aparece en `CONCEPTOS_BIENES_FACTURADOS` si la línea es por artículo o el concepto no tiene `ASOCIA_BIEN_USO` |

B queda como plan de respaldo si C se complica, porque el cliente lo aceptó.

## Mensaje al cliente
No aplica: la necesidad ya está confirmada.

## Pendiente
- Dejar las respuestas de Kevin del 2026-10-19 como nota interna en el ticket, para trazabilidad
  (Roberto). Hoy solo están en la tarea D-6396.
- Interno, antes de proponer D-6396:
  - Revisar en la base del cliente si `CONCEPTOS_COMPRAS_BIENES_USO` tiene filas y si algún concepto
    tiene `ASOCIA_BIEN_USO = 1` (registrar la base en `firebird-clientes` o pedirle el dato a
    soporte).
  - Decidir si `CONCEPTOS_BIENES_FACTURADOS` tiene que listar también lo que cargue la grilla
    (líneas por artículo y conceptos sin el flag) o si queda como está.
  - Decidir si la instalación o el complemento van como fila de la grilla o como actividad en
    `ACTIVIDAD_SOBRE_BIEN_USO`. Solo preguntarle a Kevin si el Delphi no lo aclara.
- Al implementar, decidir si la grilla es nativa con `TABLA_ASOCIADA` o se graba en bloque desde
  onAfterInsert/onAfterUpdate.
- Fuera de alcance, a confirmar más adelante con el cliente: sumar los montos al valor de origen.
