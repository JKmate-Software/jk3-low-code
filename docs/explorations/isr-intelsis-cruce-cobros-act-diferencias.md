# Diferencias ISR Intelisis vs `PROC_COBROS_ACT` (tepic-prod)

Change: `apt-isr-intelsis-cruce-cobros-act`. Estrategia: `isr-intelsis-cruce-cobros-act.md`.
Fuente: `TMP_CRUCE_ISR` / `TMP_CRUCE_ISR_HIST` en tepic-prod. Solo códigos (contrato, propuesta,
`MIG_ID`); sin nombres de clientes.

## Corrida 1 — 2026-11-20 (corrida inicial)

`TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'corrida inicial')`, ejecutada a mano por el
desarrollador. Duración: **1 min 23 s** (17:10:42 → 17:12:05, hora del servidor).

| Dato | Valor |
|---|---|
| Filas de `PROC_COBROS_ACT` (`FILAS_RES`) | 22.131 |
| Propuestas en el resultado | 15.341 |
| Contratos del Excel | 14.585 |
| `AMBOS` | 14.558 |
| `SOLO_EXCEL` | 27 |
| `SOLO_PROD` | 783 |

### Conteo por `CLASIFICACION` × `MOTIVO_PRINCIPAL`

| Clasificación | Motivo | Contratos |
|---|---|---|
| `SOLO_EXCEL` | `SIN_CAUSA_DETECTADA` | 21 |
| `SOLO_EXCEL` | `TIPO_EXCLUIDO` | 5 |
| `SOLO_EXCEL` | `SIN_MIG` | 1 |
| `SOLO_PROD` | `SIN_MIG` | 601 |
| `SOLO_PROD` | `SIN_CAUSA_DETECTADA` | 182 |
| **Total** | | **810** (= 27 + 783) |

### Ejemplos (3 por grupo)

**`SOLO_EXCEL` / `SIN_CAUSA_DETECTADA` (21)**: los 21 tienen propuesta tipo 1017 (Servicios
Funerarios), un solo contrato JK3 en la ventana y con crédito, tipo de contrato `TERRENOS Y NICHOS`,
`JK_ESTADOS` NULL (el estado del contrato no cruza con `ESTADOS_CONTRATOS`) y artículos `LOCAL-*`.

| Contrato Excel | `MIG_ID` / propuesta | Contrato JK3 | Fecha JK3 | Artículo Excel | `JK_ESTADOS` |
|---|---|---|---|---|---|
| MA10012 | 118100 | 135274 | 2024-11-17 | LOCAL-0129 | NULL |
| MA5102 | 93497 | 114266 | 2021-01-23 | LOCAL-0084 | NULL |
| MA6282 | 97625 | 119038 | 2021-12-11 | LOCAL-0061 | NULL |

**`SOLO_EXCEL` / `TIPO_EXCLUIDO` (5)**: propuesta tipo 1013 (Necesidad Inmediata), que
`PROC_COBROS_ACT` excluye; contratos vigentes, en la ventana y con crédito.

| Contrato Excel | `MIG_ID` / propuesta | Contratos JK3 | Fecha JK3 | Artículos Excel |
|---|---|---|---|---|
| CEN6859 | 121641 | 137712 | 2025-04-02 | ATAU-4600 |
| CEN6894 | 122913 | 138155, 138156 | 2025-04-29 | ATAU-4200, SERV-0007 |
| PVA2426 | 126413 | 140586–140588 | 2025-10-04 | SERV-0010, SERV-0031 |

**`SOLO_EXCEL` / `SIN_MIG` (1)**: MA9593 (fila 15.950, venta 2024-08-06, LOCAL-0108). Existe un
`MIG_CONTRATO` con `MOVID` = MA9593, pero su `CONTRATO` es NULL, así que el puente no lo resuelve.

**`SOLO_PROD` / `SIN_MIG` (601)**: propuestas sin `MIG_CONTRATO`. Los ejemplos son tipo 1022
(Factura JDSJ), contrato del mismo tipo, concluido, fecha 2021-01-06, con crédito.

