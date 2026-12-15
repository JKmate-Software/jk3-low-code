-- Change: rg-reportes-cheques-propios (tarea JKmate #6033)
-- Alta de 2 filas en FORMATOS_IMPRESION para los Reportes Web ya creados manualmente por el
-- desarrollador: imprimirChequePropioConNumero (COD_REPORTE_WEB 11174216) e
-- imprimirChequePropioSinNumero (COD_REPORTE_WEB 11174217).
--
-- FORMATOS_IMPRESION.COD_FORMATO_IMPRESION no tiene generador propio (ver design.md) -- se calcula
-- MAX(COD_FORMATO_IMPRESION) + 1 / + 2 dentro del mismo EXECUTE BLOCK para evitar hardcodear un
-- número que pueda colisionar si se aplica más tarde que otra alta concurrente. Al momento de
-- redactar este script, MAX(COD_FORMATO_IMPRESION) = 424 (verificar de nuevo antes de ejecutar).
--
-- NO EJECUTAR sin confirmación explícita del desarrollador.

EXECUTE BLOCK
AS
DECLARE VARIABLE V_BASE INTEGER;
BEGIN
  SELECT COALESCE(MAX(COD_FORMATO_IMPRESION), 0) FROM FORMATOS_IMPRESION INTO :V_BASE;

  INSERT INTO FORMATOS_IMPRESION (
    COD_FORMATO_IMPRESION, DESCRIPCION, CLASE,
    MODULO_CENTRAL, MODULO_COMPRAS, MODULO_CONTABILIDAD, MODULO_FONDOS, MODULO_LEGAJOS,
    MODULO_PARQUE, MODULO_PERSONAL, MODULO_STOCK, MODULO_VENTAS, MODULO_VISITAS,
    MODULO_FUNERARIA, MODULO_SERVICIOS_SOCIALES, MODULO_ESTADISTICA,
    NOMBRE_REPORTE_WEB, ES_FORMATO_CHEQUE, REPORTE_JK3
  ) VALUES (
    :V_BASE + 1, 'Cheque propio con número', NULL,
    0, 0, 0, 1, 0,
    0, 0, 0, 0, 0,
    0, 0, 0,
    'imprimirChequePropioConNumero', 1, 'imprimirChequePropioConNumero'
  );

  INSERT INTO FORMATOS_IMPRESION (
    COD_FORMATO_IMPRESION, DESCRIPCION, CLASE,
    MODULO_CENTRAL, MODULO_COMPRAS, MODULO_CONTABILIDAD, MODULO_FONDOS, MODULO_LEGAJOS,
    MODULO_PARQUE, MODULO_PERSONAL, MODULO_STOCK, MODULO_VENTAS, MODULO_VISITAS,
    MODULO_FUNERARIA, MODULO_SERVICIOS_SOCIALES, MODULO_ESTADISTICA,
    NOMBRE_REPORTE_WEB, ES_FORMATO_CHEQUE, REPORTE_JK3
  ) VALUES (
    :V_BASE + 2, 'Cheque propio sin número', NULL,
    0, 0, 0, 1, 0,
    0, 0, 0, 0, 0,
    0, 0, 0,
    'imprimirChequePropioSinNumero', 1, 'imprimirChequePropioSinNumero'
  );
END
