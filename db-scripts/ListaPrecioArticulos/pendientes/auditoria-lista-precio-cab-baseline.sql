/*
  Change: dreg-lista-precios-auditoria-cabecera
  Destino: promed-test (cliente PROMED). OPCIONAL: requiere ok explicito aparte del script de objetos.
  Prerrequisito: auditoria-lista-precio-cab.sql ya aplicado.
  Efecto: una fila ACCION = 'INICIAL' (sin usuario) por cada lista que todavia no tiene ninguna fila de
          auditoria, para que su primera modificacion posterior se compare contra el estado actual.
  Idempotente: no inserta si la lista ya tiene alguna fila de auditoria.
  Deshacer: DELETE FROM AUDITORIA_LISTA_PRECIO_CAB WHERE ACCION = 'INICIAL';
*/

INSERT INTO AUDITORIA_LISTA_PRECIO_CAB (
    COD_AUDITORIA, COD_LISTA_PRECIO_ARTICULO, ACCION, COD_USUARIO, FECHA_HORA,
    NOMBRE, FECHA_DESDE, FECHA_HASTA, COD_CAT_MARGEN_VENTA, COD_CAT_DESCUENTO,
    COD_MONEDA, COD_EMPRESA, FUENTE_MARGEN, MARGEN_VENTA, INCLUYE_IMPUESTOS,
    TIPO_REDONDEO, PRECISION_REDONDEO
)
SELECT
    GEN_ID(GEN_AUDITORIA_LISTA_PRECIO_CAB, 1), L.COD_LISTA_PRECIO_ARTICULO, 'INICIAL', NULL, CURRENT_TIMESTAMP,
    L.NOMBRE, L.FECHA_DESDE, L.FECHA_HASTA, L.COD_CAT_MARGEN_VENTA, L.COD_CAT_DESCUENTO,
    L.COD_MONEDA, L.COD_EMPRESA, L.FUENTE_MARGEN, L.MARGEN_VENTA, L.INCLUYE_IMPUESTOS,
    L.TIPO_REDONDEO, L.PRECISION_REDONDEO
FROM LISTAS_PRECIOS_ARTICULOS L
WHERE NOT EXISTS (SELECT 1 FROM AUDITORIA_LISTA_PRECIO_CAB A
                  WHERE A.COD_LISTA_PRECIO_ARTICULO = L.COD_LISTA_PRECIO_ARTICULO);
