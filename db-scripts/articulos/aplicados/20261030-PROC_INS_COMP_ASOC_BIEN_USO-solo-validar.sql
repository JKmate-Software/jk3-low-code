-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.10 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-30
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.10 | Tarea D-6396 / Ticket #74905
-- DESTRUCTIVO: CREATE OR ALTER de un SP existente (creado por este change en la task 1.8). Respaldo previo:
--   rollback/PROC_INS_COMP_ASOC_BIEN_USO-rollback.sql
-- Cambia la firma: nuevo parametro P_SOLO_VALIDAR al final (agregarlo al webservice homonimo en la
-- task 2.4). Con P_SOLO_VALIDAR = 1 hace solo la pasada de validacion, sin exigir que el bien exista
-- (en el alta todavia no existe) y sin tocar la tabla: abm/articulos lo llama desde verificarCampos para
-- frenar el guardado del articulo antes de grabarlo. Con 0 o NULL se comporta igual que antes.
-- Consumidores: solo abm/articulos (webservice PROC_INS_COMP_ASOC_BIEN_USO, FORM_SCRIPTS).

SET TERM ^ ;

/*
  Nombre: PROC_INS_COMP_ASOC_BIEN_USO
  Descripcion: Reemplaza los comprobantes asociados a la compra de un bien de uso
               (BIENES_USO_COMP_ASOCIADOS) por los que llegan en P_DATOS, desde la grilla
               grillaComprobantesAsociados de abm/articulos.
               P_DATOS: una fila por registro, separadas por ASCII 30; campos separados por ASCII 31,
               en este orden: COD_COMPROBANTE_PROVEEDOR, ORDEN (vacio = comprobante completo), MONTO
               (punto decimal, sin separador de miles), OBSERVACIONES. P_DATOS vacio = el bien queda
               sin comprobantes asociados.
               Dos pasadas: primero valida todas las filas (comprobante existente y no anulado, linea
               existente si viene ORDEN, MONTO > 0, sin repetir comprobante + orden y sin mezclar en el
               mismo bien el comprobante completo con una de sus lineas); ante el primer error devuelve
               RESULTADO = 0 sin tocar la tabla. Despues borra las filas del bien e inserta las
               recibidas. Un mismo comprobante o linea puede estar en otros bienes.
               P_SOLO_VALIDAR = 1: solo la primera pasada (no exige que el bien exista ni graba).
               Publico (lo invoca el webservice homonimo): contrato RESULTADO / MENSAJE_ERROR.
  Ultima modificacion: 2026-10-30 - Tarea D-6396 (ticket #74905): parametro P_SOLO_VALIDAR.
*/
CREATE OR ALTER PROCEDURE PROC_INS_COMP_ASOC_BIEN_USO (
    P_COD_BIEN_USO VARCHAR(50),
    P_DATOS BLOB SUB_TYPE 1,
    P_SOLO_VALIDAR SMALLINT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
  DECLARE VARIABLE V_FILA VARCHAR(32000);
  DECLARE VARIABLE V_RESTO VARCHAR(32000);
  DECLARE VARIABLE V_SEP CHAR(1);
  DECLARE VARIABLE V_FIN_FILA CHAR(1);
  DECLARE VARIABLE V_POS INTEGER;
  DECLARE VARIABLE V_NRO_FILA INTEGER;
  DECLARE VARIABLE V_COD_COMPROBANTE INTEGER;
  DECLARE VARIABLE V_ORDEN INTEGER;
  DECLARE VARIABLE V_MONTO NUMERIC(18, 2);
  DECLARE VARIABLE V_OBSERVACIONES VARCHAR(1000);
  DECLARE VARIABLE V_ANULADO SMALLINT;
  DECLARE VARIABLE V_CLAVE VARCHAR(30);
  DECLARE VARIABLE V_CLAVE_COMP VARCHAR(30);
  DECLARE VARIABLE V_VISTOS BLOB SUB_TYPE 1;
  DECLARE VARIABLE V_ENTEROS BLOB SUB_TYPE 1;
  DECLARE VARIABLE V_CON_LINEA BLOB SUB_TYPE 1;
  DECLARE VARIABLE V_PASADA SMALLINT;
  DECLARE VARIABLE V_ULTIMA_PASADA SMALLINT;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  V_SEP = ASCII_CHAR(31);
  V_FIN_FILA = ASCII_CHAR(30);
  V_ULTIMA_PASADA = 2;
  IF (COALESCE(:P_SOLO_VALIDAR, 0) = 1) THEN
    V_ULTIMA_PASADA = 1;

  IF (V_ULTIMA_PASADA = 2) THEN
  BEGIN
    IF (TRIM(COALESCE(:P_COD_BIEN_USO, '')) = '') THEN
    BEGIN
      MENSAJE_ERROR = 'No se informo el bien de uso.';
      SUSPEND;
      EXIT;
    END

    IF (NOT EXISTS (SELECT 1 FROM BIENES_USO WHERE COD_BIEN_USO = :P_COD_BIEN_USO)) THEN
    BEGIN
      MENSAJE_ERROR = 'El bien de uso ' || :P_COD_BIEN_USO || ' no existe.';
      SUSPEND;
      EXIT;
    END
  END

  /* Pasada 1: validar. Pasada 2 (salvo P_SOLO_VALIDAR = 1): borrar e insertar. */
  V_PASADA = 1;
  WHILE (V_PASADA <= V_ULTIMA_PASADA) DO
  BEGIN
    IF (V_PASADA = 2) THEN
      DELETE FROM BIENES_USO_COMP_ASOCIADOS WHERE COD_BIEN_USO = :P_COD_BIEN_USO;

    V_NRO_FILA = 0;
    V_VISTOS = '|';
    V_ENTEROS = '|';
    V_CON_LINEA = '|';

    FOR
      SELECT PART FROM SPLIT_STRING_DELIMITADOR(:P_DATOS, :V_FIN_FILA, '')
      INTO :V_FILA
    DO
    BEGIN
      IF (COALESCE(:V_FILA, '') <> '') THEN
      BEGIN
        V_NRO_FILA = V_NRO_FILA + 1;
        V_RESTO = V_FILA || V_SEP;

        /* Campo 1: COD_COMPROBANTE_PROVEEDOR */
        V_POS = POSITION(V_SEP IN V_RESTO);
        V_COD_COMPROBANTE = CAST(NULLIF(TRIM(SUBSTRING(V_RESTO FROM 1 FOR V_POS - 1)), '') AS INTEGER);
        V_RESTO = SUBSTRING(V_RESTO FROM V_POS + 1);
        /* Campo 2: ORDEN (vacio = comprobante completo) */
        V_POS = POSITION(V_SEP IN V_RESTO);
        V_ORDEN = CAST(NULLIF(TRIM(SUBSTRING(V_RESTO FROM 1 FOR V_POS - 1)), '') AS INTEGER);
        V_RESTO = SUBSTRING(V_RESTO FROM V_POS + 1);
        /* Campo 3: MONTO */
        V_POS = POSITION(V_SEP IN V_RESTO);
        V_MONTO = CAST(NULLIF(TRIM(SUBSTRING(V_RESTO FROM 1 FOR V_POS - 1)), '') AS NUMERIC(18, 2));
        V_RESTO = SUBSTRING(V_RESTO FROM V_POS + 1);
        /* Campo 4: OBSERVACIONES (el resto, sin el separador agregado al final) */
        V_OBSERVACIONES = NULLIF(SUBSTRING(V_RESTO FROM 1 FOR CHAR_LENGTH(V_RESTO) - 1), '');

        IF (V_PASADA = 1) THEN
        BEGIN
          V_ANULADO = NULL;
          SELECT P.ANULADO
          FROM COMPROBANTES_PROVEEDORES P
          WHERE P.COD_COMPROBANTE_PROVEEDOR = :V_COD_COMPROBANTE
          INTO :V_ANULADO;

          V_CLAVE_COMP = '|' || COALESCE(V_COD_COMPROBANTE, '') || '|';
          V_CLAVE = '|' || COALESCE(V_COD_COMPROBANTE, '') || '-' || COALESCE(V_ORDEN, '') || '|';

          IF (V_COD_COMPROBANTE IS NULL OR V_ANULADO IS NULL) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': el comprobante no existe.';
          ELSE IF (V_ANULADO <> 0) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': el comprobante esta anulado.';
          ELSE IF (V_ORDEN IS NOT NULL AND NOT EXISTS (
                     SELECT 1 FROM DET_COMPROBANTES_PROVEEDORES D
                     WHERE D.COD_COMPROBANTE_PROVEEDOR = :V_COD_COMPROBANTE AND D.ORDEN = :V_ORDEN)) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': la linea del comprobante no existe.';
          ELSE IF (COALESCE(V_MONTO, 0) <= 0) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': el monto debe ser mayor que 0.';
          ELSE IF (POSITION(V_CLAVE IN V_VISTOS) > 0) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': el comprobante o la linea esta repetido.';
          ELSE IF ((V_ORDEN IS NULL AND POSITION(V_CLAVE_COMP IN V_CON_LINEA) > 0)
                OR (V_ORDEN IS NOT NULL AND POSITION(V_CLAVE_COMP IN V_ENTEROS) > 0)) THEN
            MENSAJE_ERROR = 'Fila ' || V_NRO_FILA || ': el comprobante ya esta asociado completo y por linea; '
                            || 'elegir una de las dos formas.';

          IF (MENSAJE_ERROR IS NOT NULL) THEN
          BEGIN
            SUSPEND;
            EXIT;
          END

          V_VISTOS = V_VISTOS || SUBSTRING(V_CLAVE FROM 2);
          IF (V_ORDEN IS NULL) THEN
            V_ENTEROS = V_ENTEROS || SUBSTRING(V_CLAVE_COMP FROM 2);
          ELSE
            V_CON_LINEA = V_CON_LINEA || SUBSTRING(V_CLAVE_COMP FROM 2);
        END
        ELSE
        BEGIN
          INSERT INTO BIENES_USO_COMP_ASOCIADOS (
            COD_BIEN_USO, COD_COMPROBANTE_PROVEEDOR, ORDEN, MONTO, OBSERVACIONES
          )
          VALUES (
            :P_COD_BIEN_USO, :V_COD_COMPROBANTE, :V_ORDEN, :V_MONTO, :V_OBSERVACIONES
          );
        END
      END
    END

    V_PASADA = V_PASADA + 1;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
