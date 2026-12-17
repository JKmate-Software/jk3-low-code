-- Change: ap-unir-vendedores-fk-faltantes | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Change: ap-unir-vendedores-fk-faltantes | Tarea JKmate #7296
--
-- Crea en DESARROLLO las 3 tablas que usa UNIR_VENDEDORES de Tepic y que no existen aca.
-- Estructura leida de tepic-prod el 2026-12-16:
--   OCR_VENDEDORES:     PK y FK a VENDEDOR. Sin otros indices, triggers ni generador.
--   HIST_UNION_VEND:    sin PK, FK, indices, triggers ni generador.
--   HIST_TEMP_VENDEDOR: sin PK, FK, indices, triggers ni generador.
--
-- Unica diferencia con Tepic: PORCENTAJE_COMISION_EMP, PORCENTAJE_COMISION_EMP_ASIS y PORCENTAJE_RENOVACION de
-- HIST_TEMP_VENDEDOR van como NUMERIC(9,3) y no con el dominio T_PORCENTAJE (mismo tipo, pero NOT NULL). En
-- DESARROLLO 1269 de 1272 vendedores tienen alguna de las tres en NULL y el INSERT del SP fallaria.
--
-- No es idempotente: si una tabla ya existe, su CREATE falla.
-- Reversa (despues de aplicar rollback/02-unir_vendedores-version-tepic-rollback.sql):
--   DROP TABLE OCR_VENDEDORES;
--   DROP TABLE HIST_UNION_VEND;
--   DROP TABLE HIST_TEMP_VENDEDOR;

CREATE TABLE OCR_VENDEDORES (
    COD_OCR       T_CLAVE_UNICA NOT NULL,
    COD_VENDEDOR  T_CLAVE_UNICA NOT NULL,
    TIPO_DATO     T_TIPO_DATO NOT NULL,
    RUTA          VARCHAR(200)
);

ALTER TABLE OCR_VENDEDORES ADD CONSTRAINT PK_OCR_VENDEDORES PRIMARY KEY (COD_OCR, COD_VENDEDOR, TIPO_DATO);

ALTER TABLE OCR_VENDEDORES ADD CONSTRAINT OCR_VENDEDORES_X_VENDEDORES FOREIGN KEY (COD_VENDEDOR) REFERENCES VENDEDOR (COD_VENDEDOR);

CREATE TABLE HIST_UNION_VEND (
    COD_VENDEDOR_QUEDA    INTEGER,
    COD_VENDEDOR_ELIMINA  INTEGER
);

CREATE TABLE HIST_TEMP_VENDEDOR (
    COD_VENDEDOR                   T_CLAVE_UNICA NOT NULL,
    COD_CATEGORIA                  T_CLAVE_UNICA,
    COD_EMPLEADO                   T_CLAVE_UNICA,
    COD_ENTIDAD                    T_CLAVE_UNICA,
    COD_ESTADO                     T_CLAVE_UNICA NOT NULL,
    COD_EQUIPO                     T_CLAVE_UNICA,
    COD_CUENTA_TRANSITORIA         T_CLAVE_UNICA,
    NOMBRE                         VARCHAR(50) NOT NULL,
    LEGAJO                         INTEGER NOT NULL,
    FECHA_INICIO_ACTIVIDAD         T_FECHA,
    OBSERVACIONES                  BLOB SUB_TYPE 1 SEGMENT SIZE 80,
    PORCENTAJE_COMISION            NUMERIC(18,3),
    LEG                            VARCHAR(20),
    COD_PROVEEDOR                  T_CLAVE_UNICA,
    COD_TIPO_COMPROBANTE_FAC       T_CLAVE_UNICA,
    COD_CONCEPTO_COMPRA            T_CLAVE_UNICA,
    COD_TIPO_COMPROBANTE_NCR       T_CLAVE_UNICA,
    COD_CONDICION_PAGO             T_CLAVE_UNICA,
    COD_RECEPTOR                   T_CLAVE_UNICA,
    CLAVE                          VARCHAR(20),
    FECHA_BAJA_ACTIVIDAD           DATE,
    EMAIL                          VARCHAR(50),
    COD_TABULACION                 T_CLAVE_UNICA,
    COD_TABULACION_QUIN            T_CLAVE_UNICA,
    COD_AGENDA_PROSPECTO           T_CLAVE_UNICA,
    META_ALCANZAR                  NUMERIC(18,3),
    COD_TALONARIO_VENTA_PREVISION  T_CLAVE_UNICA,
    COD_TALONARIO_VENTA_PAGARE     T_CLAVE_UNICA,
    COD_TALONARIO_VENTA_PRENE      T_CLAVE_UNICA,
    LEGAJO2                        VARCHAR(20),
    APELLIDO_PATERNO               VARCHAR(50),
    APELLIDO_MATERNO               VARCHAR(50),
    NOMBRE_SOLO                    VARCHAR(50),
    COD_EMPRESA                    T_CLAVE_UNICA,
    COD_DOMICILIO                  T_CLAVE_UNICA,
    TELEFONO                       VARCHAR(40),
    ES_RECEPTOR                    T_BOOLEAN,
    TELEFONO_MOVIL                 VARCHAR(40),
    ES_ANFITRION                   T_BOOLEAN,
    PORCENTAJE_COMISION_EMP        NUMERIC(9,3),
    PORCENTAJE_COMISION_EMP_ASIS   NUMERIC(9,3),
    PORCENTAJE_RENOVACION          NUMERIC(9,3)
);
