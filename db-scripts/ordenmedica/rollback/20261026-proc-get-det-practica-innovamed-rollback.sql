-- Rollback de: db-scripts/ordenmedica/pendientes/proc-get-det-practica-innovamed.sql
-- Change: gr-ordenmedica-innovamed-practica | Tarea JKmate #6466
-- Estado previo de PROC_GET_DET_PRACTICA_INNOVAMED (ejemplo fijo), extraído con extract_ddl el 2026-10-26.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DET_PRACTICA_INNOVAMED (
    P_COD_PRACTICA_MEDICA INTEGER
)
RETURNS (
    ID_PRACTICA INTEGER,
    NOMBRE VARCHAR(200),
    CODIGO VARCHAR(200),
    CATEGORIA VARCHAR(200),
    CANTIDAD INTEGER,
    DIAGNOSTICO VARCHAR(500),
    CODIGO_DIAGNOSTICO VARCHAR(10),
    OBSERVACIONES VARCHAR(200)
)
AS
BEGIN
    /* ===== EJEMPLO HARDCODEADO: una fila por práctica (SUSPEND por fila) ===== */

    ID_PRACTICA        = 101;
    NOMBRE             = 'FISIO-KINESIOTERAPIA LASER MAGNETOTERAPIA';
    CODIGO             = NULL;
    CATEGORIA          = NULL;
    CANTIDAD           = 3;
    DIAGNOSTICO        = '';
    CODIGO_DIAGNOSTICO = '';
    OBSERVACIONES      = '';
    SUSPEND;

    /* Segunda práctica de ejemplo (descomentar con un id válido de Innovamed)  */
    ID_PRACTICA        = 2;
    NOMBRE             = 'ecodoppler transcraneal';
    CODIGO             = NULL;
    CATEGORIA          = 'Ecografía';
    CANTIDAD           = 1;
    DIAGNOSTICO        = 'Dolor de cabeza';
    CODIGO_DIAGNOSTICO = 'R51';
    OBSERVACIONES      = NULL;
    SUSPEND;

END^

SET TERM ; ^