| Propuesta | Tipo | Contrato JK3 | Fecha | Estado |
|---|---|---|---|---|
| 131268 | 1022 Factura JDSJ | 144168 | 2021-01-06 | CONCLUIDO |
| 131269 | 1022 Factura JDSJ | 144169 | 2021-01-06 | CONCLUIDO |
| 131270 | 1022 Factura JDSJ | 144170 | 2021-01-06 | CONCLUIDO |

**`SOLO_PROD` / `SIN_CAUSA_DETECTADA` (182)**: tienen `MIG_CONTRATO` con Financiamiento en la
ventana, pero el contrato migrado no figura en el Excel.

| Propuesta / `MIG_ID` | Contrato migrado | `MIG_ESTATUS` | Financiamiento | Contrato JK3 en el resultado |
|---|---|---|---|---|
| 93529 | MA5121 | CONCLUIDO | 2021-01-29 | 114315 |
| 93598 | CEN3721 | VIGENTE | 2021-01-30 (2) | 114438 |
| 93673 | FRE647 | VIGENTE | 2021-02-16 (2) | 114551 |

## Análisis por grupo (corrida 1)

Causas confirmadas con `SELECT` sobre tepic-prod (2026-11-20). "Corrección propuesta" queda a
decisión del desarrollador.

### A. `SOLO_PROD` / `SIN_MIG` — 601 propuestas: tipo 1022 "Factura JDSJ"

- **Causa confirmada:** las 601 son propuestas tipo 1022 (Factura JDSJ), 2021–2025 (130 / 108 / 83 /
  133 / 147 por año). Ninguna de las 1.155 propuestas 1022 de la base tiene `MIG_CONTRATO`: no vienen
  de la migración de Intelisis, así que el Excel no las puede tener. `PROC_COBROS_ACT` solo excluye
  1013 y 1016.
- **Corrección propuesta:** excluir el tipo 1022 en `PROC_COBROS_ACT` (arreglo del SP: copia
  `TMP_PROC_COBROS_ACT` + change aparte), o aceptar la diferencia si las Facturas JDSJ deben ir al
  reporte de ISR aunque Intelisis no las tenga. **Decisión del desarrollador.**

### B. `SOLO_PROD` / `SIN_CAUSA_DETECTADA` — 182 propuestas

| Subgrupo | Propuestas | Causa |
|---|---|---|
| B1. Contado | 173 | Confirmada |
| B2. MA9593 | 1 | Confirmada (= grupo E) |
| B3. Otras | 8 | Pendiente |

- **B1 — ventas de contado (173).** Tienen `PLAZO` = 0 en el resultado del SP (179 de sus 190 filas)
  y el último abono el mismo día de la venta o antes (168 filas). El Excel **no tiene ninguna fila con
  plazo 0** (el mínimo es 1, en 4 filas). Intelisis no incluye las ventas de contado en el ISR;
  `PROC_COBROS_ACT` no filtra por plazo ni por condición de venta. Además hay 25 propuestas `AMBOS`
  con alguna fila de `PLAZO` 0 en el SP (27 filas): están en el Excel con plazo > 0, a revisar como
  diferencia de dato de plazo.
  **Corrección propuesta:** excluir contado en `PROC_COBROS_ACT` (por `PLAZO` = 0 o por
  `COD_CONDICION_VENTA`, a definir), arreglo del SP. **Decisión del desarrollador.**
- **B2 — propuesta 117047 (1).** Es el mismo contrato que MA9593 del grupo E.
- **B3 — 8 propuestas pendientes:** 94493 (MA5459, VIGENTE), 95277 (MA5748, CONCLUIDO), 95504
  (MA5828, VIGENTE), 99451 (CEN4518, CANCELADO), 104314 (PVA1438, CANCELADO), 107243 (MA7947,
  VIGENTE), 115412 (MA9401, VIGENTE), 116913 (CEN6404, VIGENTE). Con plazo > 0 y sin `MOVID` en el
  Excel. Causa pendiente.

### C. `SOLO_EXCEL` / `SIN_CAUSA_DETECTADA` — 21 contratos: estado de contrato NULL

