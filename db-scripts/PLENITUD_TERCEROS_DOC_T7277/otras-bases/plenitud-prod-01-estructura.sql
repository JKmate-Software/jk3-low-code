-- Tarea 7277 | Ticket 75757 | Change: ap-tarea-7277-corregir-documento-terceros-2026
-- Base: plenitud-prod (nunca DESARROLLO). Con ok del desarrollador; una sentencia por vez, con parametro `change`.
-- Tablas de trabajo y respaldo. Se borran al cerrar la conciliacion (docs/explorations/75757-objetos-temporales-plenitud-prod.md).
-- Inverso (solo si el plan no se aplico): DROP TABLE TMP_75757_DOC_CORR; DROP TABLE TMP_75757_DOC_REF; DROP EXCEPTION EX_TMP_75757;

-- 1. Error de las validaciones de los scripts 03 y 05
CREATE EXCEPTION EX_TMP_75757 'Correccion de documentos 75757: validacion fallida';

-- 2. Documento de la factura que corresponde a cada asiento. La PK impide dos documentos para un mismo asiento.
CREATE TABLE TMP_75757_DOC_REF (
  COD_ASIENTO INTEGER NOT NULL,
  ORIGEN CHAR(3) NOT NULL,
  COD_MOVIMIENTO_FONDO INTEGER,
  NRO_FACTURA VARCHAR(60) CHARACTER SET ISO8859_1,
  DOC_FACTURA VARCHAR(30) CHARACTER SET ISO8859_1 NOT NULL,
  NOMBRE_FACTURA VARCHAR(100) CHARACTER SET ISO8859_1 NOT NULL,
  CONSTRAINT PK_TMP_75757_DOC_REF PRIMARY KEY (COD_ASIENTO)
);

-- 3. Plan: una fila por linea a corregir, con el valor anterior (respaldo) y el nuevo.
--    ORIGEN: FAC = asiento de factura, REC = asiento de recibo, MOV = detalle del movimiento de fondos.
--    CLAVE: COD_ASIENTO en FAC y REC, COD_MOVIMIENTO_FONDO en MOV. COD_USUARIO es 0 en FAC y REC.
CREATE TABLE TMP_75757_DOC_CORR (
  ORIGEN CHAR(3) NOT NULL,
  CLAVE INTEGER NOT NULL,
  COD_CUENTA INTEGER NOT NULL,
  COD_USUARIO INTEGER NOT NULL,
  ITEM INTEGER NOT NULL,
  DEBE DECIMAL(18,3),
  HABER DECIMAL(18,3),
  DOC_ANT VARCHAR(35) CHARACTER SET ISO8859_1,
  TERCERO_ANT VARCHAR(100) CHARACTER SET ISO8859_1,
  DOC_NUE VARCHAR(30) CHARACTER SET ISO8859_1 NOT NULL,
  TERCERO_NUE VARCHAR(100) CHARACTER SET ISO8859_1 NOT NULL,
  NRO_FACTURA VARCHAR(60) CHARACTER SET ISO8859_1,
  APLICADO TIMESTAMP,
  CONSTRAINT PK_TMP_75757_DOC_CORR PRIMARY KEY (ORIGEN, CLAVE, COD_CUENTA, COD_USUARIO, ITEM)
);
