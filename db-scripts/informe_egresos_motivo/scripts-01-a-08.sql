/*
  amo-informe-egresos-motivo: scripts 01 a 08 juntos, en orden (tarea #D-6381, ticket #74814).
  Base ISO8859_1: archivo solo ASCII.
  - 01 crea tablas y generador: NO es reejecutable. Si la base ya las tiene, sacar el bloque 01.
  - 02 a 08 son CREATE OR ALTER: se pueden volver a correr.
  - 07 y 08 crean el mismo SP (PROC_LIST_EGRESOS_MOTIVO); queda el del 08, que corrige los revertidos.
*/

/* ===================================================================== 
   01-tablas-grilla-selecciones.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.1 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.1
  Objetos NUEVOS (no existen en la base, verificado 2026-10-20 con search_objects 'GRILLA_SEL'; no requiere
  rollback):
    GEN_GRILLA_SELECCIONES, GRILLA_SELECCIONES, DET_GRILLA_SELECCIONES, UQ_GRILLA_SELECCIONES_NOMBRE
  Selecciones guardadas con nombre de una grilla (formulario + ID del control), compartidas entre usuarios.
  NO es reejecutable (CREATE TABLE): correrlo una sola vez por base.
  Inverso (despues de borrar los SP de los scripts 02 a 05):
    DROP TABLE DET_GRILLA_SELECCIONES;
    DROP TABLE GRILLA_SELECCIONES;
    DROP SEQUENCE GEN_GRILLA_SELECCIONES;

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

CREATE SEQUENCE GEN_GRILLA_SELECCIONES;

CREATE TABLE GRILLA_SELECCIONES (
    COD_GRILLA_SELECCION INTEGER NOT NULL,
    NOMBRE VARCHAR(100) NOT NULL,
    COD_PROCESO_SISTEMA INTEGER NOT NULL,
    CONTROL_GRILLA VARCHAR(50) NOT NULL,
    COD_USUARIO_CREA INTEGER NOT NULL,
    FECHA_HORA_ALTA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    COD_USUARIO_MODIFICA INTEGER,
    FECHA_HORA_MODIFICACION TIMESTAMP,
    CONSTRAINT PK_GRILLA_SELECCIONES PRIMARY KEY (COD_GRILLA_SELECCION)
);

ALTER TABLE GRILLA_SELECCIONES ADD CONSTRAINT FK_GRILLA_SELECCIONES_PROC
  FOREIGN KEY (COD_PROCESO_SISTEMA) REFERENCES PROCESOS_SISTEMAS (COD_PROCESO_SISTEMA) ON DELETE CASCADE;

ALTER TABLE GRILLA_SELECCIONES ADD CONSTRAINT FK_GRILLA_SELECCIONES_USU_CREA
  FOREIGN KEY (COD_USUARIO_CREA) REFERENCES USUARIOS (COD_USUARIO);

ALTER TABLE GRILLA_SELECCIONES ADD CONSTRAINT FK_GRILLA_SELECCIONES_USU_MOD
  FOREIGN KEY (COD_USUARIO_MODIFICA) REFERENCES USUARIOS (COD_USUARIO);

CREATE UNIQUE INDEX UQ_GRILLA_SELECCIONES_NOMBRE ON GRILLA_SELECCIONES
  COMPUTED BY (CAST(COD_PROCESO_SISTEMA AS VARCHAR(12)) || '|' || UPPER(CONTROL_GRILLA) || '|'
    || UPPER(TRIM(NOMBRE)));

CREATE TABLE DET_GRILLA_SELECCIONES (
    COD_GRILLA_SELECCION INTEGER NOT NULL,
    VALOR BIGINT NOT NULL,
    CONSTRAINT PK_DET_GRILLA_SELECCIONES PRIMARY KEY (COD_GRILLA_SELECCION, VALOR)
);

ALTER TABLE DET_GRILLA_SELECCIONES ADD CONSTRAINT FK_DET_GRILLA_SELECCIONES
  FOREIGN KEY (COD_GRILLA_SELECCION) REFERENCES GRILLA_SELECCIONES (COD_GRILLA_SELECCION) ON DELETE CASCADE;

/* ===================================================================== 
   02-prv-set-det-grilla-seleccion.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.2 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.2
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PRV_SET_DET_GRILLA_SELECCION (privado, lo llaman PROC_INS_GRILLA_SELECCION y PROC_MOD_GRILLA_SELECCION)
  Requiere: script 01 (DET_GRILLA_SELECCIONES).
  Inverso (antes de borrar las tablas del script 01, despues de borrar los scripts 03 y 04):
    DROP PROCEDURE PRV_SET_DET_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_SET_DET_GRILLA_SELECCION (
    P_COD_GRILLA_SELECCION INTEGER,
    P_VALORES BLOB SUB_TYPE TEXT
)
AS
BEGIN
  /*
    Nombre: PRV_SET_DET_GRILLA_SELECCION
    Descripcion: Reemplaza el detalle de una seleccion guardada de grilla por los valores recibidos
      (claves numericas separadas por '|'). Descarta valores vacios y repetidos.
    Precondiciones: P_COD_GRILLA_SELECCION existe en GRILLA_SELECCIONES y P_VALORES tiene al menos un valor
      numerico (lo validan PROC_INS_GRILLA_SELECCION / PROC_MOD_GRILLA_SELECCION).
    Postcondiciones: DET_GRILLA_SELECCIONES de esa seleccion queda exactamente con los valores de P_VALORES.
      Un valor no numerico levanta el error de conversion de Firebird y deja la transaccion sin cambios.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  DELETE FROM DET_GRILLA_SELECCIONES D
  WHERE D.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;

  INSERT INTO DET_GRILLA_SELECCIONES (COD_GRILLA_SELECCION, VALOR)
  SELECT DISTINCT :P_COD_GRILLA_SELECCION, CAST(TRIM(CAST(S.PART AS VARCHAR(30))) AS BIGINT)
  FROM SPLIT_STRING2(:P_VALORES, '|') S
  WHERE TRIM(CAST(S.PART AS VARCHAR(30))) <> '';
END^

SET TERM ; ^

/* ===================================================================== 
   03-proc-ins-grilla-seleccion.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.3 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.3
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_INS_GRILLA_SELECCION (publico, expuesto por el webservice del mismo nombre - boton "Guardar como")
  Requiere: scripts 01 y 02.
  Inverso (antes de borrar el script 02):
    DROP PROCEDURE PROC_INS_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_GRILLA_SELECCION (
    P_NOMBRE VARCHAR(100),
    P_COD_PROCESO_SISTEMA INTEGER,
    P_CONTROL_GRILLA VARCHAR(50),
    P_COD_USUARIO INTEGER,
    P_VALORES BLOB SUB_TYPE TEXT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_GRILLA_SELECCION INTEGER,
    NOMBRE VARCHAR(100)
)
AS
DECLARE VARIABLE CANT_VALORES INTEGER;
BEGIN
  /*
    Nombre: PROC_INS_GRILLA_SELECCION
    Descripcion: Crea una seleccion guardada de grilla (boton "Guardar como") con el nombre y las claves
      marcadas (P_VALORES, separadas por '|'). Valida nombre vacio, nombre repetido para el mismo formulario y
      control (sin distinguir mayusculas), datos de origen y que haya al menos un valor. Devuelve una fila con
      RESULTADO/MENSAJE_ERROR y el COD_GRILLA_SELECCION creado.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;
  COD_GRILLA_SELECCION = NULL;
  NOMBRE = NULLIF(TRIM(:P_NOMBRE), '');
  P_CONTROL_GRILLA = NULLIF(TRIM(:P_CONTROL_GRILLA), '');

  IF (:NOMBRE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese un nombre para la seleccion';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_PROCESO_SISTEMA IS NULL OR :P_CONTROL_GRILLA IS NULL OR :P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el formulario, la grilla o el usuario de la seleccion';
    SUSPEND;
    EXIT;
  END

  CANT_VALORES = 0;
  IF (:P_VALORES IS NOT NULL) THEN
    SELECT COUNT(*)
    FROM SPLIT_STRING2(:P_VALORES, '|') S
    WHERE TRIM(CAST(S.PART AS VARCHAR(30))) <> ''
    INTO :CANT_VALORES;

  IF (:CANT_VALORES = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos una fila de la grilla para guardar la seleccion';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS (
    SELECT 1
    FROM GRILLA_SELECCIONES G
    WHERE G.COD_PROCESO_SISTEMA = :P_COD_PROCESO_SISTEMA
      AND UPPER(G.CONTROL_GRILLA) = UPPER(:P_CONTROL_GRILLA)
      AND UPPER(TRIM(G.NOMBRE)) = UPPER(:NOMBRE))) THEN
  BEGIN
    MENSAJE_ERROR = 'Ya existe una seleccion con el nombre ' || :NOMBRE
      || '. Elija otro nombre, o carguela y use Guardar';
    SUSPEND;
    EXIT;
  END

  BEGIN
    COD_GRILLA_SELECCION = GEN_ID(GEN_GRILLA_SELECCIONES, 1);

    INSERT INTO GRILLA_SELECCIONES (
      COD_GRILLA_SELECCION, NOMBRE, COD_PROCESO_SISTEMA, CONTROL_GRILLA, COD_USUARIO_CREA, FECHA_HORA_ALTA)
    VALUES (
      :COD_GRILLA_SELECCION, :NOMBRE, :P_COD_PROCESO_SISTEMA, :P_CONTROL_GRILLA, :P_COD_USUARIO,
      CURRENT_TIMESTAMP);

    EXECUTE PROCEDURE PRV_SET_DET_GRILLA_SELECCION(:COD_GRILLA_SELECCION, :P_VALORES);

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    WHEN ANY DO
    BEGIN
      RESULTADO = 0;
      COD_GRILLA_SELECCION = NULL;
      MENSAJE_ERROR = 'No se pudo guardar la seleccion (SQLCODE ' || SQLCODE || ', GDSCODE ' || GDSCODE || ')';
    END
  END

  SUSPEND;
END^

SET TERM ; ^

/* ===================================================================== 
   04-proc-mod-grilla-seleccion.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.4 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.4
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_MOD_GRILLA_SELECCION (publico, expuesto por el webservice del mismo nombre - boton "Guardar")
  Requiere: scripts 01 y 02.
  Inverso (antes de borrar el script 02):
    DROP PROCEDURE PROC_MOD_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_MOD_GRILLA_SELECCION (
    P_COD_GRILLA_SELECCION INTEGER,
    P_COD_USUARIO INTEGER,
    P_VALORES BLOB SUB_TYPE TEXT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_GRILLA_SELECCION INTEGER,
    NOMBRE VARCHAR(100)
)
AS
DECLARE VARIABLE CANT_VALORES INTEGER;
BEGIN
  /*
    Nombre: PROC_MOD_GRILLA_SELECCION
    Descripcion: Reemplaza las claves de una seleccion guardada de grilla existente (boton "Guardar") por las
      marcadas (P_VALORES, separadas por '|'). Puede hacerlo cualquier usuario: conserva NOMBRE y
      COD_USUARIO_CREA y registra COD_USUARIO_MODIFICA / FECHA_HORA_MODIFICACION. Devuelve una fila con
      RESULTADO/MENSAJE_ERROR.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;
  COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;
  NOMBRE = NULL;

  IF (:P_COD_GRILLA_SELECCION IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Cargue una seleccion guardada para modificarla, o use Guardar como para crear una nueva';
    SUSPEND;
    EXIT;
  END

  SELECT G.NOMBRE
  FROM GRILLA_SELECCIONES G
  WHERE G.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION
  INTO :NOMBRE;

  IF (:NOMBRE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'La seleccion ' || :P_COD_GRILLA_SELECCION || ' no existe';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el usuario que modifica la seleccion';
    SUSPEND;
    EXIT;
  END

  CANT_VALORES = 0;
  IF (:P_VALORES IS NOT NULL) THEN
    SELECT COUNT(*)
    FROM SPLIT_STRING2(:P_VALORES, '|') S
    WHERE TRIM(CAST(S.PART AS VARCHAR(30))) <> ''
    INTO :CANT_VALORES;

  IF (:CANT_VALORES = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos una fila de la grilla para guardar la seleccion';
    SUSPEND;
    EXIT;
  END

  BEGIN
    UPDATE GRILLA_SELECCIONES G
    SET G.COD_USUARIO_MODIFICA = :P_COD_USUARIO,
        G.FECHA_HORA_MODIFICACION = CURRENT_TIMESTAMP
    WHERE G.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;

    EXECUTE PROCEDURE PRV_SET_DET_GRILLA_SELECCION(:P_COD_GRILLA_SELECCION, :P_VALORES);

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    WHEN ANY DO
    BEGIN
      RESULTADO = 0;
      MENSAJE_ERROR = 'No se pudo guardar la seleccion (SQLCODE ' || SQLCODE || ', GDSCODE ' || GDSCODE || ')';
    END
  END

  SUSPEND;
END^

SET TERM ; ^

/* ===================================================================== 
   05-proc-list-grilla-selecciones.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.5 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.5
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_GRILLA_SELECCIONES (DATASET del SELECT AJAX SEL_SELECCION; no se expone como webservice)
  Requiere: script 01.
  Inverso (antes de borrar las tablas del script 01):
    DROP PROCEDURE PROC_LIST_GRILLA_SELECCIONES;

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_GRILLA_SELECCIONES (
    P_COD_PROCESO_SISTEMA INTEGER,
    P_CONTROL_GRILLA VARCHAR(50)
)
RETURNS (
    COD_GRILLA_SELECCION INTEGER,
    NOMBRE VARCHAR(100),
    USUARIO_CREA VARCHAR(50),
    FECHA_HORA_ALTA TIMESTAMP,
    USUARIO_MODIFICA VARCHAR(50),
    FECHA_HORA_MODIFICACION TIMESTAMP
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_GRILLA_SELECCIONES
    Descripcion: Selecciones guardadas de una grilla (formulario + ID del control), de todos los usuarios,
      ordenadas por nombre. Alimenta el desplegable de selecciones guardadas.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  FOR
    SELECT G.COD_GRILLA_SELECCION, G.NOMBRE, UC.ALIAS, G.FECHA_HORA_ALTA, UM.ALIAS, G.FECHA_HORA_MODIFICACION
    FROM GRILLA_SELECCIONES G
    LEFT JOIN USUARIOS UC ON UC.COD_USUARIO = G.COD_USUARIO_CREA
    LEFT JOIN USUARIOS UM ON UM.COD_USUARIO = G.COD_USUARIO_MODIFICA
    WHERE G.COD_PROCESO_SISTEMA = :P_COD_PROCESO_SISTEMA
      AND UPPER(G.CONTROL_GRILLA) = UPPER(TRIM(:P_CONTROL_GRILLA))
    ORDER BY UPPER(G.NOMBRE)
    INTO :COD_GRILLA_SELECCION, :NOMBRE, :USUARIO_CREA, :FECHA_HORA_ALTA, :USUARIO_MODIFICA,
      :FECHA_HORA_MODIFICACION
  DO
    SUSPEND;
END^

SET TERM ; ^

/* ===================================================================== 
   06-proc-list-tipos-comp-egresos.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.6 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.6
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_TIPOS_COMP_EGRESOS (publico, expuesto por el webservice del mismo nombre - GRILLA_TIPOS_COMP)
  Requiere: script 01.
  Inverso (antes de borrar las tablas del script 01):
    DROP PROCEDURE PROC_LIST_TIPOS_COMP_EGRESOS;

  Archivo solo ASCII a proposito (base ISO8859_1): la categoria "Reversion de fondos" se excluye con
  STARTING WITH 'Reversi' (es la unica que empieza asi en Plenitud y en DESARROLLO).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_TIPOS_COMP_EGRESOS (
    P_COD_GRILLA_SELECCION INTEGER
)
RETURNS (
    COD_TIPO_COMPROBANTE INTEGER,
    DESCRIPCION VARCHAR(50),
    CATEGORIA VARCHAR(25),
    EMPRESA VARCHAR(50),
    SELECCIONADO SMALLINT
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_TIPOS_COMP_EGRESOS
    Descripcion: Tipos de comprobante con al menos un movimiento de fondos, de todas las empresas y sin la
      categoria "Reversion de fondos", para elegir cuales son egreso en abm/informe_egresos_motivo.
      SELECCIONADO = 1 si el tipo esta en DET_GRILLA_SELECCIONES de P_COD_GRILLA_SELECCION (con NULL, todos
      en 0). Ordenados por categoria y descripcion.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  FOR
    SELECT TC.COD_TIPO_COMPROBANTE, TC.DESCRIPCION, TC.TIPO_COMPROBANTE, E.RAZON_SOCIAL,
      IIF(EXISTS (
        SELECT 1
        FROM DET_GRILLA_SELECCIONES D
        WHERE D.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION
          AND D.VALOR = TC.COD_TIPO_COMPROBANTE), 1, 0)
    FROM TIPOS_COMPROBANTES TC
    LEFT JOIN EMPRESAS E ON E.COD_EMPRESA = TC.COD_EMPRESA
    WHERE COALESCE(TC.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
      AND EXISTS (
        SELECT 1
        FROM MOVIMIENTOS_FONDOS MF
        WHERE MF.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE)
    ORDER BY TC.TIPO_COMPROBANTE, TC.DESCRIPCION
    INTO :COD_TIPO_COMPROBANTE, :DESCRIPCION, :CATEGORIA, :EMPRESA, :SELECCIONADO
  DO
    SUSPEND;
END^

SET TERM ; ^

/* ===================================================================== 
   07-proc-list-egresos-motivo.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.7 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.7
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_EGRESOS_MOTIVO (publico, expuesto por el webservice del mismo nombre - GRILLA_EGRESOS)
  Requiere: TABLA_TEMPORAL_FILTRO / PROC_LLENAR_TABLA_TEMP_FILTRO (existentes, sin cambios).
  Inverso:
    DROP PROCEDURE PROC_LIST_EGRESOS_MOTIVO;

  Ajustado con el prechequeo en Plenitud (task 1.1, 2026-10-20): las retenciones son movimientos propios
  vinculados solo a la factura, asi que se informan por factura en la fila de su primer pago; no hay cuotas
  anuladas en pagos vigentes (se mantiene el filtro de ANULADO).

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes y motivos se redactaron sin acentos, y la
  categoria "Reversion de fondos" se excluye con STARTING WITH 'Reversi'.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EGRESOS_MOTIVO (
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_COD_EMPRESA INTEGER,
    P_FILTRO_TIPOS_COMP INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NRO_FILA INTEGER,
    COD_MOVIMIENTO_FONDO INTEGER,
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    TIPO_COMPROBANTE VARCHAR(50),
    MOTIVO VARCHAR(30),
    TERCERO VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    CONCEPTO VARCHAR(50),
    TOTAL_EGRESO DECIMAL(18,3),
    NRO_FACTURA VARCHAR(15),
    FECHA_FACTURA DATE,
    MONTO_APLICADO DECIMAL(18,3),
    RETENCION_FUENTE DECIMAL(18,3),
    RETENCION_ICA DECIMAL(18,3),
    RETENCION_IVA DECIMAL(18,3),
    EMPRESA VARCHAR(50)
)
AS
DECLARE VARIABLE COD_PROVEEDOR_MOV INTEGER;
DECLARE VARIABLE COD_CLIENTE_MOV INTEGER;
DECLARE VARIABLE COD_COMPROBANTE_FACTURA INTEGER;
DECLARE VARIABLE COD_PRIMER_PAGO INTEGER;
DECLARE VARIABLE FILAS_MOVIMIENTO INTEGER;
BEGIN
  /*
    Nombre: PROC_LIST_EGRESOS_MOTIVO
    Descripcion: Egresos (MOVIMIENTOS_FONDOS) de un periodo cuyos tipos de comprobante estan en
      P_FILTRO_TIPOS_COMP (TABLA_TEMPORAL_FILTRO), con el motivo de cada uno. Por movimiento gana la primera
      regla que devuelve filas:
        1. Cuotas aplicadas en CUOTAS_PROVEEDORES: una fila por factura cancelada ('Pago de factura'), con
           MONTO_APLICADO = suma de MONTO_PAGADO.
        2. Proveedor del movimiento ('Anticipo a proveedor') o cliente ('Pago a cliente').
        3. Terceros de las lineas al DEBE de DET_MOVIMIENTOS_FONDOS ('Tercero del detalle'), una fila por tercero.
        4. Ninguno de los anteriores ('Sin tercero'), con el CONCEPTO.
      Retenciones: en la regla 1, las de la factura (PROVEEDORES_RET_IVA_FUENTE de movimientos vigentes), solo
      si este movimiento es el primer pago de la factura (el vigente mas antiguo con cuotas de la factura que no
      es de retencion, sin importar periodo ni tipos marcados); si no, y en 2 a 4, van en 0. Excluye anulados,
      la categoria "Reversion de fondos" y los movimientos revertidos (COD_MOVIMIENTO_REVERTIDO de otro
      movimiento).
      P_COD_EMPRESA NULL o -1 = todas (TIPOS_COMPROBANTES.COD_EMPRESA). Si un filtro es invalido devuelve una
      sola fila con RESULTADO = 0 y MENSAJE_ERROR. Alimenta GRILLA_EGRESOS de abm/informe_egresos_motivo.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;

  IF (:P_FECHA_DESDE IS NULL OR :P_FECHA_HASTA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese la fecha desde y la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    MENSAJE_ERROR = 'La fecha desde no puede ser posterior a la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FILTRO_TIPOS_COMP IS NULL OR NOT EXISTS (
    SELECT 1 FROM TABLA_TEMPORAL_FILTRO F WHERE F.FILTRO = :P_FILTRO_TIPOS_COMP)) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos un tipo de comprobante en la grilla';
    SUSPEND;
    EXIT;
  END

  P_COD_EMPRESA = NULLIF(:P_COD_EMPRESA, -1);
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  NRO_FILA = 0;

  FOR
    SELECT MF.COD_MOVIMIENTO_FONDO, CAST(MF.FECHA AS DATE),
      COALESCE(MF.NRO_COMPROBANTE, MF.NRO_COMPROBANTE_FONDO),
      TC.DESCRIPCION, MF.CONCEPTO, MF.TOTAL, E.RAZON_SOCIAL, MF.COD_PROVEEDOR, MF.COD_CLIENTE
    FROM MOVIMIENTOS_FONDOS MF
    INNER JOIN TABLA_TEMPORAL_FILTRO FT ON FT.FILTRO = :P_FILTRO_TIPOS_COMP
      AND FT.CLAVE_UNICA = MF.COD_TIPO_COMPROBANTE
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = MF.COD_TIPO_COMPROBANTE
    LEFT JOIN EMPRESAS E ON E.COD_EMPRESA = TC.COD_EMPRESA
    WHERE MF.FECHA >= :P_FECHA_DESDE
      AND MF.FECHA < DATEADD(1 DAY TO :P_FECHA_HASTA)
      AND MF.ANULADO = 0
      AND COALESCE(TC.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
      AND COALESCE(TC.COD_EMPRESA, -1) = COALESCE(:P_COD_EMPRESA, TC.COD_EMPRESA, -1)
      AND NOT EXISTS (
        SELECT 1
        FROM MOVIMIENTOS_FONDOS R
        WHERE R.COD_MOVIMIENTO_REVERTIDO = MF.COD_MOVIMIENTO_FONDO)
    ORDER BY MF.FECHA, 3, MF.COD_MOVIMIENTO_FONDO
    INTO :COD_MOVIMIENTO_FONDO, :FECHA, :NRO_COMPROBANTE, :TIPO_COMPROBANTE, :CONCEPTO, :TOTAL_EGRESO,
      :EMPRESA, :COD_PROVEEDOR_MOV, :COD_CLIENTE_MOV
  DO
  BEGIN
    FILAS_MOVIMIENTO = 0;

    /* 1. Facturas canceladas por el movimiento */
    MOTIVO = 'Pago de factura';
    FOR
      SELECT CR.COD_COMPROBANTE_PROVEEDOR, F.NRO_COMPROBANTE, F.FECHA, P.RAZON_SOCIAL, P.CUIT,
        SUM(CP.MONTO_PAGADO)
      FROM CUOTAS_PROVEEDORES CP
      INNER JOIN CREDITOS_PROVEEDORES CR ON CR.COD_CREDITO_PROVEEDOR = CP.COD_CREDITO_PROVEEDOR
      LEFT JOIN COMPROBANTES_PROVEEDORES F ON F.COD_COMPROBANTE_PROVEEDOR = CR.COD_COMPROBANTE_PROVEEDOR
      LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = COALESCE(F.COD_PROVEEDOR, CR.COD_PROVEEDOR)
      WHERE CP.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
        AND COALESCE(CP.ANULADO, 0) = 0
      GROUP BY 1, 2, 3, 4, 5
      ORDER BY 3, 2
      INTO :COD_COMPROBANTE_FACTURA, :NRO_FACTURA, :FECHA_FACTURA, :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
    DO
    BEGIN
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;
      COD_PRIMER_PAGO = NULL;

      /* Primer pago de la factura: movimiento vigente mas antiguo con cuotas de la factura que no es de
         retencion (las retenciones son movimientos propios, vinculados al pago solo por la factura) */
      IF (:COD_COMPROBANTE_FACTURA IS NOT NULL) THEN
        SELECT FIRST 1 PM.COD_MOVIMIENTO_FONDO
        FROM CREDITOS_PROVEEDORES PCR
        INNER JOIN CUOTAS_PROVEEDORES PC ON PC.COD_CREDITO_PROVEEDOR = PCR.COD_CREDITO_PROVEEDOR
        INNER JOIN MOVIMIENTOS_FONDOS PM ON PM.COD_MOVIMIENTO_FONDO = PC.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES PT ON PT.COD_TIPO_COMPROBANTE = PM.COD_TIPO_COMPROBANTE
        WHERE PCR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND COALESCE(PC.ANULADO, 0) = 0
          AND PM.ANULADO = 0
          AND COALESCE(PT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND NOT EXISTS (
            SELECT 1 FROM MOVIMIENTOS_FONDOS PR2 WHERE PR2.COD_MOVIMIENTO_REVERTIDO = PM.COD_MOVIMIENTO_FONDO)
          AND NOT EXISTS (
            SELECT 1 FROM PROVEEDORES_RET_IVA_FUENTE PRT WHERE PRT.COD_MOVIMIENTO_FONDO = PM.COD_MOVIMIENTO_FONDO)
        ORDER BY PM.FECHA, PM.COD_MOVIMIENTO_FONDO
        INTO :COD_PRIMER_PAGO;

      IF (:COD_PRIMER_PAGO = :COD_MOVIMIENTO_FONDO) THEN
        SELECT COALESCE(SUM(PR.RETENCION_FUENTE), 0), COALESCE(SUM(PR.RETENCION_ICA), 0),
          COALESCE(SUM(PR.RETENCION_IVA), 0)
        FROM PROVEEDORES_RET_IVA_FUENTE PR
        INNER JOIN MOVIMIENTOS_FONDOS RM ON RM.COD_MOVIMIENTO_FONDO = PR.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES RT ON RT.COD_TIPO_COMPROBANTE = RM.COD_TIPO_COMPROBANTE
        WHERE PR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND RM.ANULADO = 0
          AND COALESCE(RT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND NOT EXISTS (
            SELECT 1 FROM MOVIMIENTOS_FONDOS RR WHERE RR.COD_MOVIMIENTO_REVERTIDO = RM.COD_MOVIMIENTO_FONDO)
        INTO :RETENCION_FUENTE, :RETENCION_ICA, :RETENCION_IVA;

      NRO_FILA = :NRO_FILA + 1;
      FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
      SUSPEND;
    END

    IF (:FILAS_MOVIMIENTO = 0) THEN
    BEGIN
      NRO_FACTURA = NULL;
      FECHA_FACTURA = NULL;
      TERCERO = NULL;
      NRO_DOCUMENTO = NULL;

      /* Sin factura no hay retenciones que atribuir */
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;

      IF (:COD_PROVEEDOR_MOV IS NOT NULL) THEN
      BEGIN
        /* 2a. Proveedor del movimiento, sin facturas aplicadas */
        MOTIVO = 'Anticipo a proveedor';
        SELECT P.RAZON_SOCIAL, P.CUIT
        FROM PROVEEDORES P
        WHERE P.COD_PROVEEDOR = :COD_PROVEEDOR_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE IF (:COD_CLIENTE_MOV IS NOT NULL) THEN
      BEGIN
        /* 2b. Cliente del movimiento */
        MOTIVO = 'Pago a cliente';
        SELECT CL.NOMBRE, COALESCE(CL.CUIT, CL.NRO_DOCUMENTO)
        FROM CLIENTES CL
        WHERE CL.COD_CLIENTE = :COD_CLIENTE_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE
      BEGIN
        /* 3. Terceros de las lineas al DEBE */
        MOTIVO = 'Tercero del detalle';
        FOR
          SELECT COALESCE(NULLIF(TRIM(D.TERCERO), ''), P.RAZON_SOCIAL),
            COALESCE(NULLIF(TRIM(D.NRO_DOCUMENTO), ''), P.CUIT),
            SUM(D.DEBE)
          FROM DET_MOVIMIENTOS_FONDOS D
          LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = D.COD_PROVEEDOR
          WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
            AND D.DEBE > 0
            AND (NULLIF(TRIM(D.TERCERO), '') IS NOT NULL
              OR NULLIF(TRIM(D.NRO_DOCUMENTO), '') IS NOT NULL
              OR D.COD_PROVEEDOR IS NOT NULL)
          GROUP BY 1, 2
          ORDER BY 1, 2
          INTO :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
        DO
        BEGIN
          NRO_FILA = :NRO_FILA + 1;
          FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
          SUSPEND;
        END

        IF (:FILAS_MOVIMIENTO = 0) THEN
        BEGIN
          /* 4. Sin tercero: solo el concepto */
          MOTIVO = 'Sin tercero';
          TERCERO = NULL;
          NRO_DOCUMENTO = NULL;
          MONTO_APLICADO = :TOTAL_EGRESO;
          NRO_FILA = :NRO_FILA + 1;
          SUSPEND;
        END
      END
    END
  END
END^

SET TERM ; ^

/* ===================================================================== 
   08-proc-list-egresos-motivo-revertidos.sql
   ===================================================================== */
-- Change: amo-informe-egresos-motivo | Task: 2.9 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.9
  MODIFICA PROC_LIST_EGRESOS_MOTIVO (existente, creado por el script 07). Respaldo previo:
    rollback/08-proc-list-egresos-motivo-revertidos-rollback.sql
  Correccion: COD_MOVIMIENTO_REVERTIDO se informa en el movimiento ORIGINAL y apunta a su reversion (las
  reversiones lo tienen nulo). El 07 excluia 'los apuntados por otro' (= las reversiones) y dejaba pasar los
  pagos revertidos. Ahora: MF/PM/RM.COD_MOVIMIENTO_REVERTIDO IS NULL en el cursor principal, en el primer pago
  y en las retenciones de la factura. Verificado en DESARROLLO: P-0001-00800008 (1075051858) tiene
  COD_MOVIMIENTO_REVERTIDO = 1075051886 (R-0001-12345679), y ninguna reversion de la base lo tiene informado.

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EGRESOS_MOTIVO (
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_COD_EMPRESA INTEGER,
    P_FILTRO_TIPOS_COMP INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NRO_FILA INTEGER,
    COD_MOVIMIENTO_FONDO INTEGER,
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    TIPO_COMPROBANTE VARCHAR(50),
    MOTIVO VARCHAR(30),
    TERCERO VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    CONCEPTO VARCHAR(50),
    TOTAL_EGRESO DECIMAL(18,3),
    NRO_FACTURA VARCHAR(15),
    FECHA_FACTURA DATE,
    MONTO_APLICADO DECIMAL(18,3),
    RETENCION_FUENTE DECIMAL(18,3),
    RETENCION_ICA DECIMAL(18,3),
    RETENCION_IVA DECIMAL(18,3),
    EMPRESA VARCHAR(50)
)
AS
DECLARE VARIABLE COD_PROVEEDOR_MOV INTEGER;
DECLARE VARIABLE COD_CLIENTE_MOV INTEGER;
DECLARE VARIABLE COD_COMPROBANTE_FACTURA INTEGER;
DECLARE VARIABLE COD_PRIMER_PAGO INTEGER;
DECLARE VARIABLE FILAS_MOVIMIENTO INTEGER;
BEGIN
  /*
    Nombre: PROC_LIST_EGRESOS_MOTIVO
    Descripcion: Egresos (MOVIMIENTOS_FONDOS) de un periodo cuyos tipos de comprobante estan en
      P_FILTRO_TIPOS_COMP (TABLA_TEMPORAL_FILTRO), con el motivo de cada uno. Por movimiento gana la primera
      regla que devuelve filas:
        1. Cuotas aplicadas en CUOTAS_PROVEEDORES: una fila por factura cancelada ('Pago de factura'), con
           MONTO_APLICADO = suma de MONTO_PAGADO.
        2. Proveedor del movimiento ('Anticipo a proveedor') o cliente ('Pago a cliente').
        3. Terceros de las lineas al DEBE de DET_MOVIMIENTOS_FONDOS ('Tercero del detalle'), una fila por tercero.
        4. Ninguno de los anteriores ('Sin tercero'), con el CONCEPTO.
      Retenciones: en la regla 1, las de la factura (PROVEEDORES_RET_IVA_FUENTE de movimientos vigentes), solo
      si este movimiento es el primer pago de la factura (el vigente mas antiguo con cuotas de la factura que no
      es de retencion, sin importar periodo ni tipos marcados); si no, y en 2 a 4, van en 0. Excluye anulados,
      la categoria "Reversion de fondos" y los movimientos revertidos (COD_MOVIMIENTO_REVERTIDO informado: apunta a
      su reversion).
      P_COD_EMPRESA NULL o -1 = todas (TIPOS_COMPROBANTES.COD_EMPRESA). Si un filtro es invalido devuelve una
      sola fila con RESULTADO = 0 y MENSAJE_ERROR. Alimenta GRILLA_EGRESOS de abm/informe_egresos_motivo.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814): revertidos = COD_MOVIMIENTO_REVERTIDO informado
  */

  RESULTADO = 0;

  IF (:P_FECHA_DESDE IS NULL OR :P_FECHA_HASTA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese la fecha desde y la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    MENSAJE_ERROR = 'La fecha desde no puede ser posterior a la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FILTRO_TIPOS_COMP IS NULL OR NOT EXISTS (
    SELECT 1 FROM TABLA_TEMPORAL_FILTRO F WHERE F.FILTRO = :P_FILTRO_TIPOS_COMP)) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos un tipo de comprobante en la grilla';
    SUSPEND;
    EXIT;
  END

  P_COD_EMPRESA = NULLIF(:P_COD_EMPRESA, -1);
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  NRO_FILA = 0;

  FOR
    SELECT MF.COD_MOVIMIENTO_FONDO, CAST(MF.FECHA AS DATE),
      COALESCE(MF.NRO_COMPROBANTE, MF.NRO_COMPROBANTE_FONDO),
      TC.DESCRIPCION, MF.CONCEPTO, MF.TOTAL, E.RAZON_SOCIAL, MF.COD_PROVEEDOR, MF.COD_CLIENTE
    FROM MOVIMIENTOS_FONDOS MF
    INNER JOIN TABLA_TEMPORAL_FILTRO FT ON FT.FILTRO = :P_FILTRO_TIPOS_COMP
      AND FT.CLAVE_UNICA = MF.COD_TIPO_COMPROBANTE
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = MF.COD_TIPO_COMPROBANTE
    LEFT JOIN EMPRESAS E ON E.COD_EMPRESA = TC.COD_EMPRESA
    WHERE MF.FECHA >= :P_FECHA_DESDE
      AND MF.FECHA < DATEADD(1 DAY TO :P_FECHA_HASTA)
      AND MF.ANULADO = 0
      AND COALESCE(TC.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
      AND COALESCE(TC.COD_EMPRESA, -1) = COALESCE(:P_COD_EMPRESA, TC.COD_EMPRESA, -1)
      AND MF.COD_MOVIMIENTO_REVERTIDO IS NULL
    ORDER BY MF.FECHA, 3, MF.COD_MOVIMIENTO_FONDO
    INTO :COD_MOVIMIENTO_FONDO, :FECHA, :NRO_COMPROBANTE, :TIPO_COMPROBANTE, :CONCEPTO, :TOTAL_EGRESO,
      :EMPRESA, :COD_PROVEEDOR_MOV, :COD_CLIENTE_MOV
  DO
  BEGIN
    FILAS_MOVIMIENTO = 0;

    /* 1. Facturas canceladas por el movimiento */
    MOTIVO = 'Pago de factura';
    FOR
      SELECT CR.COD_COMPROBANTE_PROVEEDOR, F.NRO_COMPROBANTE, F.FECHA, P.RAZON_SOCIAL, P.CUIT,
        SUM(CP.MONTO_PAGADO)
      FROM CUOTAS_PROVEEDORES CP
      INNER JOIN CREDITOS_PROVEEDORES CR ON CR.COD_CREDITO_PROVEEDOR = CP.COD_CREDITO_PROVEEDOR
      LEFT JOIN COMPROBANTES_PROVEEDORES F ON F.COD_COMPROBANTE_PROVEEDOR = CR.COD_COMPROBANTE_PROVEEDOR
      LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = COALESCE(F.COD_PROVEEDOR, CR.COD_PROVEEDOR)
      WHERE CP.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
        AND COALESCE(CP.ANULADO, 0) = 0
      GROUP BY 1, 2, 3, 4, 5
      ORDER BY 3, 2
      INTO :COD_COMPROBANTE_FACTURA, :NRO_FACTURA, :FECHA_FACTURA, :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
    DO
    BEGIN
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;
      COD_PRIMER_PAGO = NULL;

      /* Primer pago de la factura: movimiento vigente mas antiguo con cuotas de la factura que no es de
         retencion (las retenciones son movimientos propios, vinculados al pago solo por la factura) */
      IF (:COD_COMPROBANTE_FACTURA IS NOT NULL) THEN
        SELECT FIRST 1 PM.COD_MOVIMIENTO_FONDO
        FROM CREDITOS_PROVEEDORES PCR
        INNER JOIN CUOTAS_PROVEEDORES PC ON PC.COD_CREDITO_PROVEEDOR = PCR.COD_CREDITO_PROVEEDOR
        INNER JOIN MOVIMIENTOS_FONDOS PM ON PM.COD_MOVIMIENTO_FONDO = PC.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES PT ON PT.COD_TIPO_COMPROBANTE = PM.COD_TIPO_COMPROBANTE
        WHERE PCR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND COALESCE(PC.ANULADO, 0) = 0
          AND PM.ANULADO = 0
          AND COALESCE(PT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND PM.COD_MOVIMIENTO_REVERTIDO IS NULL
          AND NOT EXISTS (
            SELECT 1 FROM PROVEEDORES_RET_IVA_FUENTE PRT WHERE PRT.COD_MOVIMIENTO_FONDO = PM.COD_MOVIMIENTO_FONDO)
        ORDER BY PM.FECHA, PM.COD_MOVIMIENTO_FONDO
        INTO :COD_PRIMER_PAGO;

      IF (:COD_PRIMER_PAGO = :COD_MOVIMIENTO_FONDO) THEN
        SELECT COALESCE(SUM(PR.RETENCION_FUENTE), 0), COALESCE(SUM(PR.RETENCION_ICA), 0),
          COALESCE(SUM(PR.RETENCION_IVA), 0)
        FROM PROVEEDORES_RET_IVA_FUENTE PR
        INNER JOIN MOVIMIENTOS_FONDOS RM ON RM.COD_MOVIMIENTO_FONDO = PR.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES RT ON RT.COD_TIPO_COMPROBANTE = RM.COD_TIPO_COMPROBANTE
        WHERE PR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND RM.ANULADO = 0
          AND COALESCE(RT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND RM.COD_MOVIMIENTO_REVERTIDO IS NULL
        INTO :RETENCION_FUENTE, :RETENCION_ICA, :RETENCION_IVA;

      NRO_FILA = :NRO_FILA + 1;
      FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
      SUSPEND;
    END

    IF (:FILAS_MOVIMIENTO = 0) THEN
    BEGIN
      NRO_FACTURA = NULL;
      FECHA_FACTURA = NULL;
      TERCERO = NULL;
      NRO_DOCUMENTO = NULL;

      /* Sin factura no hay retenciones que atribuir */
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;

      IF (:COD_PROVEEDOR_MOV IS NOT NULL) THEN
      BEGIN
        /* 2a. Proveedor del movimiento, sin facturas aplicadas */
        MOTIVO = 'Anticipo a proveedor';
        SELECT P.RAZON_SOCIAL, P.CUIT
        FROM PROVEEDORES P
        WHERE P.COD_PROVEEDOR = :COD_PROVEEDOR_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE IF (:COD_CLIENTE_MOV IS NOT NULL) THEN
      BEGIN
        /* 2b. Cliente del movimiento */
        MOTIVO = 'Pago a cliente';
        SELECT CL.NOMBRE, COALESCE(CL.CUIT, CL.NRO_DOCUMENTO)
        FROM CLIENTES CL
        WHERE CL.COD_CLIENTE = :COD_CLIENTE_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE
      BEGIN
        /* 3. Terceros de las lineas al DEBE */
        MOTIVO = 'Tercero del detalle';
        FOR
          SELECT COALESCE(NULLIF(TRIM(D.TERCERO), ''), P.RAZON_SOCIAL),
            COALESCE(NULLIF(TRIM(D.NRO_DOCUMENTO), ''), P.CUIT),
            SUM(D.DEBE)
          FROM DET_MOVIMIENTOS_FONDOS D
          LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = D.COD_PROVEEDOR
          WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
            AND D.DEBE > 0
            AND (NULLIF(TRIM(D.TERCERO), '') IS NOT NULL
              OR NULLIF(TRIM(D.NRO_DOCUMENTO), '') IS NOT NULL
              OR D.COD_PROVEEDOR IS NOT NULL)
          GROUP BY 1, 2
          ORDER BY 1, 2
          INTO :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
        DO
        BEGIN
          NRO_FILA = :NRO_FILA + 1;
          FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
          SUSPEND;
        END

        IF (:FILAS_MOVIMIENTO = 0) THEN
        BEGIN
          /* 4. Sin tercero: solo el concepto */
          MOTIVO = 'Sin tercero';
          TERCERO = NULL;
          NRO_DOCUMENTO = NULL;
          MONTO_APLICADO = :TOTAL_EGRESO;
          NRO_FILA = :NRO_FILA + 1;
          SUSPEND;
        END
      END
    END
  END
END^

SET TERM ; ^