- **Causa confirmada:** los 21 contratos JK3 tienen `CONTRATOS.COD_ESTADO_CONTRATO` NULL (tipo de
  contrato 21 "TERRENOS Y NICHOS", talonario 10407, artículos `LOCAL-*`). `PROC_COBROS_ACT` hace
  `INNER JOIN ESTADOS_CONTRATOS E ON E.COD_ESTADO_CONTRATO = C.COD_ESTADO_CONTRATO`, que los descarta.
  En la migración figuran VIGENTE. En toda la ventana hay 24 contratos con estado NULL (tipos no
  excluidos): los 21 del Excel y 3 que no están (propuestas 95853, 101520, 129178).
- **Corrección propuesta:** dato en producción — asignar el estado que corresponda (VIGENTE según la
  migración) a los 21 contratos, con su rollback en `sql-prod/correcciones/`. Alternativa: `LEFT
  JOIN` en el SP (pero entrarían también los 3 que el Excel no tiene). **Decisión del desarrollador**,
  incluido qué hacer con los 3.

### D. `SOLO_EXCEL` / `TIPO_EXCLUIDO` — 5 contratos: propuesta tipo 1013

- **Causa confirmada:** las propuestas 121641, 122710, 122913, 124303 y 126413 son tipo 1013
  (Necesidad Inmediata), que el SP excluye. De las 307 propuestas 1013 con contrato en la ventana,
  302 no están en el Excel y solo estas 5 sí: la exclusión del SP es correcta en general. Las 5 tienen
  Financiamiento en la migración y crédito en JK3 (venta financiada de necesidad inmediata).
- **Revisión (pedida por el desarrollador):** no hay ningún dato que distinga a las 5 de las demás
  1013. Las 5 son `MIG_CONTRATO.MOV` 'Servicios Funerarios' con Financiamiento, igual que otras 103
  propuestas 1013 que no están en el Excel. El plazo del crédito tampoco las separa: 4 tienen 12
  meses, 1 tiene 36 y 1 no tiene dato, mientras que entre las 103 hay 52 a 12 meses y 46 sin plazo.
  En el Excel figuran con plazo 12 y 36 y categorías FERETROS / SERVICIOS FUNERARIOS / SERVICIO
  CREMACION. No hay evidencia de que el tipo esté mal cargado en JK3.
- **Corrección propuesta:** dejarlo como diferencia residual, salvo que el desarrollador sepa por
  qué Intelisis las incluyó. **Pendiente de aceptación.**

### E. `SOLO_EXCEL` / `SIN_MIG` — 1 contrato: MA9593

- **Causa confirmada:** `MIG_CONTRATO` ID 117047 (`MOVID` MA9593, VIGENTE, propuesta 117047) tiene
  `CONTRATO` NULL, así que el puente del cruce no lo resuelve. La propuesta 117047 sí está en el
  resultado del SP (sale como `SOLO_PROD`, B2). Es una falla del puente, no una diferencia real.
- **Corrección propuesta:** completar `MIG_CONTRATO.CONTRATO` = 'Servicios Funerarios MA9593' del ID
  117047 (dato de migración en producción, con rollback) y volver a correr `04`; o aceptarlo como
  coincidencia conocida.

### Decisiones del desarrollador (2026-11-20)

| Grupo | Decisión | Implementación |
|---|---|---|
| A (1022) | Excluir en el SP | `sql-prod/05-tmp-proc-cobros-act.sql` (copia `TMP_PROC_COBROS_ACT`); arreglo definitivo en change aparte |
| B1 (contado) | Excluir en el SP (`PLAZO` = '0') | Ídem |
| C (estado NULL) | VIGENTE (2014) a los 24 contratos | `sql-prod/correcciones/01-estado-contratos-null.sql` + rollback |
| D (1013) | Revisar tipo | Revisado: sin evidencia de tipo mal cargado; queda residual pendiente de aceptación |
| E (MA9593) | — | Sin decisión todavía |

### Aplicado antes de la corrida 2 (2026-11-20, agente con `firebird-clientes`, ok del desarrollador)

