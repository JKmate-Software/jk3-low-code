# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01. `jkmate-apply` pide la confirmación del desarrollador sobre cada grupo de scripts antes
de aplicarlos. Los objetos nuevos (01, 02) llevan su inverso en el encabezado. La ejecución (03) es
destructiva y su respaldo lo hace el propio SP en `RESPALDOS_FIX_IVA_CRIPTAS`, con el script de reversión
ya escrito en `db-scripts/comprobantes/rollback/fix-iva-criptas-migradas-rollback.sql`.

## Estado (2026-11-24)

Todas las tasks completas. `PROC_FIX_IVA_CRIPTAS_MIGRADAS` y `RESPALDOS_FIX_IVA_CRIPTAS` ya no existen
en tepic-prod: la reversión es `rollback/fix-iva-criptas-migradas-respaldo-volcado.sql`. Lo que sigue
es la pausa del 2026-11-23, como registro.

## Estado (pausa del 2026-11-23)

Para retomar con `jkmate-apply`:
- Aplicado en tepic-prod: 01 (tabla), 02 (SP) y 03 (ejecución). Los tres están en
  `db-scripts/comprobantes/aplicados/20261123-0*.sql`. No queda ningún script del change en `pendientes/`.
  `FECHA_HORA_RESPALDO` de la ejecución: `2026-11-23 19:55:47.4410`.
- `PROC_FIX_IVA_CRIPTAS_MIGRADAS` y `RESPALDOS_FIX_IVA_CRIPTAS` siguen en tepic-prod: se borran en 5.2.
- Pendiente, y nada depende del agente sin una respuesta del desarrollador:
  - 2.4: los números del reporte ya están registrados; falta que el desarrollador confirme que avisó a
    la contadora.
  - 3.1: la decisión sobre las 8 facturas de 2026 (la lista está en la task).
  - 4.2: la verificación de la contadora en el panel 914, con captura o descripción.
  - 5.1 y 5.2: solo después de 4.2 y con ok explícito. El volcado se genera con un `SELECT` sobre
    `RESPALDOS_FIX_IVA_CRIPTAS` (30 filas); después van los `DROP`, con `change`.
- Notas operativas:
  - En tepic-prod, evitar `WHERE EXISTS` correlacionados sobre tablas grandes: usar joins o listas
    literales de claves.
  - `PROC_LIST_RECUPERO_IVA` de un mes tarda más de 2 minutos.
  - `registrar-aplicado.ps1` solo admite DESARROLLO: para tepic-prod el registro se hace a mano, con
    encabezado `Base: tepic-prod | Modo: firebird-clientes`.

## 1. Tabla de respaldo y SP

- [x] 1.1 Aplicar `db-scripts/comprobantes/pendientes/01-respaldos-fix-iva-criptas.sql` y verificar en
  `RDB$RELATIONS` que `RESPALDOS_FIX_IVA_CRIPTAS` existe, con la PK `PK_RESPALDOS_FIX_IVA_CRIPTAS` y vacía.
- [x] 1.2 Antes de aplicar, confirmar que `db-scripts/comprobantes/pendientes/02-proc-fix-iva-criptas-migradas.sql`
  incluye el criterio de saldo de design D8 en el cursor y en el resumen (`CREDITOS`, `ESTADOS_DEUDAS`
  y `EXISTS` sobre `CUOTAS`). Revisar el comentario de alcance de `03-...sql`. Confirmar también que
  ningún `UPDATE` de 02 ni ningún `MERGE` de `rollback/fix-iva-criptas-migradas-rollback.sql` escribe
  `TOTAL`, `NETO_CALC` ni `IVA_CALC` (columnas calculadas, design Context). Después aplicar 02 y
  verificar `RDB$VALID_BLR = 1` para `PROC_FIX_IVA_CRIPTAS_MIGRADAS`.
  - Nota del apply (2026-11-23): el criterio D8 y el comentario de alcance de 03 ya se incorporaron. El
    primer intento de aplicar 02 falló con `Attempted update of read-only column` (escribía columnas
    calculadas) y no creó nada; falta corregirlo y pedir un ok nuevo.
  - Nota del apply (2026-11-23, segundo intento): 02 y el rollback ya no escriben `TOTAL`, `NETO_CALC`
    ni `IVA_CALC` (COMPUTED BY confirmado en `RDB$FIELDS`); el descuento además pone `NO_GRAVADO = 0`.
    Aplicado con ok nuevo, `RDB$VALID_BLR = 1`. Registrado en
    `aplicados/20261123-02-proc-fix-iva-criptas-migradas.sql`.
