-- Change: amo-ticket-69365-precio-categoria-y-nichos-mant-criptas | Task: 1.4 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-26
/* ==========================================================================
   Change OpenSpec: amo-ticket-69365-precio-categoria-y-nichos-mant-criptas (tarea JKmate 6199,
                    TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Tipo:            correccion de datos, una sola vez (design.md, Decision 3). Aplicar DESPUES de
                    PROC_INS_MANT_CRIPTAS_MASIVO-v5.sql.

   Pasa a USAR_PRECIOS_CATEGORIA = 1 las configuraciones activas que genero el alta masiva (v1 a v4
   grababan 0), para que el proceso anual les cobre el importe de la categoria, como al resto de los
   mantenimientos. No toca fechas, importe, cuotas, CUOTAS_PERIODICAS_SERVICIOS ni
   CONFIG_CUOTAS_PER_FECHAIMPORTE.

   Alcance (todas las condiciones):
   - la configuracion tiene su aviso del alta masiva en MENSAJES_CLIENTES, con su codigo en el
     texto: 'Alta masiva de mantenimiento de cripta (configuracion N)' (mismo criterio que
     UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql);
   - FECHA_BAJA IS NULL (las dadas de baja no se cobran);
   - USAR_PRECIOS_CATEGORIA = 0. Esto hace idempotente el script: una segunda corrida no encuentra
     filas.

   Triggers/checks: CONFIG_CUOTAS_PERIODICAS no tiene triggers BEFORE/AFTER UPDATE propios
   (revisado 2026-10-13 en DESARROLLO). No cambia FECHA_BAJA ni COD_ESTADO_DEUDA.

   Rollback (NO ejecutar salvo que haya que revertir; correr antes de generar altas con la v5,
   porque la v5 tambien graba 1 y el inverso las incluiria):
   UPDATE CONFIG_CUOTAS_PERIODICAS C
   SET USAR_PRECIOS_CATEGORIA = 0
   WHERE C.FECHA_BAJA IS NULL
     AND C.USAR_PRECIOS_CATEGORIA = 1
     AND EXISTS (SELECT 1
                 FROM MENSAJES_CLIENTES M
                 WHERE M.COD_CLIENTE = C.COD_CLIENTE
                   AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                       'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');
   ========================================================================== */

/* 1) Control previo: configuraciones que se van a corregir (correr y guardar el resultado). */
SELECT C.COD_CONFIGURACION, C.COD_CLIENTE, C.COD_PROPUESTA, C.DESCRIPCION, C.FECHA_INICIO,
       C.IMPORTE, C.USAR_PRECIOS_CATEGORIA
FROM CONFIG_CUOTAS_PERIODICAS C
WHERE C.FECHA_BAJA IS NULL
  AND C.USAR_PRECIOS_CATEGORIA = 0
  AND EXISTS (SELECT 1
              FROM MENSAJES_CLIENTES M
              WHERE M.COD_CLIENTE = C.COD_CLIENTE
                AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                    'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');

/* 2) Correccion. */
UPDATE CONFIG_CUOTAS_PERIODICAS C
SET USAR_PRECIOS_CATEGORIA = 1
WHERE C.FECHA_BAJA IS NULL
  AND C.USAR_PRECIOS_CATEGORIA = 0
  AND EXISTS (SELECT 1
              FROM MENSAJES_CLIENTES M
              WHERE M.COD_CLIENTE = C.COD_CLIENTE
                AND CAST(SUBSTRING(M.MENSAJE FROM 1 FOR 100) AS VARCHAR(100)) =
                    'Alta masiva de mantenimiento de cripta (configuracion ' || C.COD_CONFIGURACION || ')');

/* 3) Control posterior: repetir el SELECT del paso 1; tiene que devolver 0 filas. */