- `correcciones/01-estado-contratos-null.sql`: 24 contratos → `COD_ESTADO_CONTRATO` 2014. Verificado:
  los 24 en 2014 y 0 contratos con estado NULL en la ventana; `TMP_CRUCE_ISR` ya muestra
  `JK_ESTADOS` = VIGENTE en los 21 del grupo C (siguen `SOLO_EXCEL` hasta regenerar).
- `05-tmp-proc-cobros-act.sql`: `TMP_PROC_COBROS_ACT` (BLR válido, 2 entradas / 55 salidas, fuente
  idéntica al archivo) y `TMP_REGENERAR_COBROS_ACT` apuntando a la copia (dependencia verificada).
  **El arreglo definitivo de `PROC_COBROS_ACT` (excluir 1022 y contado) requiere un change aparte:
  DESARROLLO + `db-scripts/` + migración.**

## Corrida 2 — 2026-11-20

`TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'TMP_PROC_COBROS_ACT: excluye 1022 y contado;
correccion 01: 24 contratos estado NULL -> VIGENTE')`, ejecutada a mano por el desarrollador.
Duración: **1 min 20 s**. Primera corrida sobre la copia `TMP_PROC_COBROS_ACT`.

| Dato | Corrida 1 | Corrida 2 |
|---|---|---|
| `FILAS_RES` | 22.131 | 21.345 |
| Propuestas en el resultado | 15.341 | 14.570 |
| `AMBOS` | 14.558 | 14.561 |
| `SOLO_EXCEL` | 27 | 24 |
| `SOLO_PROD` | 783 | 9 |

| Clasificación | Motivo | Corrida 2 |
|---|---|---|
| `SOLO_EXCEL` | `SIN_CAUSA_DETECTADA` | 18 (nuevos) |
| `SOLO_EXCEL` | `TIPO_EXCLUIDO` | 5 (grupo D) |
| `SOLO_EXCEL` | `SIN_MIG` | 1 (MA9593) |
| `SOLO_PROD` | `SIN_CAUSA_DETECTADA` | 9 (B3 + 117047) |

**Cerrados respecto de la corrida 1 (795):** 601 del grupo A (1022), 173 del B1 (contado) y 21 del C
(estado NULL). Coinciden con las correcciones registradas.

**Nuevos (18) — efecto colateral del filtro de contado:** `PLAZO` sale de
`CONDICIONES_VENTAS.CANT_PERIODOS_EN_MESES`, y la condición de venta 1 da 0 aunque el crédito tenga
cuotas. Los 18 tienen condición 1 y por eso `PLAZO` '0', pero son créditos reales: 16 contratos
`BR*` con 52 a 111 cuotas (plazo en el Excel 40–52) y PVA1275 / PVA900 con 1–2 cuotas (plazo en el
Excel 1). En la corrida 1 eran `AMBOS`: son las 25 propuestas `AMBOS` con `PLAZO` 0 anotadas en B1.
`PLAZO` = '0' **no** es un criterio confiable de contado.

Criterio alternativo medido sobre los contratos con crédito del B1: 171 tienen 0–1 cuotas y 8 tienen
2–3 cuotas, todos con condición 1. Los 16 `BR*` tienen 52 o más. PVA1275 (1 cuota) y PVA900
(2 cuotas) no se distinguen del B1 ni por cantidad de cuotas ni por fecha de pago. "3 cuotas o
menos" a secas sacaría además 3 propuestas hoy `AMBOS` (con `PLAZO` distinto de 0); combinado con
`PLAZO` = '0' no las toca.

**Contexto del desarrollador (2026-11-20):** las ventas hasta el 31/12/2025 son migradas de
Intelisis; las posteriores se hacen en JakeMate. Por eso `PROC_COBROS_ACT` ya separa con
`IF (:FECHA < '01/01/2026')`: los ajustes para emparejar con Intelisis van solo en ventas migradas, y
2026 no debería necesitarlos.

