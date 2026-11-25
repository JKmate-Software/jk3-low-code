# Tasks

Los mismos dos scripts se aplican en dos bases:

- **DESARROLLO** (grupo 2): flujo normal de `jkmate-apply` con `firebird-desarrollo`.
- **tepic-prod** (grupo 3): `firebird-clientes` con `base: "tepic-prod"`, bajo la excepción
  `trabajo-en-tepic-prod` extendida a este change (decisión del desarrollador, 2026-11-25), con un
  ok aparte del de DESARROLLO.

En las dos bases cada sentencia se manda por separado en `execute-query`, con
`change: "apt-tarea-6951-estconparu-estado-contrato"`.

## 1. Verificación previa

- [x] 1.1 Confirmar en las dos bases que `ESTCONPARU` sigue sin existir y que 2000 y 2001 existen en
  `ESTADOS_CONTRATOS`, y anotar el conteo de contratos con `COD_ESTADO_CONTRATO` NULL por
  otorgamiento. Verificación: los conteos quedan anotados en esta task. Referencia al 2026-11-25:
  tepic-prod 189 + 2; DESARROLLO 207 + 2.
  - Resultado 2026-11-25 (apply): en las dos bases `ESTCONPARU` no existe y 2000/2001 existen.
    DESARROLLO: 207 (otorg. 4) + 2 (otorg. 3, 909 y 910) = 209 NULL; 114561/117095/133725 en 2014
    con otorgamiento 2. tepic-prod: 189 + 2 = 191 NULL; los 3 en 2014 con otorgamiento 4.

## 2. DESARROLLO

- [x] 2.1 Extraer el rollback de 02 a
  `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/rollback/apt-tarea-6951-estconparu-02-contratos-sin-estado-rollback.sql`.
  Se arma con un `SELECT` por `firebird-desarrollo` sobre los contratos con estado NULL: un
  `UPDATE CONTRATOS SET COD_ESTADO_CONTRATO = NULL WHERE COD_CONTRATO IN (...)`, partido en bloques
  si la lista es larga. Verificación: la cantidad de códigos del rollback es igual al conteo de la
  1.1 para DESARROLLO.
- [x] 2.2 Aplicar `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/pendientes/apt-tarea-6951-estconparu-01-macro.sql`.
  Verificación: `SELECT MACRO, VALOR_NUMERICO, TABLA_REFERENCIA FROM CONFIGURACION_GENERAL WHERE
  MACRO = 'ESTCONPARU'` devuelve una sola fila: 2001, `ESTADOS_CONTRATOS`.
- [x] 2.3 Aplicar `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/pendientes/apt-tarea-6951-estconparu-02-contratos-sin-estado.sql`.
  Verificación: 0 contratos con `COD_ESTADO_CONTRATO` NULL; los de la 1.1 con otorgamiento 4 quedan
  en 2001 y los de otorgamiento 3 en 2000; 114561, 117095 y 133725 siguen en 2014 (otorgamiento 2).

## 3. tepic-prod

- [x] 3.1 Extraer el rollback de 02 para tepic-prod a
  `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/rollback/tepic-prod-apt-tarea-6951-estconparu-02-contratos-sin-estado-rollback.sql`.
  Es igual que la 2.1, por `firebird-clientes`, y suma un `UPDATE` que devuelve 114561, 117095 y
  133725 a 2014. Se extrae justo antes de la 3.2. Verificación: la cantidad de códigos con NULL es
  igual al conteo del momento (189 + 2 el 2026-11-25, o más si hubo inhumaciones).
- [x] 3.2 Con ok del desarrollador, aplicar 01 y 02 en tepic-prod, en ese orden. Registrar cada uno
  en `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/otras-bases/tepic-prod-<nombre>.sql`, con encabezado
  `Base: tepic-prod | Modo: firebird-clientes | Aplicado: AAAA-MM-DD`. Verificación: la macro
  existe con 2001; quedan 0 contratos con estado NULL; 114561, 117095 y 133725 quedan en 2001.
- [x] 3.3 El desarrollador corre `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` en
  IBExpert o SQLHammer. Verificación: 21.367 filas; saldo 147.982.798,96; cancelación
  97.745.860,65 / 6.201.420,02.

## 4. Documentación

- [x] 4.1 Registrar la causa y la corrección en la tarea 6951 y en
  `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md`, como nota del caso 8.
  Verificación: el documento menciona `ESTCONPARU` y los 3 contratos.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario
  de `JK3-ADA/Forms/`. La verificación son las consultas de los grupos 2 y 3.
- [x] 5.2 Verificación manual: después de la próxima inhumación real en tepic-prod sobre un contrato
  que conserve lugares, el desarrollador confirma (o pide la consulta al agente) que el contrato
  quedó con `COD_ESTADO_CONTRATO` 2001 y no NULL.
  - Resultado 2026-11-25: en vez de esperar una inhumación real, el desarrollador corrió en
    tepic-prod una inhumación simulada con rollback
    (`db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/datos-prueba/tepic-prod-simular-inhumacion-estconparu.sql`).
    Contrato 146153: antes 2014 / otorgamiento 2; después de `CARGAR_INHUMACION_DE_EXTIN_WEB`
    (inhumación 41637, 1 lugar) quedó 2001 PARCIALMENTE OTORGADO / 4, con 17 lugares disponibles.
    Después del rollback el agente verificó que el contrato volvió a 2014 / 2 y que la inhumación
    41637 no existe.

## Workflow follow-up

- Subir la macro y la corrección al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01). Las dos bases quedan iguales en la macro.
