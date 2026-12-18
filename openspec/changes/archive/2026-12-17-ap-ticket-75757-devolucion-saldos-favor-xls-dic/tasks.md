# Tasks

Todo en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026. Scripts en
`db-scripts/PLENITUD_DEV_SALDOS_XLS_T75757/otras-bases/`. Los que escriben se muestran completos y requieren el ok del
desarrollador; cada sentencia lleva `change: ap-ticket-75757-devolucion-saldos-favor-xls-dic`. Hacer las tareas 1 a 3 el mismo día.

## 1. Controles previos

- [x] 1.1 Correr C1 a C4 de `plenitud-prod-01-controles.sql` y guardar el resultado en `workspace/Plenitud/T-75757/` (no versionado).
  Verificación: C1 da 1.119 por 2.495.333,916 con 17 menores a 1 por 2,257; C2 una sola fila, la 13563; C3 sin cierres de
  `MOD_FONDOS` desde el 15/12/2026; C4 trae el talonario 10307 y la cuenta 13797 (2.8.10.95.01).
- [x] 1.2 Con ok, crear la tabla con `plenitud-prod-01b-crear-tmp-resp.sql` y sumarla a
  `docs/explorations/75757-objetos-temporales-plenitud-prod.md` (tabla y `DROP`). Verificación: `TMP_75757_DEV_RESP` existe vacía.

## 2. Lote y previsualización

- [x] 2.1 Con ok, correr `plenitud-prod-02-cargar-lote.sql`. Verificación: devuelve `FILTRO`, `CANTIDAD` 1102 y `SALDO_TOT`
  2.495.331,659; `TMP_75757_DEV_RESP` tiene 1.102 filas con ese `FILTRO`. Anotar el `FILTRO` en esta tarea. Corrido a mano por el
  desarrollador el 17/12/2026, con el literal partido en dos llamadas (con conexión UTF8 un literal admite hasta 16.383
  caracteres): **FILTRO 9602729**, 1.102 saldos por 2.495.331,659, todos seleccionados en el lote.
- [x] 2.2 Correr `plenitud-prod-03-previsualizar.sql` con el `FILTRO`. Verificación: 1.102 devoluciones por 2.495.331,66, con fecha
  15/12/2026 salvo las de saldos del 16 y 17/12, y sin `RESULTADO = 0`. Hecho el 17/12/2026: 807 al 15/12 por 1.481.747,659, 1
  al 16/12 por 25.001 y 294 al 17/12 por 988.583.

## 3. Generación

- [x] 3.1 Con ok, correr `plenitud-prod-04-generar.sql` con el `FILTRO`. Rollback: `plenitud-prod-05-rollback.sql` (solo sin
  asientos). Verificación: `RESULTADO` 1 y `DEVOLUCIONES` 1102. Hecho por el agente el 17/12/2026: `RESULTADO` 1, 1.102.
- [x] 3.2 Correr C1 y C5 de `plenitud-prod-01-controles.sql`. Verificación: C1 deja solo los 17 menores a 1 por 2,257; C5 muestra
  1.102 movimientos por 2.495.331,66 en D-0001, correlativos desde el número anotado en 1.1, con `COD_USUARIO` 1304 y fechas 15, 16
  y 17/12. Hecho el 17/12/2026: C1 17 por 2,257; C5 1.102 movimientos D-0001-00003042 a D-0001-00004143 (807 al 15/12,
  1 al 16/12 y 294 al 17/12), caja 1304, creó 246, `MOD_SERVSO`, tipo 10368; debe 13563 y haber 13797 por 2.495.331,659;
  todos sin asiento.

## 4. Contabilidad y control

- [x] 4.1 Avisar a contabilidad (Sandra Garro) para que importe los asientos de las devoluciones. Verificación: C5 con
  `SIN_ASIENTO` en 0, y cada asiento debita la 13050501 con el documento del cliente y acredita la 28109501 (sin tercero: la
  cuenta tiene `ASIGNA_TERCEROS` 0, igual que en las devoluciones del 27/11). Hecho el 17/12/2026: 1.102 asientos, debe
  13050501 por 2.495.331,659 con el documento del cliente en las 1.102 líneas, haber 28109501 por el mismo importe.
- [x] 4.2 Correr el control de clientes (abm/control_informes_contable, `PROC_GEN_CONTROL_INFORMES`) a la fecha del día y
  compararlo con la última corrida registrada en la tarea #7306. Verificación: los terceros de las devoluciones no suman
  diferencias nuevas, y se anotan en el ticket la cantidad que no concilia, la suma sin signo y la diferencia neta.
  Hecho el 17/12/2026: transacción **3728621** (corte 17/12) contra 3728395. Los 1.065 documentos de las devoluciones quedan
  igual (1 no concilia antes y después, mismo sin signo). El total pasa de 648 a 665 no concilian, de 194.304.840 a 196.779.832
  sin signo y de -48.383.617 a -45.420.094 neto, por 128 documentos ajenos a este change (movimientos cargados entre las dos
  corridas; el mayor, Ardila Mesa, concilia por el script 10 de la tarea 7306). Sin publicar en el ticket, a pedido del
  desarrollador.

## Workflow follow-up

- Change aparte: por qué `abm/devolucion_masiva_saldos_favor` falla al importar este Excel (1.119 filas) en plenitud-prod.
- Los 17 saldos menores a 1 (2,257): definir con contabilidad si se ajustan o se dejan.
- Borrar `TMP_75757_DEV_RESP` con el resto de los objetos temporales al cerrar la conciliación.