**Iteración 2 de la copia (`sql-prod/06-tmp-proc-cobros-act-v2.sql`):** los dos filtros se limitan a
`FECHA` < 01/01/2026. Grupo A: 1022 excluido solo en migradas. Grupo B1: contado = `PLAZO` = '0' **y**
3 cuotas activas o menos. Residual esperado del criterio: PVA1275 y PVA900.

### Aplicado antes de la corrida 3 (2026-11-20, agente con `firebird-clientes`, ok del desarrollador)

- `correcciones/02-mig-contrato-ma9593.sql`: `MIG_CONTRATO` ID 117047 → `CONTRATO` 'Servicios
  Funerarios MA9593' (1 fila). `04-resolver-puente-mig.sql` vuelto a correr: los 14.585 contratos del
  Excel tienen `MIG_ID` (MA9593 → 117047), ninguno con 0 o más de 1 coincidencia.
- `06-tmp-proc-cobros-act-v2.sql`: `TMP_PROC_COBROS_ACT` v2 (BLR válido, 2 / 55, fuente idéntica al
  archivo, 13.438 caracteres). `TMP_REGENERAR_COBROS_ACT` sin cambios.

## Corrida 3 — 2026-11-20

`TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'TMP_PROC_COBROS_ACT v2: 1022 y contado (PLAZO 0
y <=3 cuotas) solo < 2026; correccion 02: MIG_CONTRATO MA9593')`, ejecutada a mano por el
desarrollador. Duración: **1 min 22 s**.

| Dato | Corrida 1 | Corrida 2 | Corrida 3 |
|---|---|---|---|
| `FILAS_RES` | 22.131 | 21.345 | 21.361 |
| Propuestas en el resultado | 15.341 | 14.570 | 14.586 |
| `AMBOS` | 14.558 | 14.561 | 14.578 |
| `SOLO_EXCEL` | 27 | 24 | 7 |
| `SOLO_PROD` | 783 | 9 | 8 |

**Cerrados respecto de la corrida 2 (18):** los 16 `BR*` recuperados por el criterio de contado v2,
MA9593 (`SOLO_EXCEL`) y la propuesta 117047 (`SOLO_PROD`), por la corrección 02. Sin diferencias
nuevas. Coincide exactamente con lo anticipado.

**Diferencias que quedan (15):**

| Clasificación | Contrato / propuesta | Grupo | Estado |
|---|---|---|---|
| `SOLO_EXCEL` | CEN6859 / 121641, CEN6866 / 122710, CEN6894 / 122913, CEN6946 / 124303, PVA2426 / 126413 | D (tipo 1013) | Pendiente de aceptación |
| `SOLO_EXCEL` | PVA900 / 93985, PVA1275 / 99745 | B1 (contado: `PLAZO` 0, 1–2 cuotas; Excel plazo 1) | Pendiente de aceptación |
| `SOLO_PROD` | 94493, 95277, 95504, 99451, 104314, 107243, 115412, 116913 | B3 | Sin causa en los datos de JK3 |

**Análisis B3 (8 propuestas):** son créditos reales en ventas migradas (2021–2024), tipo 1017, con
Financiamiento en la migración y 12 a 78 cuotas; ninguna es cesión (`IDCONTRATOCD` NULL). Estado:
4 VIGENTE, 1 CONCLUIDO, 2 CANCELADO (99451 y 104314, cancelados en 2022–2023). Ninguna tiene su
`MOVID` en el Excel. Tres clientes (de 95504, 115412 y 116913) sí figuran en el Excel, pero con otros
contratos (FRE870, CEN6938, MA8257/MA8361), no con estos. 95277 (MA5748) es el contrato de origen de
una cesión de derechos (CEN1052, propuesta 112159, que no está en el Excel ni en el resultado). No hay
un patrón común: la omisión parece del lado de Intelisis. Para confirmarlo hay que mirar esos 8
`MOVID` en Intelisis.

### Pregunta abierta sobre la ventana

En la corrida 1 no se prendió ninguna marca `F_FUERA_VENTANA` ni `F_FIN_FUERA_VENTANA` en las
diferencias: con los datos actuales, medir la ventana por `CONTRATOS.FECHA` o por la fecha del
Financiamiento no cambia el resultado. Ninguna diferencia se explica por la fecha.

