-- Ticket JKmate #75611 (seguimiento) | Correccion de datos puntual en PLENITUD PRODUCCION (plenitud-prod).
-- Lo corre el desarrollador a mano, con su ok. No es parte de db-scripts/ (que se aplica solo en DESARROLLO).
--
-- Motivo: las OC del circuito 27 "Compras Servicios" (63 -> 32, sin paso de autorizacion) no las carga
-- abm/ordenescompra: las genera abm/reasignar_articulos (boton guardar -> webservice Insertar_Orden_Serv_Sep ->
-- PROC_GENE_ORDENES_SERV_SEP_JK3, observaciones "ORDEN GENERADA DESDE SERVICIO SEPELIO..."). Ese SP nunca graba
-- DET_COMPROBANTES_PROVEEDORES.COD_USUARIO_AUTORIZO, y PROC_DET_REM_CIRCUITOS_COMPRAS lo exige: "Circuitos posibles"
-- (LIST_CIRCUITOS_PENDIENTES, que no lo pide) las lista, pero la remision vuelve vacia y muestra
-- "No hay ordenes de compra pendientes de remitir para el perfil y filtro seleccionados."
-- La marca AUTORIZA_AUTOMATICO del ticket #75576 no alcanza: solo la mira PROC_INSERT_DET_NOTAS_PEDIDOS.
-- La correccion de fondo es el SP (change aparte); esto deja los renglones ya generados como los habria dejado la
-- autorizacion automatica: COD_USUARIO_AUTORIZO = quien genero la OC, FECHA_HORA_AUTORIZO = fecha/hora del paso 63.
--
-- Criterio (no es una lista fija: mientras no se corrija el SP se siguen generando OC asi):
--   OC "ORDEN GENERADA DESDE SERVICIO SEPELIO", circuito modelo 27 abierto con paso 63 en el historial,
--   ANULADO 0, sin remitir ni rechazar, renglon con CANTIDAD_PENDIENTE > 0 y sin COD_USUARIO_AUTORIZO,
--   y SOLO si quien la genero tiene AUTORIZA_AUTOMATICO = 1 en su estacion del proceso de la OC (63) y la sucursal
--   (la misma regla que va a aplicar el SP corregido).
--
-- Estado previo (leido en plenitud-prod el 2026-12-03):
--   111 OC / 111 renglones, todas de MDAVID (2326), sucursal 1, COD_PROCESO_SISTEMA 63,
--   COD_COMPROBANTE_PROVEEDOR 103257..103381, FECHA_HORA_AUTORIZO NULL en todos.
--   MDAVID tiene AUTORIZA_AUTOMATICO = 1 en el proceso 63, sucursal 1 (las 111 cumplen la regla).
--   Las 159 OC corregidas en los tickets #75576/#75611 ya estan autorizadas y no entran.
--   DET_COMPROBANTES_PROVEEDORES no tiene triggers de usuario de UPDATE.
--
-- Inverso (usar la lista de COD_COMPROBANTE_PROVEEDOR que devuelva el paso 1b ANTES de correr el paso 2):
--   UPDATE DET_COMPROBANTES_PROVEEDORES SET COD_USUARIO_AUTORIZO = NULL, FECHA_HORA_AUTORIZO = NULL
--   WHERE COD_COMPROBANTE_PROVEEDOR IN (<lista del paso 1b>);
--   Si alguna ya se remitio despues de la correccion, no revertirla.

-- 1. Antes: resumen. El dia 2026-12-03 dio 1 fila (2326, sucursal 1, proceso 63) con 111 OC / 111 renglones y
--    CON_MARCA = RENGLONES. Si aparece otro usuario, sucursal o proceso, o CON_MARCA < RENGLONES, no seguir y revisar.
SELECT C.COD_USUARIO, C.COD_SUCURSAL, C.COD_PROCESO_SISTEMA,
       COUNT(DISTINCT C.COD_COMPROBANTE_PROVEEDOR) OCS,
       COUNT(*) RENGLONES,
       SUM(IIF(EXISTS (SELECT 1 FROM ESTACIONES_PROCESO_EJECUTA E
                        WHERE E.COD_USUARIO = C.COD_USUARIO AND E.COD_PROCESO = C.COD_PROCESO_SISTEMA
                          AND E.COD_SUCURSAL = C.COD_SUCURSAL AND E.AUTORIZA_AUTOMATICO = 1), 1, 0)) CON_MARCA
FROM COMPROBANTES_PROVEEDORES C
JOIN DET_COMPROBANTES_PROVEEDORES D ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
WHERE C.OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO'
  AND C.ANULADO = 0
  AND C.COD_USUARIO_REMITIO IS NULL
  AND C.COD_USUARIO_RECHAZO IS NULL
  AND D.CANTIDAD_PENDIENTE > 0
  AND D.COD_USUARIO_AUTORIZO IS NULL
  AND EXISTS (SELECT 1
                FROM CIRCUITO_PROCESO_HISTORIAL H
                JOIN CIRCUITO_PROCESO CP ON CP.COD_CIRCUITO = H.COD_CIRCUITO
               WHERE H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
                 AND CP.COD_CIRCUITO_MOELO = 27
                 AND CP.FECHA_FIN IS NULL
                 AND H.COD_PROCESO = 63)
