/* ============================================================
   Tarea 1.1 - Tabla de staging SEMI_USR_EMP_VEND
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   Nombre abreviado por limite de Firebird 3.0 (31 caracteres):
   "SEMI_USUARIOS_EMPLEADOS_VENDEDORES" (34 car.) no entra:
   se usa SEMI_USR_EMP_VEND, consistente con la abreviatura
   USR_EMP_VEND ya usada en los 2 procedures de tasks.md
   (PROC_VALIDAR_SEMI_USR_EMP_VEND / PROC_IMPORTAR_USR_EMP_VEND).

   Columnas: espejo de la hoja "Planilla imp" del Excel real
   (D:\Andres\Clientes\Ivan Martinez\Plantilla de importacion de
   Usuarios, Empleados y vendedores.xlsx), con los COD_* ya
   resueltos -- se omiten las columnas de texto que en el Excel
   solo sirven para el VLOOKUP hacia el codigo (ej. la columna
   "PERFIL SEGURIDAD" descriptiva antes de COD_PERFIL_SEG).

   NOTA para quien revise este script antes de ejecutarlo:
   1) LIQUIDA_COMISIONES (columna R del Excel) y TIPO_CUENTA
      (columna AU) no tienen un campo destino conocido en
      USUARIOS/EMPLEADOS/VENDEDOR: se guardan en el staging por
      trazabilidad pero PROC_IMPORTAR_USR_EMP_VEND no los usa.
      Si tenes un destino real para alguno, avisame y lo agrego.
   2) COD_BARRIO (destino real: DOMICILIOS.COD_BARRIO) y
      COD_BANCO_PAGO no estan en la lista de codigos de catalogo
      a validar por existencia de spec.md -- PROC_VALIDAR_SEMI_USR_EMP_VEND
      solo valida que COD_BARRIO no venga vacio (es obligatorio),
      no que exista en BARRIOS. Un codigo inexistente en esos dos
      campos rompe por FK recien en PROC_IMPORTAR_USR_EMP_VEND, y
      esa fila queda con el error de esa transaccion en
      MENSAJE_ERROR (mismo mecanismo de mitigacion de riesgo ya
      descripto en design.md, Risk #1).
   3) En el Excel, "Origen Vendedores"/COD_ORIGEN corresponde a
      VENDEDOR.COD_TIPO_VENDEDOR (confirmado: la hoja de catalogo
      "Origen Vend" tiene el encabezado B1=COD_TIPO_VENDEDOR).
   ============================================================ */

CREATE GENERATOR GEN_SEMI_USR_EMP_VEND;

CREATE TABLE SEMI_USR_EMP_VEND (
    COD_SEMI_USR_EMP_VEND       INTEGER NOT NULL,

    -- Usuario
    ALIAS                       VARCHAR(50),
    CLAVE_ACCESO                VARCHAR(100),
    EMAIL                       VARCHAR(40),
    COD_PERFIL_SEG              INTEGER,
    COD_USUARIO_CAJA            INTEGER,
    COD_VENDEDOR_POR_DEFECTO    INTEGER,
    VER_TODAS_CAJAS             SMALLINT,
    PERMITE_OTORGAR_DESCUENTOS  SMALLINT,
    PERMITE_EDITAR_PUNITORIOS   SMALLINT,
    PERMITE_CAMBIAR_CAJA        SMALLINT,

    -- Vendedor
    COD_CATEGORIA               INTEGER,
    COD_EQUIPO                   INTEGER,
    LIQUIDA_COMISIONES          SMALLINT,
    COD_ORIGEN                  INTEGER,
    COD_FUENTE                  INTEGER,
    COD_CAPACITADOR              INTEGER,
    COD_RECLUTADOR               INTEGER,
    COD_PADRINO                  INTEGER,

    -- Empleado / persona
    APELLIDO_PATERNO            VARCHAR(50),
    APELLIDO_MATERNO            VARCHAR(50),
    NOMBRE_SOLO                 VARCHAR(50),
    COD_CAT_EMPLEADO            INTEGER,
    COD_ESTADO_CIVIL            INTEGER,
    COD_NACIONALIDAD            INTEGER,
    TIPO_DOCUMENTO               VARCHAR(6),
    NRO_DOCUMENTO                VARCHAR(30),
    TELEFONO                     VARCHAR(50),
    TELEFONO_MOVIL               VARCHAR(50),
    SEXO                         VARCHAR(9),
    FECHA_NACIMIENTO             DATE,
    FECHA_INGRESO                DATE,
    EMAIL_CORPORATIVO            VARCHAR(50),
    EMAIL_LABORAL                VARCHAR(100),
    COD_PROFESION                INTEGER,
    COD_NIVEL_EDUCACIONAL        INTEGER,
    COD_BANCO_PAGO                INTEGER,
    TIPO_CUENTA                   VARCHAR(30),
    NRO_CUENTA                    VARCHAR(20),

    -- Domicilio
    CALLE                        VARCHAR(40),
    NRO                          VARCHAR(10),
    COD_BARRIO                   INTEGER,

    -- Control de importacion
    MENSAJE_ERROR                 VARCHAR(200),
    COD_DOMICILIO_GENERADO        INTEGER,
    COD_EMPLEADO_GENERADO         INTEGER,
    COD_USUARIO_GENERADO          INTEGER,
    COD_VENDEDOR_GENERADO         INTEGER
);

ALTER TABLE SEMI_USR_EMP_VEND
    ADD CONSTRAINT PK_SEMI_USR_EMP_VEND PRIMARY KEY (COD_SEMI_USR_EMP_VEND);

CREATE OR ALTER TRIGGER CRE_SEMI_USR_EMP_VEND FOR SEMI_USR_EMP_VEND
ACTIVE BEFORE INSERT POSITION 0
AS
BEGIN
    IF (NEW.COD_SEMI_USR_EMP_VEND IS NULL) THEN
    BEGIN
        NEW.COD_SEMI_USR_EMP_VEND = GEN_ID(GEN_SEMI_USR_EMP_VEND, 1);
        EXECUTE PROCEDURE CONTROLAR_GENERADOR NEW.COD_SEMI_USR_EMP_VEND, 'SEMI_USR_EMP_VEND';
    END
END
