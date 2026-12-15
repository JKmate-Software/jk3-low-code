-- Datos de prueba descartables | Change: gr-ordenmedica-ws-nuevos-campos | Tarea JKmate #6434 | Task 4.2
-- Base: AREVALO64_FINISHED (DESARROLLO). Fuera del flujo de pendientes/: no se registra en aplicados/.
-- Crea una orden marcada con NRO_AFILIADO = 'PRUEBA-6434' llamando a los SPs modificados:
--   - cabecera con los 8 campos nuevos (DIAGNOSTICO de 200 caracteres, CONFIDENCIAL = 1)
--   - renglón 1 "como el ABM": COD_PRACTICA/COD_DIAGNOSTICO/CANTIDAD, PRACTICA de 150 caracteres, sin COD_ARTICULO
--   - renglón 2 "como teleconsulta": con COD_ARTICULO, sin los parámetros nuevos
-- Los textos largos se arman con WHILE (LPAD de esta base es una UDF que devuelve como máximo 80).
-- FK usadas (existen en la base): COD_TIPO_ORDEN_MEDICA 1, COD_PROVEEDOR 1, COD_USUARIO 0,
--   COD_SUCURSAL 1, COD_CLIENTE 0. Efecto lateral: avanza GEN_ORDENES_MEDICAS en 1.

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD INTEGER;
DECLARE VARIABLE V_RES INTEGER;
DECLARE VARIABLE V_ORD INTEGER;
DECLARE VARIABLE V_DIAG VARCHAR(200) = '';
DECLARE VARIABLE V_PRAC VARCHAR(200) = '';
BEGIN
  WHILE (CHAR_LENGTH(V_DIAG) < 200) DO V_DIAG = V_DIAG || 'D';
  WHILE (CHAR_LENGTH(V_PRAC) < 150) DO V_PRAC = V_PRAC || 'P';

  SELECT COD_ORDEN_MEDICA FROM PROC_INSERT_ORDEN_MEDICA(
    1, CURRENT_TIMESTAMP, NULL, NULL, 0, NULL, NULL, 1, 'Orden de prueba 6434',
    0, NULL, 1, NULL,
    101, 202, 30303, 'PRUEBA-6434', :V_DIAG, 404, 'Indicaciones de prueba', 1)
  INTO :V_COD;

  SELECT RESULTADO, ORDEN FROM PROC_INSERTA_DET_ORDEN_MEDICA(
    :V_COD, NULL, :V_PRAC, 'Diagnostico renglon ABM', 'Obs renglon ABM', NULL,
    5005, 606, 2)
  INTO :V_RES, :V_ORD;

  SELECT RESULTADO, ORDEN FROM PROC_INSERTA_DET_ORDEN_MEDICA(
    :V_COD, '1', 'Practica teleconsulta', 'Diagnostico teleconsulta', 'Obs teleconsulta', NULL,
    NULL, NULL, NULL)
  INTO :V_RES, :V_ORD;
END^

SET TERM ; ^

-- Limpieza (correr después de la task 5.2):
-- DELETE FROM DET_ORDENES_MEDICAS WHERE COD_ORDEN_MEDICA IN (SELECT COD_ORDEN_MEDICA FROM ORDENES_MEDICAS WHERE NRO_AFILIADO = 'PRUEBA-6434');
-- DELETE FROM ORDENES_MEDICAS WHERE NRO_AFILIADO = 'PRUEBA-6434';
