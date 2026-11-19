-- Change: dm-registrocliente-nombre-desagregado | Task: 2.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-28
-- Change: dm-registrocliente-nombre-desagregado
-- Modifica (destructivo sobre objeto existente) PROC_ACT_CLIENTE_TELEMED:
--   * Agrega al FINAL de la firma, con DEFAULT NULL: NOMBRE_SOLO_DOS, APELLIDO_MATERNO_SOLO y la
--     bandera ACTUALIZA_NOMBRES. Las llamadas actuales de 13 argumentos siguen funcionando.
--   * Solo con ACTUALIZA_NOMBRES = 1 graba NOMBRE_SOLO_DOS y APELLIDO_MATERNO_SOLO (vacio -> NULL);
--     sin la bandera las deja como estan (abm/actualizardatos, actualizar_cliente_loteria).
--   * Deja de asignar CL.NOMBRE: lo arma TR_CLIENTES_NOMBRES y la concatenacion 60+1+40 podia truncar.
--   * Firma, retorno (RESULTADO/MENSAJE) y resto del cuerpo sin cambios.
-- Literales con acentos solo en mensajes (no se comparan contra datos).
-- Rollback: rollback/03-proc_act_cliente_telemed-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ACT_CLIENTE_TELEMED (
    COD_CLIENTE INTEGER,
    NOMBRE_SOLO VARCHAR(60),
    APELLIDO_SOLO VARCHAR(40),
    FECHA_NACIMIENTO DATE,
    PESO DOUBLE PRECISION,
    ALTURA DOUBLE PRECISION,
    COD_LOCALIDAD INTEGER,
    ALTURA_EXACTA INTEGER,
    DIRECCION VARCHAR(100),
    PISO_DEPARTAMENTO VARCHAR(15),
    TELEFONO VARCHAR(50),
    EMAIL VARCHAR(50),
    COD_DOMICILIO INTEGER,
    NOMBRE_SOLO_DOS VARCHAR(60) DEFAULT NULL,
    APELLIDO_MATERNO_SOLO VARCHAR(35) DEFAULT NULL,
    ACTUALIZA_NOMBRES SMALLINT DEFAULT NULL
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE VARCHAR(300)
)
AS
/*
  Nombre: PROC_ACT_CLIENTE_TELEMED
  Descripcion: Actualiza los datos del cliente de telemedicina (nombre, contacto, peso, altura,
               domicilio) y marca la aceptacion de terminos. Con ACTUALIZA_NOMBRES = 1 graba
               tambien el segundo nombre y el apellido materno.
  Ultima modificacion: 2026-10-28 - dm-registrocliente-nombre-desagregado (partes del nombre)
*/
--DECLARE VARIABLE COD_DOMICILIO INTEGER;
--  DECLARE VARIABLE DIRECCION_COMPLETA VARCHAR(100);
BEGIN
  RESULTADO = 1;
  --MENSAJE = 'OCURRI? UN ERROR AL GRABAR EL DOMICILIO';

  --VALIDACION DEL EMAIL
  IF (COALESCE(:EMAIL,'') = '') THEN
  BEGIN
    MENSAJE = 'DEBE INDICAR UN EMAIL VÁLIDO';
    RESULTADO = -99;
    SUSPEND;
    EXIT;
  END

  --VALIDACION DEL EMAIL
  IF (:EMAIL NOT SIMILAR TO '[[:ALNUM:]-_.]*@[[:ALNUM:]-_.]*') THEN
  BEGIN
    MENSAJE = 'EL EMAIL INDICADO NO PARECE TENER UN FORMATO VÁLIDO';
    RESULTADO = -99;
    SUSPEND;
    EXIT;
  END


  /*DIRECCION_COMPLETA =COALESCE (  :DIRECCION,'') || ' ' || COALESCE( :ALTURA_EXACTA,'') || ' ' ||
  COALESCE ( :PISO_DEPARTAMENTO,'');
  COD_DOMICILIO = GEN_ID(GEN_DOMICILIOS,1);
  INSERT INTO DOMICILIOS(
    cod_domicilio, COD_LOCALIDAD,ALTURA_EXACTA,PISO_DEPARTAMENTO, CALLE, DIRECCION
  )VALUES(
    :cod_domicilio,:COD_LOCALIDAD,:ALTURA_EXACTA,:PISO_DEPARTAMENTO, :DIRECCION, :DIRECCION_COMPLETA
  );         */

  --MENSAJE = 'OCURRI? UN ERROR AL GRABAR LOS DATOS';

  UPDATE CLIENTES CL
  SET
    CL.NOMBRE_SOLO = :NOMBRE_SOLO,
    CL.APELLIDO_SOLO = :APELLIDO_SOLO,
    -- 2026-10-28 - dm-registrocliente-nombre-desagregado: NOMBRE lo arma TR_CLIENTES_NOMBRES
    -- CL.NOMBRE = :NOMBRE_SOLO || ' ' || :APELLIDO_SOLO,
    CL.NOMBRE_SOLO_DOS = IIF(COALESCE(:ACTUALIZA_NOMBRES, 0) = 1,
                             NULLIF(TRIM(:NOMBRE_SOLO_DOS), ''), CL.NOMBRE_SOLO_DOS),
    CL.APELLIDO_MATERNO_SOLO = IIF(COALESCE(:ACTUALIZA_NOMBRES, 0) = 1,
                                   NULLIF(TRIM(:APELLIDO_MATERNO_SOLO), ''), CL.APELLIDO_MATERNO_SOLO),
    CL.PESO = :PESO,
    CL.ALTURA = :ALTURA,
    CL.FECHA_NACIMIENTO = :FECHA_NACIMIENTO,
    CL.ACEPTO_TERMINOS_TELE_MEDICINA = 1,
    CL.COD_DOMICILIO = :COD_DOMICILIO,
    cl.TELEFONO = :TELEFONO,
    cl.TELEFONO_MOVIL = :TELEFONO,
    cl.EMAIL = :email,
    cl.EMAIL_SESION = :email
  WHERE CL.COD_CLIENTE = :COD_CLIENTE;

  RESULTADO = 0;
  MENSAJE = '';

  SUSPEND;
END^

SET TERM ; ^
