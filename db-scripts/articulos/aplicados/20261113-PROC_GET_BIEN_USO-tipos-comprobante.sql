-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.11 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.11 | Tarea D-6396 / Ticket #74905
-- DESTRUCTIVO: CREATE OR ALTER de un SP existente. Respaldo previo (task 1.11):
--   rollback/PROC_GET_BIEN_USO-tipos-comprobante-rollback.sql
-- Unico cambio: 8 salidas nuevas al final (codigo y descripcion de tipo de comprobante y regla de
-- distribucion, nacionales y NIF) y sus 4 LEFT JOIN. Misma entrada; las 37 salidas existentes quedan
-- iguales y en el mismo orden (incluido el join de TN, que sigue como estaba).
-- Consumidores (JKMT_DONDE_SE_USA, verificar en task 1.11): abm/articulos (getArticuloBienDeUso).

SET TERM ^ ;

/*
  Nombre: PROC_GET_BIEN_USO
  Descripcion: Devuelve la fila de BIENES_USO de un bien con las descripciones de estado, empleado,
               tabla de amortizacion, talonarios, factura de compra (numero y proveedor),
               aseguradora, tipos de comprobante y reglas de distribucion, para abm/articulos.
  Ultima modificacion: 2026-11-13 - Tarea D-6396 (ticket #74905): salidas de tipo de comprobante y
                       regla de distribucion (nacionales y NIF).
*/
CREATE OR ALTER PROCEDURE PROC_GET_BIEN_USO (
    COD_BIEN_USO VARCHAR(50)
)
RETURNS (
    COD_ESTADO_BIEN_USO INTEGER,
    ESTADO_BIEN_USO VARCHAR(20),
    COD_EMPLEADO_RESPONSABLE INTEGER,
    EMPLEADO_RESPONSABLE VARCHAR(50),
    COD_TABLA_AMORTIZACION INTEGER,
    TABLA_AMORTIZACION VARCHAR(50),
    FECHA_ALTA DATE,
    FECHA_BAJA DATE,
    VIDA_UTIL INTEGER,
    AMORTIZACION_LINEAL SMALLINT,
    FECHA_ALTA_AMORTIZACION DATE,
    PERIODO_AMORTIZACION CHAR(3),
    AMORTIZACION_PER NUMERIC(18, 3),
    COD_TALONARIO_BAJA_AMOR INTEGER,
    TALONARIO_BAJA_AMOR VARCHAR(50),
    NRO_COMPROBANTE_BAJA_AMOR CHAR(15),
    VIDA_UTIL_NIF INTEGER,
    FECHA_ALTA_AMORTIZACION_NIF DATE,
    PERIODO_AMORTIZACION_NIF CHAR(3),
    AMORTIZACION_PER_NIF NUMERIC(18, 3),
    COD_TALONARIO_BAJA_AMOR_NIF INTEGER,
    TALONARIO_BAJA_AMOR_NIF VARCHAR(50),
    NRO_COMPROBANTE_BAJA_AMOR_NIF CHAR(15),
    UBICACION VARCHAR(100),
    RESPONSABLE VARCHAR(100),
    MARCA VARCHAR(100),
    MODELO VARCHAR(100),
    PISO VARCHAR(100),
    FACTURA VARCHAR(100),
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    NRO_COMPROBANTE CHAR(15),
    PROVEEDOR VARCHAR(50),
    POLIZA VARCHAR(50),
    TIPO_POLIZA VARCHAR(50),
    COD_ENTIDAD_ASEGURADORA INTEGER,
    ENTIDAD VARCHAR(50),
    GARANTIA_HASTA DATE,
    COD_TIPO_COMPROBANTE_DEP INTEGER,
    TIPO_COMPROBANTE_DEP VARCHAR(50),
    COD_TIPO_COMPROBANTE_DEP_NIF INTEGER,
    TIPO_COMPROBANTE_DEP_NIF VARCHAR(50),
    COD_REGLA_DISTRIBUCION INTEGER,
    REGLA_DISTRIBUCION VARCHAR(50),
    COD_REGLA_DISTRIBUCION_NIF INTEGER,
    REGLA_DISTRIBUCION_NIF VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT
      B.COD_ESTADO_BIEN_USO           ,
      E.ESTADO               ,
      B.COD_EMPLEADO_RESPONSABLE      ,
      EM.NOMBRE          ,
      B.COD_TABLA_AMORTIZACION        ,
      T.NOMBRE            ,
      B.FECHA_ALTA                    ,
      B.FECHA_BAJA                    ,
      B.VIDA_UTIL                     ,
      B.AMORTIZACION_LINEAL           ,
      B.FECHA_ALTA_AMORTIZACION       ,
      B.PERIODO_AMORTIZACION          ,
      B.AMORTIZACION_PER              ,
      B.COD_TALONARIO_BAJA_AMOR       ,
      TB.DESCRIPCION          ,
      B.NRO_COMPROBANTE_BAJA_AMOR     ,
      B.VIDA_UTIL_NIF                 ,
      B.FECHA_ALTA_AMORTIZACION_NIF   ,
      B.PERIODO_AMORTIZACION_NIF      ,
      B.AMORTIZACION_PER_NIF          ,
      B.COD_TALONARIO_BAJA_AMOR_NIF   ,
      TN.DESCRIPCION       ,
      B.NRO_COMPROBANTE_BAJA_AMOR_NIF ,
      B.UBICACION                     ,
      B.RESPONSABLE                   ,
      B.MARCA                         ,
      B.MODELO                        ,
      B.PISO                          ,
      B.FACTURA                       ,
      B.COD_COMPROBANTE_PROVEEDOR     ,
      C.NRO_COMPROBANTE               ,
      P.RAZON_SOCIAL                   ,
      B.POLIZA                        ,
      B.TIPO_POLIZA                   ,
      B.COD_ENTIDAD_ASEGURADORA       ,
      EN.NOMBRE                       ,
      B.GARANTIA_HASTA                ,
      B.COD_TIPO_COMPROBANTE_DEP      ,
      TC.DESCRIPCION                  ,
      B.COD_TIPO_COMPROBANTE_DEP_NIF  ,
      TCN.DESCRIPCION                 ,
      B.COD_REGLA_DISTRIBUCION        ,
      RD.NOMBRE                       ,
      B.COD_REGLA_DISTRIBUCION_NIF    ,
      RDN.NOMBRE
    FROM BIENES_USO B
    INNER JOIN ESTADOS_BIENES_USO E ON E.COD_ESTADO_BIEN_USO = B.COD_ESTADO_BIEN_USO
    LEFT JOIN EMPLEADOS EM ON EM.COD_EMPLEADO = B.COD_EMPLEADO_RESPONSABLE
    LEFT JOIN TABULACIONES T ON T.COD_TABULACION = B.COD_TABLA_AMORTIZACION
    LEFT JOIN TALONARIOS TB ON TB.COD_TALONARIO = B.COD_TALONARIO_BAJA_AMOR
    LEFT JOIN TALONARIOS TN ON TN.COD_TALONARIO = B.COD_TALONARIO_BAJA_AMOR
    LEFT JOIN COMPROBANTES_PROVEEDORES C ON C.COD_COMPROBANTE_PROVEEDOR = B.COD_COMPROBANTE_PROVEEDOR
    LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = C.COD_PROVEEDOR
    LEFT JOIN ENTIDADES EN ON EN.COD_ENTIDAD = B.COD_ENTIDAD_ASEGURADORA
    LEFT JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = B.COD_TIPO_COMPROBANTE_DEP
    LEFT JOIN TIPOS_COMPROBANTES TCN ON TCN.COD_TIPO_COMPROBANTE = B.COD_TIPO_COMPROBANTE_DEP_NIF
    LEFT JOIN REGLAS_DISTRIBUCION RD ON RD.COD_REGLA_DISTRIBUCION = B.COD_REGLA_DISTRIBUCION
    LEFT JOIN REGLAS_DISTRIBUCION RDN ON RDN.COD_REGLA_DISTRIBUCION = B.COD_REGLA_DISTRIBUCION_NIF
    WHERE B.COD_BIEN_USO = :COD_BIEN_USO
    INTO
      :COD_ESTADO_BIEN_USO           ,
      :ESTADO_BIEN_USO               ,
      :COD_EMPLEADO_RESPONSABLE      ,
      :EMPLEADO_RESPONSABLE          ,
      :COD_TABLA_AMORTIZACION        ,
      :TABLA_AMORTIZACION            ,
      :FECHA_ALTA                    ,
      :FECHA_BAJA                    ,
      :VIDA_UTIL                     ,
      :AMORTIZACION_LINEAL           ,
      :FECHA_ALTA_AMORTIZACION       ,
      :PERIODO_AMORTIZACION          ,
      :AMORTIZACION_PER              ,
      :COD_TALONARIO_BAJA_AMOR       ,
      :TALONARIO_BAJA_AMOR           ,
      :NRO_COMPROBANTE_BAJA_AMOR     ,
      :VIDA_UTIL_NIF                 ,
      :FECHA_ALTA_AMORTIZACION_NIF   ,
      :PERIODO_AMORTIZACION_NIF      ,
      :AMORTIZACION_PER_NIF          ,
      :COD_TALONARIO_BAJA_AMOR_NIF   ,
      :TALONARIO_BAJA_AMOR_NIF       ,
      :NRO_COMPROBANTE_BAJA_AMOR_NIF ,
      :UBICACION                     ,
      :RESPONSABLE                   ,
      :MARCA                         ,
      :MODELO                        ,
      :PISO                          ,
      :FACTURA                       ,
      :COD_COMPROBANTE_PROVEEDOR     ,
      :NRO_COMPROBANTE               ,
      :PROVEEDOR                     ,
      :POLIZA                        ,
      :TIPO_POLIZA                   ,
      :COD_ENTIDAD_ASEGURADORA       ,
      :ENTIDAD                       ,
      :GARANTIA_HASTA                ,
      :COD_TIPO_COMPROBANTE_DEP      ,
      :TIPO_COMPROBANTE_DEP          ,
      :COD_TIPO_COMPROBANTE_DEP_NIF  ,
      :TIPO_COMPROBANTE_DEP_NIF      ,
      :COD_REGLA_DISTRIBUCION        ,
      :REGLA_DISTRIBUCION            ,
      :COD_REGLA_DISTRIBUCION_NIF    ,
      :REGLA_DISTRIBUCION_NIF
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