GROUP BY C.COD_USUARIO, C.COD_SUCURSAL, C.COD_PROCESO_SISTEMA;

-- 1b. Lista para el inverso (guardarla antes del paso 2).
SELECT LIST(DISTINCT C.COD_COMPROBANTE_PROVEEDOR) OCS
FROM COMPROBANTES_PROVEEDORES C
JOIN DET_COMPROBANTES_PROVEEDORES D ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
WHERE C.OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO'
  AND C.ANULADO = 0
  AND C.COD_USUARIO_REMITIO IS NULL
  AND C.COD_USUARIO_RECHAZO IS NULL
  AND D.CANTIDAD_PENDIENTE > 0
  AND D.COD_USUARIO_AUTORIZO IS NULL
  AND EXISTS (SELECT 1
                FROM CIRCUITO_PROCESO_HISTORIAL H
                JOIN CIRCUITO_PROCESO CP ON CP.COD_CIRCUITO = H.COD_CIRCUITO
               WHERE H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
                 AND CP.COD_CIRCUITO_MOELO = 27
                 AND CP.FECHA_FIN IS NULL
                 AND H.COD_PROCESO = 63);

-- 2. Autorizar los renglones (tiene que afectar la misma cantidad que RENGLONES del paso 1).
UPDATE DET_COMPROBANTES_PROVEEDORES D
SET D.COD_USUARIO_AUTORIZO = (SELECT C.COD_USUARIO
                                FROM COMPROBANTES_PROVEEDORES C
                               WHERE C.COD_COMPROBANTE_PROVEEDOR = D.COD_COMPROBANTE_PROVEEDOR),
    D.FECHA_HORA_AUTORIZO  = (SELECT MIN(H.FECHA_HORA_PROCESO)
                                FROM CIRCUITO_PROCESO_HISTORIAL H
                               WHERE H.COD_COMPROBANTE_PROVEEDOR = D.COD_COMPROBANTE_PROVEEDOR
                                 AND H.COD_PROCESO = 63)
WHERE D.COD_USUARIO_AUTORIZO IS NULL
  AND D.CANTIDAD_PENDIENTE > 0
  AND EXISTS (SELECT 1
                FROM COMPROBANTES_PROVEEDORES C
               WHERE C.COD_COMPROBANTE_PROVEEDOR = D.COD_COMPROBANTE_PROVEEDOR
                 AND C.OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO'
                 AND C.ANULADO = 0
                 AND C.COD_USUARIO_REMITIO IS NULL
                 AND C.COD_USUARIO_RECHAZO IS NULL
                 AND EXISTS (SELECT 1
                               FROM ESTACIONES_PROCESO_EJECUTA E
                              WHERE E.COD_USUARIO = C.COD_USUARIO
                                AND E.COD_PROCESO = C.COD_PROCESO_SISTEMA
                                AND E.COD_SUCURSAL = C.COD_SUCURSAL
                                AND E.AUTORIZA_AUTOMATICO = 1))
  AND EXISTS (SELECT 1
                FROM CIRCUITO_PROCESO_HISTORIAL H
                JOIN CIRCUITO_PROCESO CP ON CP.COD_CIRCUITO = H.COD_CIRCUITO
               WHERE H.COD_COMPROBANTE_PROVEEDOR = D.COD_COMPROBANTE_PROVEEDOR
                 AND CP.COD_CIRCUITO_MOELO = 27
                 AND CP.FECHA_FIN IS NULL
                 AND H.COD_PROCESO = 63);

-- 3. Despues: repetir el paso 1; tiene que devolver 0 filas. Y este SELECT, las OC de servicio sepelio del modelo 27
--    pendientes de remitir y ya autorizadas (159 corregidas antes + las del paso 1).
SELECT COUNT(DISTINCT C.COD_COMPROBANTE_PROVEEDOR) OCS_REMITIBLES
FROM COMPROBANTES_PROVEEDORES C
JOIN DET_COMPROBANTES_PROVEEDORES D ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
WHERE C.ANULADO = 0
  AND C.COD_USUARIO_REMITIO IS NULL
  AND D.CANTIDAD_PENDIENTE > 0
  AND D.COD_USUARIO_AUTORIZO IS NOT NULL
  AND EXISTS (SELECT 1
                FROM CIRCUITO_PROCESO_HISTORIAL H
                JOIN CIRCUITO_PROCESO CP ON CP.COD_CIRCUITO = H.COD_CIRCUITO
               WHERE H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
                 AND CP.COD_CIRCUITO_MOELO = 27
                 AND CP.FECHA_FIN IS NULL
                 AND H.COD_PROCESO = 63);

-- COMMIT;  -- recien despues de verificar el paso 3. Si algo no cierra: ROLLBACK;
--
-- 4. Despues del COMMIT, en la aplicacion: "Circuitos posibles" con el perfil de compras de servicios, seleccionar
--    una de las OC nuevas (O-0004-00000163 en adelante) y remitirla: la grilla de la remision tiene que cargarla.