### Respuestas de contabilidad (2026-11-20)

Consultadas con [isr-intelsis-diferencias-para-contabilidad.md](isr-intelsis-diferencias-para-contabilidad.md).

| Grupo | Respuesta | Corrección |
|---|---|---|
| D (5, tipo 1013) | JakeMate está bien; Intelisis las incluyó por error, pero ya se pagó el ISR: deben aparecer. Sin tocar los contratos. | SP: excepción por `COD_PROPUESTA` a la exclusión de 1013 (121641, 122710, 122913, 124303, 126413), solo ventas < 2026. |
| B1 (PVA900, PVA1275) | No son contado: en JakeMate se debieron migrar a 1 mes. | Datos: condición de venta 1 → 166 ("1 Mes") en contratos y créditos 115042, 115043, 120818, 120819. |
| B3 (8) | JakeMate está bien; Intelisis las omitió por error, pero ya se informó al gobierno sin ellas: hay que omitirlas. | SP: exclusión por `COD_PROPUESTA` (94493, 95277, 95504, 99451, 104314, 107243, 115412, 116913; 11 contratos), solo ventas < 2026. |

### Aplicado antes de la corrida 4 (2026-11-20, agente con `firebird-clientes`, ok del desarrollador)

- `sql-prod/07-tmp-proc-cobros-act-v3.sql`: `TMP_PROC_COBROS_ACT` v3 (largo del fuente 13.799, BLR válido).
- `sql-prod/correcciones/03-condicion-venta-1-mes.sql` (rollback `03-condicion-venta-1-mes-rollback.sql`):
  4 contratos y 4 créditos verificados con condición 166.

Esperado en la corrida 4: `CANT_SOLO_EXCEL` = 0 y `CANT_SOLO_PROD` = 0.

Para el arreglo definitivo de `PROC_COBROS_ACT`: los 13 códigos de propuesta quedan fijos en la copia;
decidir en ese change si van así o en una tabla de excepciones.

## Corrida 4 — 2026-11-20

Ejecutada por el desarrollador en IBExpert (1m22s). `TMP_CRUCE_ISR(1)` devuelve 0 filas y
`TMP_COBROS_ACT_RES` tiene solo filas de la corrida 4.

| `FILAS_RES` | `PROPUESTAS_RES` | `CONTRATOS_EXCEL` | `CANT_AMBOS` | `CANT_SOLO_EXCEL` | `CANT_SOLO_PROD` |
|---|---|---|---|---|---|
| 21.363 | 14.585 | 14.585 | 14.585 | 0 | 0 |

Se cerraron las 15 diferencias de la corrida 3, como se anticipó. **Ciclo cerrado: no quedan diferencias
de cantidad de contratos.**

## Resumen final

### Corridas (copiado de `TMP_CRUCE_ISR_CORRIDAS`)

| Corrida | Inicio (UTC) | Duración | Observaciones | `FILAS_RES` | `PROPUESTAS_RES` | `CONTRATOS_EXCEL` | `CANT_AMBOS` | `CANT_SOLO_EXCEL` | `CANT_SOLO_PROD` |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 2026-11-20 20:10:42 | 1m23s | corrida inicial | 22.131 | 15.341 | 14.585 | 14.558 | 27 | 783 |
| 2 | 2026-11-20 20:45:51 | 1m20s | `TMP_PROC_COBROS_ACT`: excluye 1022 y contado; corrección 01: 24 contratos estado NULL -> VIGENTE | 21.345 | 14.570 | 14.585 | 14.561 | 24 | 9 |
| 3 | 2026-11-20 21:08:08 | 1m22s | `TMP_PROC_COBROS_ACT` v2: 1022 y contado (PLAZO 0 y <=3 cuotas) solo < 2026; corrección 02: `MIG_CONTRATO` MA9593 | 21.361 | 14.586 | 14.585 | 14.578 | 7 | 8 |
| 4 | 2026-11-20 23:31:41 | 1m22s | `TMP_PROC_COBROS_ACT` v3 (1013 incluidas: 5 propuestas; omitidas por Intelisis: 8 propuestas) + corrección 03 (condición de venta 166 en 115042, 115043, 120818, 120819) | 21.363 | 14.585 | 14.585 | 14.585 | 0 | 0 |

