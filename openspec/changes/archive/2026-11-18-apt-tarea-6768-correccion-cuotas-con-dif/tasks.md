# Tasks

Base destino: **tepic-prod**. El script `db-scripts/generar_facturas_hijas/pendientes/correccion-cuotas-con-dif.sql`
lo aplica el desarrollador a mano, después de su ok explícito sobre el script y el rollback. El agente no ejecuta
scripts de `db-scripts/` en bases de cliente. Las consultas de verificación (`SELECT`) las corre el agente con
`firebird-clientes` y `base: "tepic-prod"`.

"Consulta de detección" = la del grupo 0 en `docs/explorations/tarea-6768-con-dif-facturas-hijas-analisis.md`.

## 1. Verificación previa (tepic-prod)

- [x] 1.1 Confirmar que `PROC_PROCESAR_PAGOS_YF` sigue con el hash de la versión corregida (igual al de tepic-dev,
  `HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))`). Si no, parar: se seguirían generando casos.
- [x] 1.2 Correr la consulta de detección y comparar contra el script: mismos 85 casos (crédito, cuota, pagos) y
  mismos `MONTO`/`CAPITAL` de pago saldado y pendiente. Si algún caso cambió o desapareció, regenerar
  `pendientes/correccion-cuotas-con-dif.sql` y `rollback/correccion-cuotas-con-dif-rollback.sql` sin él y
  registrarlo acá. Los casos nuevos que aparezcan no se suman sin revisar.
  - 2026-11-17: la detección devuelve 85 casos, idénticos a los del script (crédito, cuota, pagos, `MONTO`
    saldado y pendiente, X = diferencia del recibo). Rollback simétrico verificado (170 `UPDATE`).
- [x] 1.3 Registrar el conteo de recibos "Con Dif" antes de corregir (93 al 2026-11-17), con la consulta general
  del análisis.
  - 2026-11-17, `LIST_FACTHIJAS_A_GENERAR('2026-11-06', CURRENT_DATE, 1, NULL, NULL, NULL, NULL)`: 93 recibos
    "Con Dif" (95 filas: 718747 y 718368 salen dos veces).

## 2. Corrección de datos (tepic-prod)

- [x] 2.1 Mostrar al desarrollador `pendientes/correccion-cuotas-con-dif.sql` y
  `rollback/correccion-cuotas-con-dif-rollback.sql` (170 `UPDATE` cada uno, dos lotes) y obtener su ok explícito
  para aplicarlo en tepic-prod.
- [x] 2.2 El desarrollador aplica el lote 1 y, solo si terminó sin excepción, el lote 2. Verificar que la consulta
  de detección devuelve 0 filas. Si un lote abortó con `EXC_REG_BLOQUEADO_MODIFICACION`, registrar el crédito, la
  cuota y el pago del mensaje, y volver a 1.2.
  - 2026-11-18: el desarrollador aplicó los dos lotes sin errores. La consulta de detección devuelve 0 filas.
- [x] 2.3 Verificar en tepic-prod, para los 85 casos, que la suma de `MONTO` de cada cuota no cambió (comparar
  contra la suma `P1M + P2M` del script) y que el pago de la NC sigue igual.
  - 2026-11-18: los 170 pagos tienen los `MONTO`/`CAPITAL` nuevos del script; las 85 cuotas suman lo mismo; cada
    cuota conserva su pago de NC (`MONTO = 0`, `DESCUENTO > 0`) con el `COD_MOVIMIENTO_FONDO` del recibo.
- [x] 2.4 Registrar el script en `db-scripts/generar_facturas_hijas/aplicados/AAAAMMDD-correccion-cuotas-con-dif.sql`
  con el encabezado `-- Change: apt-tarea-6768-correccion-cuotas-con-dif | Task: 2.2 | Base: tepic-prod | Modo: manual | Aplicado: AAAA-MM-DD`
  (lotes aplicados), y el rollback con el mismo prefijo de fecha en `rollback/`.
  - 2026-11-18: `aplicados/20261118-correccion-cuotas-con-dif.sql` y `rollback/20261118-correccion-cuotas-con-dif-rollback.sql`.
    Registrado a mano por decisión del desarrollador (no con `registrar-aplicado.ps1`, que fija `Base: desarrollo`).

## 3. Verificación en el formulario

- [x] 3.1 Correr `LIST_FACTHIJAS_A_GENERAR` en tepic-prod con el rango 2026-11-06 a la fecha actual y verificar
  que los 85 recibos corregidos salen con `COD_MOVIMIENTO_FONDO` y sin "Con Dif", y que los que siguen "Con Dif"
  son solo los de los grupos 1, 2 y 4 (esperado: 8 recibos).
  - 2026-11-18: los 85 salen facturables (con `COD_MOVIMIENTO_FONDO`). Siguen "Con Dif" 8: 716974, 719395,
    719397, 720026, 720761 (grupo 1), 718753, 721271 (grupo 2) y 718011 (grupo 4).
- [x] 3.2 **Verificación manual**: el desarrollador abre Generar facturas hijas en tepic-prod con ese rango y
  confirma (con captura o descripción de lo visto) que R-0001-00016876 aparece facturable y que R-0002-00008524
  (719195) ya no dice "Con Dif". No se generan facturas hijas como parte de este change.
  - 2026-11-18: captura del desarrollador (`workspace/Screenshot_8.png`, 01/11 a 18/11/2026, búsqueda "con dif"):
    8 de 315 registros, los mismos 8 de 3.1; ni 714921 (R-0001-00016876) ni 719195 (R-0002-00008524) figuran.
    Que salen facturables con `COD_MOVIMIENTO_FONDO` lo confirmó `LIST_FACTHIJAS_A_GENERAR` en 3.1.

## 4. Testing automatizado (Playwright)

- [x] 4.1 No aplica un spec nuevo: el change no toca la estructura ni el JS de `abm/generar_facturas_hijas`, y la
  suite smoke no corre contra tepic-prod. Registrar acá que no hay corrida, o correr
  `npm test -- -g "generar_facturas_hijas"` si el formulario está en `playwright/formularios.json` y el entorno lo
  permite.
  - 2026-11-18: sin corrida. El formulario está en el manifiesto, pero el único entorno configurado es DESARROLLO,
    que este change no modifica (solo datos de tepic-prod); el smoke ahí no aporta evidencia.

## Workflow follow-up

- Grupos 1 a 4 y cuotas periódicas con `GENERA_NOTA_CRED = 1`: los analiza otra persona, a partir de
  `docs/explorations/tarea-6768-con-dif-facturas-hijas-analisis.md`.
- Plenitud: revisar si tiene casos con la misma consulta (`plenitud-prod` es de solo lectura).
- Archivar con `jkmate-archive`. No hay DDL que subir al repositorio de migraciones.