- [x] 1.3 Verificar las validaciones (spec "Validación de parámetros"):
  - `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2026-03-31', 1)` devuelve `RESULTADO = 0` con el mensaje del tope
    2025-12-31.
  - `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', NULL)` y `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 2)`
    devuelven `RESULTADO = 0`.
  - `RESPALDOS_FIX_IVA_CRIPTAS` sigue vacía.
  - Resultado (2026-11-23): los tres casos devuelven `RESULTADO = 0` con su mensaje; respaldo vacío.

## 2. Simulación y ejecución

- [x] 2.1 Simular con `SELECT * FROM PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 1)` y verificar (spec
  "Modo simulación"):
  - `RESULTADO = 1`, `FACTURAS = 11`, `RENGLONES = 11`, `DESCUENTOS = 8` e `IVA_RENGLONES = 44.862,887`
    (relevamiento del 2026-11-23, design D8). Si da menos, identificar qué créditos salieron del alcance
    (terminaron de rendir o cambiaron de estado). Nunca debería dar más.
  - `IVA_CABECERAS` igual a `SUM(COMPROBANTES.IVA)` de esas facturas (≈ 41.443,05), calculado con una
    consulta aparte. Ninguna es mixta: todas tienen un único renglón con IVA.
  - Ninguna factura de contado (`COD_CREDITO` nulo) entra en el conteo.
  - `RESPALDOS_FIX_IVA_CRIPTAS` sigue vacía.
  - Anotar el tiempo de respuesta y la suma de `COMPROBANTES.TOTAL` de las facturas alcanzadas (control
    para 2.3).

  Si algún número no coincide, parar y revisarlo con el desarrollador antes de 2.2.

  Resultado (2026-11-23): `RESULTADO 1`, `FACTURAS 11`, `RENGLONES 11`, `DESCUENTOS 8`,
  `IVA_RENGLONES 44.862,887`, `IVA_CABECERAS 41.443,053`. Consulta aparte: `SUM(COMPROBANTES.IVA)`
  41.443,057 (0,004 de redondeo del migrado), 0 de contado, respaldo vacío. **Control para 2.3:
  `SUM(COMPROBANTES.TOTAL)` = 300.462,15.** Tiempo de respuesta sin medición precisa (sin demora
  perceptible).
- [x] 2.2 Con ok puntual del desarrollador (fuera de horario si es posible), aplicar
  `db-scripts/comprobantes/pendientes/03-ejecutar-fix-iva-criptas-migradas.sql`. Verificar que devuelve
  los mismos números que 2.1 y anotar el `FECHA_HORA_RESPALDO` de la ejecución (`SELECT DISTINCT` sobre
  `RESPALDOS_FIX_IVA_CRIPTAS`).
  - Resultado (2026-11-23): mismos números que 2.1. `FECHA_HORA_RESPALDO` = `2026-11-23 19:55:47.4410`.
    Registrado en `aplicados/20261123-03-ejecutar-fix-iva-criptas-migradas.sql`; respaldo en
    `rollback/20261123-fix-iva-criptas-migradas-rollback.sql`.