### Causas y correcciones

| Causa | Contratos (corrida en que se detectó) | Corrección | Dónde |
|---|---|---|---|
| Factura JDSJ (tipo 1022) migrada: no viene de Intelisis | 601 propuestas `SOLO_PROD` (1) | Excluir 1022 en ventas < 2026 | SP (copia v2/v3) |
| Ventas de contado migradas (`PLAZO` 0 y hasta 3 cuotas) | 173 `SOLO_PROD` (1) | Excluir en ventas < 2026 | SP (copia v2/v3) |
| Estado de contrato NULL (el `INNER JOIN` con `ESTADOS_CONTRATOS` los perdía) | 24 contratos (1) | Estado 2014 VIGENTE | Datos: `correcciones/01-estado-contratos-null.sql` |
| `MIG_CONTRATO.CONTRATO` NULL en MA9593 | 1 (1) | Completar con el valor del Excel | Datos: `correcciones/02-mig-contrato-ma9593.sql` |
| Necesidad Inmediata (1013) incluidas por error en Intelisis, con ISR ya pagado | 5 `SOLO_EXCEL` | Incluir esas 5 propuestas por código, ventas < 2026 | SP (copia v3) |
| Créditos a 1 mes migrados con condición de venta 1 (0 meses) | 2 `SOLO_EXCEL` | Condición de venta 166 "1 Mes" | Datos: `correcciones/03-condicion-venta-1-mes.sql` |
| Créditos omitidos por error en Intelisis, ya informados sin ellos | 8 `SOLO_PROD` | Excluir esas 8 propuestas por código, ventas < 2026 | SP (copia v3) |

Las tres correcciones de datos tienen su `-rollback.sql` en `sql-prod/correcciones/`.

### Arreglos del SP derivados a otro change

Todo lo que está en `TMP_PROC_COBROS_ACT` v3 (`sql-prod/07-tmp-proc-cobros-act-v3.sql`) tiene que pasar
a `PROC_COBROS_ACT` en un change propio (DESARROLLO + `db-scripts/` + migración), siempre limitado a
ventas < 01/01/2026:

1. Excluir tipo 1022 (Factura JDSJ).
2. Excluir contado: `PLAZO` '0' y crédito con 3 cuotas activas o menos.
3. Incluir las 5 propuestas 1013 (121641, 122710, 122913, 124303, 126413).
4. Excluir las 8 propuestas omitidas por Intelisis (94493, 95277, 95504, 99451, 104314, 107243, 115412, 116913).

Para 3 y 4 hay que decidir si quedan como códigos fijos o en una tabla de excepciones. Se propone
hacerlo después del change de comparación de importes, para juntar todos los ajustes.

### Residuales aceptados

Ninguno: la corrida 4 no tiene diferencias.

### Objetos `TMP_` transferidos (2026-11-20)

No se eliminan: pasan al change de comparación de importes `apt-isr-intelsis-cruce-importes`, que hace
el `DROP` final con `99-tmp-drop.sql` (design D10). Quedan en tepic-prod:

| Objeto | Tipo | Filas |
|---|---|---|
| `TMP_ISR_INTELSIS` | Tabla (Excel cargado + puente a `MIG_CONTRATO`) | 21.382 |
| `TMP_COBROS_ACT_RES` | Tabla (resultado de la corrida 4) | 21.363 |
| `TMP_CRUCE_ISR_CORRIDAS` | Tabla (historial de corridas) | 4 |
| `TMP_CRUCE_ISR_HIST` | Tabla (diferencias por corrida) | 858 |
| `TMP_CRUCE_ISR` | Procedure (cruce por contrato) | — |
| `TMP_REGENERAR_COBROS_ACT` | Procedure (regeneración; usa la copia) | — |
| `TMP_PROC_COBROS_ACT` | Procedure (copia v3 de `PROC_COBROS_ACT`) | — |
