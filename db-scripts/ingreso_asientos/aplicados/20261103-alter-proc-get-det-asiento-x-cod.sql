-- Change: dm-ingreso-asientos-carga-grilla-detalle | Task: 1.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-03
/* ============================================================================
   Nombre:              alter-proc-get-det-asiento-x-cod.sql
   Descripcion:         PROC_GET_DET_ASIENTO_X_COD suma las columnas de salida
                        CUENTA (CUENTAS.DESCRIPCION), PROVEEDOR, EMPLEADO y
                        CLIENTE (LEFT JOIN: codigo NULL -> descripcion NULL),
                        para que abm/ingreso_asientos resuelva las descripciones
                        de todo el detalle en una sola llamada, en vez de 4
                        webservices por fila en completarGrillaDetAsientos().
                        Con COD_ASIENTO_ENTRA informado, el filtro pasa a ser
                        una igualdad directa (usa el indice de COD_ASIENTO); sin
                        el, se mantiene el filtro original con COALESCE.
   Ultima modificacion: 2026-11-03
   Change OpenSpec:     dm-ingreso-asientos-carga-grilla-detalle

   Firma: los parametros de entrada y las 7 columnas de salida existentes no
   cambian (ni nombre, ni tipo, ni orden); solo se agregan 4 columnas al final.
   Consumidores medidos con JKMT_DONDE_SE_USA: el browser Browser_asientos_nuevo
   (COD_FORMULARIO_BROWSER 1008439), sin link a ningun formulario ni referencias
   en JS en DESARROLLO ni en valles-unidos-test. Riesgo BAJO (columnas nuevas)
   / MEDIO (logica interna), mismo resultado para las columnas existentes.

   El texto de PROVEEDOR copia la expresion de PROC_GET_PROVEEDORES_X_COD
   (RAZON_SOCIAL | subcategoria | MP | COD); si ese SP cambia, revisar este.

   ROLLBACK: db-scripts/ingreso_asientos/rollback/
             alter-proc-get-det-asiento-x-cod-rollback.sql
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DET_ASIENTO_X_COD (
    COD_ASIENTO_ENTRA INTEGER,
    ITEM_ENTRA INTEGER
)
RETURNS (
    COD_ASIENTO INTEGER,
    COD_CUENTA INTEGER,
    ITEM INTEGER,
    DEBE NUMERIC(13, 3),
    HABER NUMERIC(13, 3),
    LEYENDA VARCHAR(50),
    CODIGO_DESCRIPCION VARCHAR(100),
    CUENTA VARCHAR(50),
    PROVEEDOR VARCHAR(250),
    EMPLEADO VARCHAR(100),
    CLIENTE VARCHAR(100)
)
AS
/* Nombre:              PROC_GET_DET_ASIENTO_X_COD
   Descripcion:         Detalle de un asiento (o de todos, sin COD_ASIENTO_ENTRA)
                        con las descripciones de cuenta, proveedor, empleado y
                        cliente de cada fila.
   Ultima modificacion: 2026-11-03 */
BEGIN
  IF (:COD_ASIENTO_ENTRA IS NOT NULL) THEN
  BEGIN
    FOR
       SELECT DA.COD_ASIENTO, DA.COD_CUENTA, DA.ITEM, DA.DEBE, DA.HABER, DA.LEYENDA,
              C.CODIGO_DESCRIPCION,
              C.DESCRIPCION,
              P.RAZON_SOCIAL || COALESCE(' | ' || SP.DESCRIPCION, '')
                             || COALESCE(' | MP: ' || P.MATRICULA_PROFESIONAL, '')
                             || COALESCE(' | COD: ' || P.COD_PROVEEDOR, ''),
              E.APELLIDO_NOMBRE,
              CL.NOMBRE
       FROM DET_ASIENTOS DA
       INNER JOIN CUENTAS C ON C.COD_CUENTA = DA.COD_CUENTA
       LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = DA.COD_PROVEEDOR
       LEFT JOIN SUBCATEGORIAS_PROVEEDORES SP
              ON SP.COD_SUBCATEGORIA_PROVEEDOR = P.COD_SUBCATEGORIA_PROVEEDOR
       LEFT JOIN EMPLEADOS E ON E.COD_EMPLEADO = DA.COD_EMPLEADO
       LEFT JOIN CLIENTES CL ON CL.COD_CLIENTE = DA.COD_CLIENTE
       WHERE DA.COD_ASIENTO = :COD_ASIENTO_ENTRA
       AND DA.ITEM = COALESCE(:ITEM_ENTRA, DA.ITEM)
       INTO :COD_ASIENTO, :COD_CUENTA, :ITEM, :DEBE, :HABER, :LEYENDA, :CODIGO_DESCRIPCION,
            :CUENTA, :PROVEEDOR, :EMPLEADO, :CLIENTE
    DO
    BEGIN
         SUSPEND;
    END
  END
  ELSE
  BEGIN
    FOR
       SELECT DA.COD_ASIENTO, DA.COD_CUENTA, DA.ITEM, DA.DEBE, DA.HABER, DA.LEYENDA,
              C.CODIGO_DESCRIPCION,
              C.DESCRIPCION,
              P.RAZON_SOCIAL || COALESCE(' | ' || SP.DESCRIPCION, '')
                             || COALESCE(' | MP: ' || P.MATRICULA_PROFESIONAL, '')
                             || COALESCE(' | COD: ' || P.COD_PROVEEDOR, ''),
              E.APELLIDO_NOMBRE,
              CL.NOMBRE
       FROM DET_ASIENTOS DA
       INNER JOIN CUENTAS C ON C.COD_CUENTA = DA.COD_CUENTA
       LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = DA.COD_PROVEEDOR
       LEFT JOIN SUBCATEGORIAS_PROVEEDORES SP
              ON SP.COD_SUBCATEGORIA_PROVEEDOR = P.COD_SUBCATEGORIA_PROVEEDOR
       LEFT JOIN EMPLEADOS E ON E.COD_EMPLEADO = DA.COD_EMPLEADO
       LEFT JOIN CLIENTES CL ON CL.COD_CLIENTE = DA.COD_CLIENTE
       WHERE DA.ITEM = COALESCE(:ITEM_ENTRA, DA.ITEM)
       INTO :COD_ASIENTO, :COD_CUENTA, :ITEM, :DEBE, :HABER, :LEYENDA, :CODIGO_DESCRIPCION,
            :CUENTA, :PROVEEDOR, :EMPLEADO, :CLIENTE
    DO
    BEGIN
         SUSPEND;
    END
  END
END^

SET TERM ; ^
