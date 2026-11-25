**Tarea JKmate:** #6951 -- Analizar diferencias en el reporte de ISR de enero 2026 - Tepic
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

Al cargar una inhumación, `CARGAR_INHUMACION_DE_EXTIN_WEB` (con `PRJ_TEPIC`) pasa el contrato a
"parcialmente otorgado" si todavía le quedan lugares disponibles. El estado lo toma de la macro
`ESTCONPARU` de `CONFIGURACION_GENERAL`, que no existe ni en tepic-prod ni en DESARROLLO. Por eso
graba `COD_ESTADO_CONTRATO` en NULL. Los contratos sin estado desaparecen de todo lo que une
`ESTADOS_CONTRATOS` con `INNER JOIN`, entre ellos `PROC_CONSULTA_ISR_TEPIC`. Así se detectó: el
25/11/2026 el reporte de ISR perdió 3 contratos (114561, 117095 y 133725), inhumados el 24 y
25/11/2026.

## What Changes

- Crear la macro `ESTCONPARU` = 2001 "PARCIALMENTE OTORGADO" en `CONFIGURACION_GENERAL`, en el mismo
  formato que `ESTUTICONT` (2000 "OTORGADO"). Desde ahí, cada inhumación con lugares disponibles deja
  el contrato en 2001, no en NULL.
- Corregir los contratos que hoy tienen `COD_ESTADO_CONTRATO` NULL, según su estado de otorgamiento:
  - otorgamiento 4 "Parcialmente Otorgado" → 2001 "PARCIALMENTE OTORGADO";
  - otorgamiento 3 "Otorgado" → 2000 "OTORGADO".
- Pasar a 2001 los contratos 114561, 117095 y 133725, que el desarrollador restauró a 2014
  "VIGENTE" desde un backup, pero que tienen inhumación y otorgamiento 4.
- Se aplica en DESARROLLO, por el flujo normal de `db-scripts/`, y en tepic-prod, bajo la excepción
  `trabajo-en-tepic-prod` extendida a este change, con un ok aparte.
- No cambia ningún SP. `PROC_CONSULTA_ISR_TEPIC` sigue con su `INNER JOIN ESTADOS_CONTRATOS`
  (decisión del desarrollador, 2026-11-25).

## Capabilities

### New Capabilities

- `cargar_inhumacion_de_extin_web/estado-contrato-al-inhumar`: qué estado de contrato queda después
  de una inhumación (parcialmente otorgado u otorgado) y que nunca quede sin estado.

### Modified Capabilities

(ninguna)

## Impact

- **Formularios:** ninguno de `JK3-ADA/Forms/`. Sin tools MCP de estructura.
- **BD (sin cambios de esquema; dos scripts de datos):**
  - `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/pendientes/apt-tarea-6951-estconparu-01-macro.sql`:
    `INSERT` de la macro, idempotente;
  - `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/pendientes/apt-tarea-6951-estconparu-02-contratos-sin-estado.sql`:
    `UPDATE CONTRATOS`, con rollback extraído por base antes de aplicarlo.
- **Alcance en datos (2026-11-25):**

  | Base | Otorgamiento 4 → 2001 | Otorgamiento 3 → 2000 | 2014 → 2001 (los 3 restaurados) |
  |---|---:|---:|---:|
  | tepic-prod | 189 | 2 (909, 910) | 3 |
  | DESARROLLO | 207 | 2 | 0 (ahí tienen otorgamiento 2: el `UPDATE` no los toca) |

  En tepic-prod la cifra crece con cada inhumación hasta que se cree la macro.
- **Consumidores de `ESTCONPARU`** (búsqueda en las fuentes de tepic-prod; no hay triggers):
  - `CARGAR_INHUMACION_DE_EXTIN_WEB` (riesgo BAJO): deja de grabar NULL. Es la corrección buscada.
  - `PROC_LLAMADA_A_SERVICIO_SEP` (riesgo MEDIO): al asociar un contrato con parcela a un servicio,
    hoy cae al `COALESCE` con `ESTUTICONT` y deja 2000 "OTORGADO". Con la macro deja 2001
    "PARCIALMENTE OTORGADO". Es lo que dice el comentario del SP ("el estado cambia a parcialmente
    utilizado; luego hay que hacer la inhumación"), pero cambia el estado que ven los usuarios entre
    el servicio y la inhumación.
- **Reporte de ISR (`PROC_CONSULTA_ISR_TEPIC`, panel 913):**
  - reporte de 2025: sin cambios. Ningún contrato sin estado con fecha 2021-2025 tiene crédito;
  - reportes de 2026: 5 contratos de 2026 con crédito, hoy sin estado, vuelven a entrar si pasan los
    demás filtros;
  - 114561, 117095 y 133725: su columna `ESTATUS` pasa de "VIGENTE" a "PARCIALMENTE OTORGADO".
- **Procesos que filtran por `ESTADOS_CONTRATOS.UTILIZADO`** (`PROC_SET_CONTRATOS_UTILIZADOS`,
  `PROC_EXHUMAR_INHUMADO`, `PROC_LLAMADA_A_SERVICIO_SEP`): los contratos corregidos cuentan como
  utilizados (`UTILIZADO` = 1), igual que los que ya estaban en 2000 o 2001.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
