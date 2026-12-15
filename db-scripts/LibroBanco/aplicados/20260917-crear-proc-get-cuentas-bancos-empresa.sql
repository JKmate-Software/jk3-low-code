-- Change: openspec/changes/ap-librobanco-ajustes-combo-impresion-formato (task 1.4 / grupo 2)
--
-- Crea PROC_GET_CUENTAS_BANCOS_EMPRESA(COD_EMPRESA): misma consulta y mismas columnas de salida
-- que PROC_GET_CUENTAS_BANCOS, pero recibiendo COD_EMPRESA por parametro y filtrando por
-- CUENTAS_FONDOS.COD_EMPRESA. Pasa a ser el origen de datos del combo ddlcodcuentabanco
-- (10080812) de abm/LibroBanco, en reemplazo de PROC_GET_CUENTA_FONDO_X_COD_EMP.
--
-- Por que un procedure nuevo y no el enfoque original del change:
-- PROC_GET_CUENTAS_BANCOS no devuelve COD_EMPRESA entre sus columnas de salida, asi que el
-- "SELECT * FROM PROC_GET_CUENTAS_BANCOS WHERE COD_EMPRESA = @COD_EMPRESA" previsto en el
-- proposal no se puede armar. Se crea un objeto nuevo en vez de modificar el compartido para no
-- cambiarle la firma ni la semantica a sus consumidores actuales.
--
-- SIN filtro por usuario -- decision explicita del desarrollador (2026-09-17). El unico recorte
-- es tipo de cuenta banco (TIPO_CUENTA = 'Bancos', via los INNER JOIN a BANCOS/ENTIDADES) mas la
-- empresa recibida. La asociacion usuario-cuenta de CUENTAS_FONDOS_USUARIOS NO se aplica, a
-- diferencia de lo que el proposal.md daba por supuesto.
--
-- Tipos de las columnas de salida: tomados de la declaracion real de PROC_GET_CUENTAS_BANCOS.
-- ATENCION: se leyeron de la base DESARROLLO porque query_database/extract_ddl del MCP
-- jk3-HONDURAS estan fallando -- conviene revisarlos contra HON64.FDB antes de ejecutar.
--
-- PENDIENTE DE CONFIRMACION -- no ejecutar sin validacion explicita del desarrollador.

CREATE OR ALTER PROCEDURE PROC_GET_CUENTAS_BANCOS_EMPRESA (
  COD_EMPRESA INTEGER)
RETURNS (
  COD_CUENTA INTEGER,
  DESCRIPCION VARCHAR(100),
  CODIGO INTEGER,
  BANCO VARCHAR(100),
  NRO_CUENTA VARCHAR(50),
  TIPO_CUENTA VARCHAR(50),
  CODIGO_DESCRIPCION VARCHAR(70))
AS
BEGIN
  FOR
    SELECT C.COD_CUENTA, C.DESCRIPCION, C.CODIGO, E.NOMBRE, C.NRO_CUENTA,
           C.TIPO_CUENTA_BANCARIA, C.CODIGO_DESCRIPCION
    FROM CUENTAS_FONDOS C
    INNER JOIN BANCOS B ON B.COD_BANCO = C.COD_BANCO
    INNER JOIN ENTIDADES E ON E.COD_ENTIDAD = B.COD_BANCO
    WHERE C.TIPO_CUENTA = 'Bancos'
      AND C.COD_EMPRESA = :COD_EMPRESA
    ORDER BY C.CODIGO_DESCRIPCION
    INTO :COD_CUENTA, :DESCRIPCION, :CODIGO, :BANCO, :NRO_CUENTA, :TIPO_CUENTA,
         :CODIGO_DESCRIPCION
  DO
  BEGIN
    SUSPEND;
  END
END
