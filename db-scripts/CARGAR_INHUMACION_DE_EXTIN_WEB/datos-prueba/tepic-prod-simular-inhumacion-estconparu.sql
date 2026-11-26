-- Change: apt-tarea-6951-estconparu-estado-contrato | Task: 5.2 | Prueba descartable: termina en ROLLBACK
/*
  Simula una inhumacion real en tepic-prod con CARGAR_INHUMACION_DE_EXTIN_WEB y verifica que el
  contrato quede en 2001 PARCIALMENTE OTORGADO (macro ESTCONPARU), no en NULL.

  Datos elegidos el 2026-11-25:
    contrato 146153: hoy 2014 VIGENTE / otorgamiento 2, parcela 1219941, 18 lugares disponibles.
      Se ocupa 1 lugar (nivel 1, lugar 1), asi que le siguen quedando lugares -> rama ESTCONPARU.
    servicio 42116 / extinto 42116: servicio sin inhumacion cargada.
    COD_PROPUESTA -1: el SP la toma del servicio. COD_CLIENTE NULL.

  Correrlo en IBExpert/SQLHammer con AUTOCOMMIT APAGADO, todo en la misma transaccion:
    1) el SELECT del paso 1 (estado antes)
    2) la llamada del paso 2
    3) el SELECT del paso 3 (estado despues)
    4) ROLLBACK
  Lo unico que no vuelve atras con el ROLLBACK son los generadores GEN_INHUMACION y
  GEN_ACCION_INHUMACION: quedan con un salto de 1 numero (sin efecto funcional).
*/

-- 1) Antes: se espera 2014 / 2
SELECT C.COD_CONTRATO, C.COD_ESTADO_CONTRATO, C.COD_ESTADO_OTORGAMIENTO
FROM CONTRATOS C WHERE C.COD_CONTRATO = 146153;

-- 2) Inhumacion simulada
SELECT COD_INHUMACION
FROM CARGAR_INHUMACION_DE_EXTIN_WEB(
  42116,          -- COD_SERVICIO_SEPELIO
  42116,          -- COD_EXTINTO
  23,             -- COD_RECEPTACULO (el de las ultimas inhumaciones)
  -1,             -- COD_PROPUESTA (-1: la toma del servicio)
  1219941,        -- COD_PARCELA
  NULL,           -- COD_CLIENTE
  1,              -- NIVEL
  1,              -- LUGAR
  1,              -- CANT_LUG_OCUP
  CURRENT_DATE,   -- FECHA_INHUMACION
  CURRENT_TIME,   -- HORA_INHUMA
  'Traslado',     -- TIPO_SERVICIO_INH
  146153);        -- COD_CONTRATO

-- 3) Despues: se espera 2001 / 4 (antes del cambio habria dado NULL / 4)
SELECT C.COD_CONTRATO, C.COD_ESTADO_CONTRATO, EC.ESTADO, C.COD_ESTADO_OTORGAMIENTO,
  (SELECT COUNT(*) FROM CONTRATOS_LUGAR CL
     INNER JOIN LUGAR LU ON CL.COD_PARCELA = LU.COD_PARCELA AND CL.COD_NIVEL = LU.COD_NIVEL
       AND CL.COD_LUGAR = LU.COD_LUGAR
     INNER JOIN ESTADOS_LUGARES E ON E.COD_ESTADO_LUGAR = LU.COD_ESTADO_LUGAR
   WHERE CL.COD_CONTRATO = C.COD_CONTRATO AND CL.FECHA_BAJA IS NULL
     AND E.DISPONIBLE_INHUMAR = 1) LUGARES_DISPONIBLES
FROM CONTRATOS C
LEFT JOIN ESTADOS_CONTRATOS EC ON EC.COD_ESTADO_CONTRATO = C.COD_ESTADO_CONTRATO
WHERE C.COD_CONTRATO = 146153;

-- 4) Deshacer todo
ROLLBACK;