- [x] 2.3 Verificar el resultado (specs "Renglón corregido como exento", "Descuentos del renglón con el
  patrón exento", "Cabecera sin cambio de total", "Respaldo previo reversible"):
  - Volver a simular devuelve `RENGLONES = 0` (idempotencia).
  - En las facturas respaldadas: `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO = TOTAL` en todas, y la
    suma de `TOTAL` es igual al control de 2.1.
  - `RESPALDOS_FIX_IVA_CRIPTAS` tiene `FACTURAS` filas `COMPROBANTES` (11), `RENGLONES` filas
    `DET_COMPROBANTES` (11) y `DESCUENTOS` filas `DET_COMPROBANTES_DESCUENTOS` (8).
  - 10407 M-0001-00068795: renglón `'Exento'` con `NETO`/`NETO_CALC`/`TOTAL` 48.987,999 e IVA en 0;
    descuento con `IMPORTE` 6.564,8 y `TOTAL`, `NETO`, `EXENTO`, IVA, `NETO_CALC` e `IVA_CALC` en 0; cabecera con `NETO` 42.423,2 (± 0,001),
    `IVA` 0 y `TOTAL` 42.423,2.
  - 10407 M-0001-00008506 (de contado, sin crédito) conserva su IVA 5.117,241: las facturas sin saldo no
    se tocan.
  - Las agrupaciones 11002, 11004 y 11005 mantienen su IVA (conteo igual al relevado).
  - Resultado (2026-11-23):
    - Re-simulación: `RENGLONES = 0`.
    - Las 11 cabeceras cumplen `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO = TOTAL` (diferencia 0) y
      `SUM(TOTAL)` = 300.462,15, igual al control de 2.1. 7 quedaron con `IVA` 0 y 4 con `IVA` 0,001
      (M-0001-00027799, -00035382, -00049569, -00068795): es el redondeo del migrado que ya preveía
      el ± 0,001 de `NETO`.
    - Respaldo: 11 `COMPROBANTES`, 11 `DET_COMPROBANTES` y 8 `DET_COMPROBANTES_DESCUENTOS`.
    - M-0001-00068795: renglón `'Exento'`, `NETO`/`TOTAL` 48.987,999, `NETO_CALC` 48.988 (redondeo de
      la columna calculada), IVA 0. Descuento con `IMPORTE` 6.564,8 y todo lo demás en 0. Cabecera con
      `NETO` 42.423,199, `IVA` 0,001 y `TOTAL` 42.423,2.
    - M-0001-00008506 (contado) conserva `IVA` 5.117,241.
    - 11002/11004/11005: no había un conteo previo con el que comparar. El SP filtra por
      `COD_AGRUPACION IN (11003, 11014, 11015, 11016)`, así que no puede tocarlas.
- [x] 2.4 Verificar el efecto en el reporte: `PROC_LIST_RECUPERO_IVA` para un día de 2026 con cobros de
  cuotas de créditos de criptas (elegir uno de la consulta de 2.3) muestra esas filas con `IVA = 0` y el
  importe en `NO_GRAVADO`. Comparar contra la misma consulta corrida antes de 2.2. Registrar en el change
  el total de IVA de septiembre de 2026 antes y después. Avisar a la contadora que las facturas sin
  saldo conservan el IVA migrado: 2 de ellas tuvieron cuotas rendidas en 2026 (IVA 27.408,828).
  - Avance (2026-11-23): de las 11 facturas, solo el crédito 82095 (M-0001-00082095) tuvo cuotas rendidas
    en 2026 (24 días, la última el 2026-10-24). `PROC_LIST_RECUPERO_IVA('2026-09-12', '2026-09-12')`,
    fila A-L002-00056574 (cuotas 155-157): antes `NO_GRAVADO` 258,62 e `IVA` 41,38; después
    `NO_GRAVADO` 300 e `IVA` 0 (total 300 en los dos casos).
  - Septiembre de 2026 antes: 10.579 filas, `IVA` 1.095.776,19, `NO_GRAVADO` 3.751.285,10, `NETO`
    6.847.841,57, `TOTAL` 11.694.902,96. Después: 10.579 filas, `IVA` 1.095.652,05 (−124,14),
    `NO_GRAVADO` 3.751.409,24 (+124,14), `NETO` y `TOTAL` sin cambios. Los 124,14 son los 3 cobros de
    septiembre del crédito 82095 (12, 19 y 26), de 41,38 cada uno.
  - Contadora avisada (confirmado por el desarrollador, 2026-11-24).

## 3. Facturas de 2026

- [x] 3.1 Listar las 8 facturas de 2026 con renglón de las agrupaciones 11014/11015 con IVA (talonario,
  número, fecha, cliente, renglón e IVA; 4.780,13 en total). Revisarlas con la contadora junto al
  desarrollador y registrar en el change qué se decide (dejarlas, corregirlas a mano o por otro change).
  Necesita confirmación explícita del desarrollador sobre la decisión.
  - Lista (2026-11-23), IVA total 4.780,13. Ninguna tiene `COD_CREDITO` y en todas el IVA de cabecera
    es igual al del renglón:

    | Talonario | Número | Fecha | Cliente | Agr. | Artículo | Total renglón | IVA |
    |---|---|---|---|---|---|---|---|
    | 10406 | C-0001-00142223 | 2026-01-02 | 56178 | 11014 | TERRENO CONSTRUIDO ESPERANZA | 1.950,00 | 268,97 |
    | 10406 | C-0001-00142224 | 2026-01-02 | 56180 | 11014 | TERRENO CONSTRUIDO CANAA LINEA 1-57 | 31.445,00 | 4.337,24 |
    | 10286 | D-0002-00000116 | 2026-01-27 | 54179 | 11015 | TERRENO SIN CONSTRUIR GALILEA EFG LINEAS 55-63 | 311,51 | 42,97 |
    | 10286 | D-0002-00000128 | 2026-01-27 | 37850 | 11015 | TERRENO SIN CONSTRUIR GALILEA LINEAS 28-36 E EN ADELANTE | 161,54 | 22,28 |
    | 10286 | D-0002-00000129 | 2026-01-27 | 51426 | 11015 | TERRENO SIN CONTRUIR JORDAN E EN ADELANTE | 53,10 | 7,32 |
    | 10286 | D-0002-00000131 | 2026-01-27 | 54249 | 11015 | TERRENO SIN CONSTRUIR GALILEA EFG LINEAS 55-63 | 311,51 | 42,97 |
    | 10286 | D-0002-00000132 | 2026-01-27 | 53889 | 11015 | TERRENO SIN CONSTRUIR GALILEA C DE LINEAS 37-45 | 122,49 | 16,90 |
    | 10280 | N-0001-00000997 | 2026-01-30 | 55287 | 11015 | TERRENO SIN CONSTRUIR GALILEA LINEAS 46-54 G EN ADELANTE | 300,72 | 41,48 |

    Decisión (desarrollador, 2026-11-24): no se tocan. Las 8 facturas de 2026 conservan su IVA.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): no aplica. El change no toca formularios, solo datos y objetos
  de BD en tepic-prod. Dejar constancia.
  - Constancia (2026-11-23): no se corrió Playwright; el change no tiene formulario asociado.
