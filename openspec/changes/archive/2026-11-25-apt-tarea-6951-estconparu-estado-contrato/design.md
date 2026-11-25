# Design

## Context

Para la motivación, ver proposal.md. Estado actual de las dos bases (2026-11-25):

- `CONFIGURACION_GENERAL` tiene `ESTUTICONT` = 2000 (`COD_CONFIGURACION` 83, `MOD_VENTAS`,
  `TABLA_REFERENCIA` `ESTADOS_CONTRATOS`), pero no tiene `ESTCONPARU`. `COD_CONFIGURACION` lo asigna
  el trigger `CRE_CONFIGURACION_GENERAL` con `GEN_CONFIGURACION_GENERAL`.
- `ESTADOS_CONTRATOS` tiene los mismos códigos en las dos bases: 2000 "OTORGADO", 2001
  "PARCIALMENTE OTORGADO" (los dos con `ACTIVO` 1 y `UTILIZADO` 1) y 2014 "VIGENTE".
- `CONTRATOS` no tiene triggers de update. Ninguna corrección dispara lógica extra.
- Los dos SPs que leen `ESTCONPARU` (`CARGAR_INHUMACION_DE_EXTIN_WEB` y
  `PROC_LLAMADA_A_SERVICIO_SEP`) no cambian.

## Goals / Non-Goals

**Goals:**
- Que la configuración, y no un cambio de código, resuelva el NULL.
- Que la corrección de datos se pueda reaplicar en cualquier base y deje el mismo resultado.

**Non-Goals:**
- Blindar los SPs con `COALESCE` o cambiar `PROC_CONSULTA_ISR_TEPIC` a `LEFT JOIN`.
- Revisar contratos con estado no nulo pero incoherente con su otorgamiento.

## Decisions

- **Crear la macro, sin tocar `CARGAR_INHUMACION_DE_EXTIN_WEB`.** El SP ya hace lo correcto si la
  configuración existe. `PROC_LLAMADA_A_SERVICIO_SEP` también espera esa macro. Se descartó agregar
  un `COALESCE` en el SP: escondería la falta de configuración y habría que mantenerlo en las dos
  bases y en el repositorio de migraciones.
- **`INSERT ... SELECT ... WHERE NOT EXISTS`, sin `COD_CONFIGURACION`.** Es idempotente, y el
  trigger asigna el código, que es distinto en cada base (máximo 11108 en tepic-prod, 11110 en
  DESARROLLO). Los textos van sin acentos, para no depender de la transliteración.
- **Corrección por regla y no por lista de contratos.** El `UPDATE` filtra
  `COD_ESTADO_CONTRATO IS NULL` y el otorgamiento. Así sirve igual en las dos bases y toma también
  los NULL que aparezcan en tepic-prod entre la propuesta y la aplicación. Los 3 contratos
  restaurados van por lista, con guarda `COD_ESTADO_CONTRATO = 2014 AND COD_ESTADO_OTORGAMIENTO = 4`:
  en DESARROLLO tienen otorgamiento 2 y no se tocan.
- **Primero la macro, después la corrección.** Una vez creada la macro, no se generan NULL nuevos.
  La corrección posterior deja el conteo en 0 sin carreras.
- **Rollback por base, extraído justo antes de aplicar.** La lista de contratos NULL es distinta en
  cada base y cambia con cada inhumación. El rollback se genera con un `SELECT` que arma el
  `UPDATE ... SET COD_ESTADO_CONTRATO = NULL WHERE COD_CONTRATO IN (...)` con la lista del momento.
- **tepic-prod con registro en `otras-bases/`.** En DESARROLLO, el script pasa a `aplicados/` por el
  flujo de `jkmate-apply`. En tepic-prod se aplica el mismo contenido con un ok aparte. Queda
  registrado en `db-scripts/CARGAR_INHUMACION_DE_EXTIN_WEB/otras-bases/tepic-prod-<nombre>.sql`, como
  se hizo con `exportar_diot`.

## Risks / Trade-offs

- [`PROC_LLAMADA_A_SERVICIO_SEP` pasa a dejar 2001 en vez de 2000 al asociar un contrato con parcela]
  → Es lo que el SP pretende. Se avisa al desarrollador como cambio visible.
- [Un contrato con NULL por otra causa, con otorgamiento distinto de 3 y 4, queda sin corregir] →
  Hoy no hay ninguno en ninguna de las dos bases. La verificación posterior cuenta los NULL
  restantes.
- [Inhumación concurrente en tepic-prod entre la extracción del rollback y el `UPDATE`] → La macro
  se crea antes, así que no se generan NULL nuevos. El rollback cubre exactamente los NULL previos.

## Migration Plan

1. DESARROLLO: extraer el rollback, aplicar 01 y 02 con `jkmate-apply` y verificar.
2. tepic-prod: extraer el rollback, aplicar 01 y 02 con ok aparte y verificar. Registrar en
   `otras-bases/`.
3. Para volver atrás: aplicar el rollback de la base y borrar la macro (`DELETE` del encabezado
   de 01).
