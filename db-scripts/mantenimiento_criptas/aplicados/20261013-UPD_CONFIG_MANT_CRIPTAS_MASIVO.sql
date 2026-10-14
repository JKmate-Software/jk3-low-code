-- Change: amo-ticket-69365-ajustes-mantenimiento-criptas | Task: 1.3 | Server: manual | Aplicado: 2026-10-13
/* ==========================================================================
   Change OpenSpec: amo-ticket-69365-ajustes-mantenimiento-criptas (tarea JKmate 6199, TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Tipo:            correccion de datos, una sola vez (design.md, Decision 3). Aplicar DESPUES de
                    PROC_INS_MANT_CRIPTAS_MASIVO-v4.sql.

   Corrige las configuraciones que genero el alta masiva v3 CON primer cargo, para que queden
   como las de la v4 y como las del alta individual: FECHA_INICIO = FECHA_CUOTA de su cuota 1 e
   IMPORTE = MONTO de su cuota 1. No toca cuotas, PRIMER_CUOTA ni CONFIG_CUOTAS_PER_FECHAIMPORTE
   (el precio anual de los anios siguientes sigue igual).

   Alcance (todas las condiciones):
   - la configuracion tiene su aviso del alta masiva en MENSAJES_CLIENTES, con su codigo en el
     texto: 'Alta masiva de mantenimiento de cripta (configuracion N)';
   - FECHA_INICIO = PRIMER_CUOTA: el valor que grabo la v3, sin cambios posteriores. Esto hace
     idempotente el script (una segunda corrida no encuentra filas);
   - tiene la cuota 1, pago 1, no anulada. Las de "Iniciar el anio siguiente" no tienen cuota y ya
     cumplen la regla nueva.

   Triggers/checks revisados (DESARROLLO, 2026-10-13): CONFIG_CUOTAS_PERIODICAS no tiene triggers
   BEFORE/AFTER UPDATE propios. El CHECK de FECHA_BAJA vs. estado de deuda no se afecta (no cambia
   ni FECHA_BAJA ni COD_ESTADO_DEUDA).
   ========================================================================== */

/* 1) Control previo: configuraciones que se van a corregir (correr y guardar el resultado). */
SELECT C.COD_CONFIGURACION, C.COD_CLIENTE, C.COD_PROPUESTA, C.DESCRIPCION,
       C.FECHA_INICIO, C.IMPORTE, CP.FECHA_CUOTA AS FECHA_INICIO_NUEVA, CP.MONTO AS IMPORTE_NUEVO
FROM CONFIG_CUOTAS_PERIODICAS C
INNER JOIN CUOTAS_PERIODICAS CP
        ON CP.COD_CONFIGURACION = C.COD_CONFIGURACION AND CP.CUOTA = 1 AND CP.PAGO = 1
       AND CP.ANULADO = 0
WHERE C.FECHA_INICIO = C.PRIMER_CUOTA
  AND EXISTS (SELECT 1
              FROM MENSAJES_CLIENTES M
              WHERE M.COD_CLIENTE = C.COD_CLIENTE
                AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                    'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');

/* 2) Correccion. */
UPDATE CONFIG_CUOTAS_PERIODICAS C
SET FECHA_INICIO = (SELECT CP.FECHA_CUOTA
                    FROM CUOTAS_PERIODICAS CP
                    WHERE CP.COD_CONFIGURACION = C.COD_CONFIGURACION
                      AND CP.CUOTA = 1 AND CP.PAGO = 1 AND CP.ANULADO = 0),
    IMPORTE      = (SELECT CP.MONTO
                    FROM CUOTAS_PERIODICAS CP
                    WHERE CP.COD_CONFIGURACION = C.COD_CONFIGURACION
                      AND CP.CUOTA = 1 AND CP.PAGO = 1 AND CP.ANULADO = 0)
WHERE C.FECHA_INICIO = C.PRIMER_CUOTA
  AND EXISTS (SELECT 1
              FROM CUOTAS_PERIODICAS CP
              WHERE CP.COD_CONFIGURACION = C.COD_CONFIGURACION
                AND CP.CUOTA = 1 AND CP.PAGO = 1 AND CP.ANULADO = 0)
  AND EXISTS (SELECT 1
              FROM MENSAJES_CLIENTES M
              WHERE M.COD_CLIENTE = C.COD_CLIENTE
                AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                    'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');

/* 3) Control posterior: repetir el SELECT del paso 1; tiene que devolver 0 filas. */

/* Rollback (NO ejecutar salvo que haya que revertir; correr antes de volver a la v3 del SP):
UPDATE CONFIG_CUOTAS_PERIODICAS C
SET FECHA_INICIO = C.PRIMER_CUOTA,
    IMPORTE      = (SELECT F.IMPORTE
                    FROM CONFIG_CUOTAS_PER_FECHAIMPORTE F
                    WHERE F.COD_CONFIGURACION = C.COD_CONFIGURACION
                      AND F.FECHA_DESDE = C.PRIMER_CUOTA)
WHERE C.FECHA_INICIO <> C.PRIMER_CUOTA
  AND EXISTS (SELECT 1
              FROM MENSAJES_CLIENTES M
              WHERE M.COD_CLIENTE = C.COD_CLIENTE
                AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                    'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');
*/