- [x] 4.2 Verificación manual: la contadora (o el desarrollador en su nombre) confirma, sobre el reporte
  de recupero de IVA de septiembre de 2026 del exportador (panel 914), que las cuotas de criptas exentas
  ya no muestran IVA. Necesita confirmación explícita del desarrollador, con captura o descripción de lo
  visto.
  - Confirmado por el desarrollador (2026-11-24), con captura del exportador: factura hija
    H-0009-00079375 (talonario 10412, timbrada 2026-10-03, UUID 50181402-A368-4ACD-B477-6B0636F3C34B),
    origen M-0001-00082095: `NETO` 0, `NO_GRAVADO` 300, `IVA` 0, `TOTAL` 300. "Lo arreglado se ve bien".

## 5. Limpieza de objetos temporales

- [x] 5.1 Con 4.2 cumplida y ok explícito del desarrollador (design D9), volcar `RESPALDOS_FIX_IVA_CRIPTAS`
  a `db-scripts/comprobantes/rollback/fix-iva-criptas-migradas-respaldo-volcado.sql`, como `UPDATE` por
  clave primaria con los valores previos. Verificar que tiene una sentencia por fila del respaldo.
  - Resultado (2026-11-24): 30 `UPDATE` (11 `COMPROBANTES`, 11 `DET_COMPROBANTES`, 8
    `DET_COMPROBANTES_DESCUENTOS`), igual a las 30 filas del respaldo. Claves verificadas contra la PK de
    cada tabla. Ok del desarrollador el 2026-11-24.
- [x] 5.2 En tepic-prod, en este orden: `DROP PROCEDURE PROC_FIX_IVA_CRIPTAS_MIGRADAS` y después
  `DROP TABLE RESPALDOS_FIX_IVA_CRIPTAS`, con `change`. Verificar en `RDB$PROCEDURES` y `RDB$RELATIONS`
  que ya no existen.
  - Resultado (2026-11-24): los dos `DROP` aplicados con ok del desarrollador, con `change`. Verificación:
    0 filas en `RDB$PROCEDURES` y 0 en `RDB$RELATIONS`.

## Workflow follow-up

- Si el change `apt-tarea-5963-cruce-recupero-iva-mayor` ya está aplicado, volver a correr
  `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')` y anotar cómo cambian las diferencias.
- Archivar con `jkmate-archive` después de 5.2. El SP y la tabla son temporales: no se adoptan ni se suben
  al repositorio de migraciones (ni 01, ni 02, ni 03).
