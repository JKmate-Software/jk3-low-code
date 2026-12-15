# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01 para `PROC_LIST_RECUPERO_IVA`. `jkmate-apply` pide la confirmación del desarrollador
antes de aplicar el script. `registrar-aplicado.ps1` solo admite DESARROLLO: para tepic-prod el registro
en `aplicados/` se hace a mano, con el encabezado `Base: tepic-prod | Modo: firebird-clientes`. Evitar
`WHERE EXISTS` correlacionados en tepic-prod. `PROC_LIST_RECUPERO_IVA` de un mes tarda más de 2 minutos.

## Estado (2026-11-24) — retomar desde acá con `jkmate-apply`

- Hecho: grupo 1 completo y 2.1. `PROC_LIST_RECUPERO_IVA` está aplicado en tepic-prod y registrado en
  `aplicados/20261123-03-...sql`. La consulta de 2.1 da 1.581 créditos.
- 2026-11-24: IT indicó que la condición original está en `MIG_VICSFCONTRATOD.VICSFCONDICIONSALDO`. El
  cruce (solo lectura) resuelve 427 créditos, y el alcance se amplió con `jkmate-update` (proposal,
  design D5, spec de control). Decisiones del desarrollador: Contado → 68, "1 Mes" → 166, la 293 se usa
  aunque esté deshabilitada, y solo se toca el crédito.
- Grupo 2b aplicado y verificado el 2026-11-24 (`aplicados/20261124-04-...sql`).
- 2.2 hecha: la lista de los 1.154 se entregó a IT el 2026-11-24.
- Archivado el 2026-11-24 con la 3.1 pendiente, a pedido del desarrollador.
- Pendiente fuera del change: 3.1 (validación con la contadora, que tiene que saber que los
  créditos en 68 pasan a `CTA CTE CONTADO`).

## Decisión de contabilidad (2026-11-23)

La línea base (1.2) mostró que en `PUNITORIOS` 288 de 289 filas tienen `PLAZO_MESES` en `NULL`: ahí la
"factura origen" es la nota de débito de punitorios, que no tiene condición de venta. Contabilidad
definió que en punitorios `PLAZO_MESES` es **0**. El script 03 se ajustó: `PUNITORIOS` pasa a 0 fijo, y
el plazo del crédito se aplica solo en `CREDITOS` (spec y design D2b actualizados).

## 1. Respaldo y aplicación del SP

- [x] 1.1 Verificar que `PROC_LIST_RECUPERO_IVA` en tepic-prod sigue en la versión de partida:
  `SELECT CHAR_LENGTH(RDB$PROCEDURE_SOURCE) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIST_RECUPERO_IVA'`
  devuelve 24298. Si no coincide, parar y rehacer el script sobre la versión vigente.
- [x] 1.2 Antes de aplicar, anotar la línea base de septiembre de 2026:
  `SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(PLAZO_MESES) FROM PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30') GROUP BY TIPO`.
  - Línea base (2026-11-23, tepic-prod), en el orden TIPO: filas / SUM(TOTAL) / SUM(PLAZO_MESES) / filas con PLAZO_MESES = 0:
    `CREDITOS` 9.036 / 6.597.578,09 / 334.137 / 24; `PUNITORIOS` 289 / 49.250,12 / 0 / 1 (las otras 288
    filas tienen `PLAZO_MESES` en `NULL`); `COMPROBANTES CONTADO` 140 / 53.390 / NULL; `CTA CTE CONTADO`
    339 / 2.351.623 / NULL; `MANTENIMIENTO` 775 / 2.643.061,75 / NULL.
- [x] 1.3 Extraer el estado actual a
  `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/20261123-tepic-prod-03-proc-list-recupero-iva-plazo-meses-credito-rollback.sql`
  (`CREATE OR ALTER` completo, con la fuente de `RDB$PROCEDURE_SOURCE` y la firma). Verificar que el
  cuerpo mide 24298 caracteres.
