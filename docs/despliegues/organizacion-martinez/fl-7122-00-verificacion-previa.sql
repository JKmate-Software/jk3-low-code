-- Change: fl-tarea-7122-combo-gasto-moratorio (tarea #7122, ticket #75522) -- PARA ORGANIZACION MARTINEZ S.A.
-- Verificacion previa al paquete fl-7122. Solo SELECT: correr en la base del cliente y revisar cada resultado.
-- Si la 1 trae alguna categoria con CANT_GASTOS = 0, o la 3 o la 4 no dan lo esperado, NO correr el paquete.

-- 1) Por perfil de imputacion, cada categoria de gasto de moratorio y cuantos gastos tiene. Esperado: CANT_GASTOS >= 1
--    en todas. Con 0 el formulario frena el cobro con punitorio ("La categoria ... no tiene gastos de moratorio
--    cargados"): dar de alta el gasto antes (con su condicion impositiva).
SELECT D.COD_PERFIL_IMP_FACT, P.DESCRIPCION AS PERFIL, D.COD_CAT_GASTO, C.CATEGORIA, D.POR_DEFECTO, (SELECT COUNT(*) FROM GASTOS G WHERE G.COD_CAT_GASTO = D.COD_CAT_GASTO) AS CANT_GASTOS FROM DET_PERFIL_CAT_GASTOS D INNER JOIN PERFIL_IMPUT_FACT P ON P.COD_PERFIL_IMP_FACT = D.COD_PERFIL_IMP_FACT LEFT JOIN CAT_GASTOS C ON C.COD_CAT_GASTO = D.COD_CAT_GASTO ORDER BY 1, 3;

-- 2) Gastos cargados con su categoria (informativo: es lo que va a listar el combo "Gasto Moratorio").
SELECT G.COD_GASTO, G.DESCRIPCION, G.COD_CAT_GASTO, C.CATEGORIA FROM GASTOS G LEFT JOIN CAT_GASTOS C ON C.COD_CAT_GASTO = G.COD_CAT_GASTO ORDER BY G.COD_CAT_GASTO, G.COD_GASTO;

-- 3) PROC_PROCESAR_PAGOS_YF: firma igual a la de DESARROLLO (24 entradas, 72 salidas) y version de la #7099 instalada.
--    Esperado: ESTADO_FIRMA = OK y TIENE_7099 = 1. TIENE_7122 = 1 indica que el paquete ya se habia aplicado.
SELECT (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X WHERE X.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND X.RDB$PARAMETER_TYPE = 0) AS ENT_CLIENTE, (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X WHERE X.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND X.RDB$PARAMETER_TYPE = 1) AS SAL_CLIENTE, CASE WHEN (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X WHERE X.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND X.RDB$PARAMETER_TYPE = 0) = 24 AND (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X WHERE X.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND X.RDB$PARAMETER_TYPE = 1) = 72 THEN 'OK' ELSE 'DIFIERE' END AS ESTADO_FIRMA, (SELECT COUNT(*) FROM RDB$PROCEDURES P WHERE P.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND P.RDB$PROCEDURE_SOURCE CONTAINING 'falta la categoria de gasto de moratorio') AS TIENE_7099, (SELECT COUNT(*) FROM RDB$PROCEDURES P WHERE P.RDB$PROCEDURE_NAME = 'PROC_PROCESAR_PAGOS_YF' AND P.RDB$PROCEDURE_SOURCE CONTAINING 'El gasto de moratorio elegido') AS TIENE_7122 FROM RDB$DATABASE;

-- 4) Objetos nuevos del paquete. Esperado antes de aplicar: SP_EXISTE = 0 y WS_EXISTE = 0 (si dan 1, ya estaban:
--    el paquete los reemplaza; revisar que no sean de otro desarrollo).
SELECT (SELECT COUNT(*) FROM RDB$PROCEDURES P WHERE P.RDB$PROCEDURE_NAME = 'PROC_GET_GASTOS_X_CAT_GASTO') AS SP_EXISTE, (SELECT COUNT(*) FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_GET_GASTOS_X_CAT_GASTO') AS WS_EXISTE FROM RDB$DATABASE;