- [x] 1.4 Aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/03-proc-list-recupero-iva-plazo-meses-credito.sql`
  (con el parámetro `change`) y verificar `RDB$VALID_BLR = 1`.
- [x] 1.5 Verificar los escenarios de `plazo-meses-recupero-iva` en filas `CREDITOS`: crédito 142301
  (contrato 124848) → `PLAZO_MESES = 12`; 148007 (134064) → 46; 139881 (124983) → 0; contrato 134523
  (contado) → 0. En `PUNITORIOS`: contrato 108657 → 0.
  - Verificado 2026-11-23, con corridas de un día: 124848 (16/11) `CREDITOS` 12; 124983 (03/11) 0;
    134064 (23/11) 46; 134523 (31/10) 0; 108657 (15/09) `CREDITOS` 36 y `PUNITORIOS` 0.
- [x] 1.6 Correr de nuevo la consulta de 1.2 y comprobar que la cantidad de filas y `SUM(TOTAL)` por
  `TIPO` no cambian, que en `PUNITORIOS` las 289 filas tienen `PLAZO_MESES = 0`, y que en `CREDITOS` solo
  cambia `SUM(PLAZO_MESES)`. Pasar el script a
  `aplicados/20261123-03-proc-list-recupero-iva-plazo-meses-credito.sql`, con el encabezado de
  trazabilidad y los números verificados.
  - Verificado 2026-11-23: las 5 secciones mantienen las filas y `SUM(TOTAL)`. `CREDITOS`
    `SUM(PLAZO_MESES)` 334.137 → 334.173, filas en 0: 24 → 21, 1 fila `NULL`. `PUNITORIOS`: 289/289 en 0.
    Script registrado en `aplicados/` y respaldo en `rollback/20261123-tepic-prod-03-...-rollback.sql`.

## 2. Consulta de control para IT

- [x] 2.1 Revisar `docs/auditorias/creditos-migrados-sin-condicion-venta.md` y correr su consulta en
  tepic-prod. Verificar los escenarios de `control-creditos-migrados-sin-condicion`: 1.581 filas (una
  por crédito), está 139881, no está 142301, y 139401 trae `CANT_CUOTAS = 172` con vencimientos del
  31/07/2025 al 17/03/2029. Si el total cambió, actualizar la sección "Resultado" del documento.
- [x] 2.2 Después del grupo 2b, entregarle al desarrollador la consulta (y, si la pide, el resultado
  exportado: los 1.154 créditos que no están en la migración) para que se la pase al personal de IT del
  cliente. Actualizar la sección "Resultado" de `docs/auditorias/creditos-migrados-sin-condicion-venta.md`
  con el total nuevo y ejemplos que sigan en la lista (los de hoy, 139881 y 139401, salen con la
  corrección). El desarrollador confirma la entrega.
  - 2026-11-24: documento actualizado (1.154, todos PARQUE) y lista exportada a
    `workspace/ISR/creditos-migrados-sin-condicion-venta-20261124.csv` (fuera de git). El desarrollador
    confirmó la entrega a IT el 2026-11-24.

## 2b. Corrección desde la migración de Intelisis (tepic-prod)

- [x] 2b.1 Correr la consulta previa del encabezado de
  `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/04-creditos-migrados-condicion-desde-intelisis.sql` y
  comprobar: 427 créditos, 349 → 68, 46 → 166, 24 → 189, 5 → 294, 2 → 293, 1 → 292 (corrida del
  2026-11-24). Si cambió, parar y revisar con el desarrollador.
- [x] 2b.2 Guardar en `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/04-creditos-migrados-condicion-desde-intelisis-rollback.sql`
  el `UPDATE CREDITOS SET COD_CONDICION_VENTA = 1 WHERE COD_CREDITO IN (...)` con los 427 `COD_CREDITO`
  de la consulta previa, en bloques de no más de 1.000 valores por `IN`.
- [x] 2b.3 Con el ok explícito del desarrollador (destino tepic-prod), aplicar el `MERGE` del script con el
  parámetro `change` de `execute-query`. Pasar el script a
  `aplicados/20261124-04-creditos-migrados-condicion-desde-intelisis.sql` (o la fecha de aplicación),
  con el encabezado `Base: tepic-prod | Modo: firebird-clientes` y los conteos verificados. El rollback
  toma el mismo prefijo de fecha.
  - Aplicado 2026-11-24 con ok del desarrollador: `aplicados/20261124-04-...sql` y
    `rollback/20261124-tepic-prod-04-...-rollback.sql`.
- [x] 2b.4 Verificar en tepic-prod:
  - La consulta de control de 2.1 devuelve 1.154 filas, y 143657 sigue en la lista.
  - Créditos 139881 → 189, 141802 → 68, 100364 → 166, 141506 → 293 y 139401 → 292. Las facturas de esos
    créditos siguen en la condición 1.
  - `PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30')` por `TIPO`: anotar filas, `SUM(TOTAL)` y
    `SUM(PLAZO_MESES)` contra la línea base de 1.6. Las diferencias en `CREDITOS`/`PUNITORIOS` contra
    `CTA CTE CONTADO` tienen que venir de créditos que pasaron a 68. El SP tarda más de 2 minutos por mes:
    si no responde, pasarle la consulta al desarrollador.
  - Verificado 2026-11-24: los 427 créditos quedaron 349 en 68, 46 en 166, 24 en 189, 5 en 294, 2 en 293
    y 1 en 292, con sus facturas en 1. La consulta de control da 1.154 (incluye a 143657). Los cinco
    créditos de ejemplo tienen la condición esperada. Septiembre de 2026: las 5 secciones mantienen filas
    y `SUM(TOTAL)` (ningún crédito pasado a 68 tuvo cobros ese mes). `CREDITOS` `SUM(PLAZO_MESES)`
    334.173 → 334.808, filas en 0: 21 → 8. `PUNITORIOS`: 289/289 en 0.

## 3. Verificación manual

- [ ] 3.1 El usuario de contabilidad corre el panel 914 del exportador para un mes con contratos
  migrados (ej. septiembre de 2026) y confirma que los contratos 124848 y 129132 muestran
  `PLAZO_MESES = 12`. Los contratos de contado siguen en 0. El desarrollador lo confirma con captura o
  con la descripción de lo que vio.

## Testing automatizado (Playwright)

No aplica: el change no toca ningún formulario de `JK3-ADA/Forms/`. El reporte sale del panel 914 del
exportador, que no está en `playwright/formularios.json`.

## Workflow follow-up

- Mensaje al usuario: el 0 de contado es correcto. Los migrados con condición en el crédito ya muestran
  el plazo. Se corrigieron 427 créditos con la condición de la migración de Intelisis: los de contado (68)
  ahora salen en `CTA CTE CONTADO`. Los demás (1.154) aparecen en la lista que configura IT.
- Al cerrar la excepción de tepic-prod, el desarrollador sube `PROC_LIST_RECUPERO_IVA` al repositorio de
  migraciones.
- Archivar con `jkmate-archive`.
