# Tasks

El script está en `db-scripts/imputyfacturacion/pendientes/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`.
Lo aplica `jkmate-apply` en tepic-dev (`JARDINESTEPICDEV`, DESARROLLO de la instancia TEPIC), con confirmación del
programador. Las pruebas corren sobre esa misma base, desde la app web `http://192.168.70.19:7200`.

Para cada caso de las pruebas se registra: cuota, total T, cancela C, descuento D, `GENERA_NOTA_CRED`, los pagos que
quedan en `CUOTAS`/`CUOTAS_PERIODICAS` (monto, descuento, total, comprobantes), la factura (con
`DET_COMPROBANTES_DESCUENTOS`) y la NC si la hay. Se compara el pago pendiente nuevo contra T - C - D.

## 1. Matriz de pruebas con la versión actual (tepic-dev, antes de corregir)

- [x] 1.1 **Crédito facturado, `GENERA_NOTA_CRED = 0`**: correr en tepic-dev el caso de la 4.6 de 6768 (crédito
  131442, cuota 32, de 534,56, impaga en tepic-dev), con cancela 300 y descuento 26,73. Comparar contra lo medido en
  tepic-test: pago 1 = 315,791 y pago 2 = 218,769, cuando lo esperado era 207,83.
  - **Resultado (tepic-dev, 2026-11-17, EFRAILES / CAJA FRESNOS 1, módulo Ventas)**: recibo R-0002-00008590
    (`COD_MOVIMIENTO_FONDO` 720183, total 834,56: la cuota 31 completa, 534,56, entra por el cobro en orden, más 300
    de la 32). Cuota 32: pago 1 saldado = 315,791; pago 2 pendiente = **218,769** (esperado 207,83); pago 3 NC
    N-0002-00006633 = -26,73 (categoría DESCUENTO PRONTO PAGO). Idéntico a tepic-test. El recibo queda 10,939 por
    encima de lo imputado (834,56 vs 823,621): es el "Con Dif" de `LIST_FACTHIJAS_A_GENERAR`. **Confirma la fila
    `CUOTAS` / 0 de la tabla de Context.**
- [x] 1.2 **Crédito facturado, `GENERA_NOTA_CRED = 1`**: pago parcial con descuento en otra cuota de un crédito
  facturado (p. ej. la 33 del 131442). Se espera que el pago pendiente quede en T - C, sin absorber D.
  - **Intento 1 (tepic-dev, 2026-11-17), NO válido para 1.2**: se tildó "Generar nota de credito"
    (`CONTROL_FORM_11231`), pero ese control no lo lee ningún evento. `GENERA_NOTA_CRED` sale de
    `chkGeneraNotaCredito`, cuyo título en `form.json` es **"Generar nota de débito"**. El SP recibió
    `GENERA_NOTA_CRED = 0`. Recibo R-0002-00008591 (`COD_MOVIMIENTO_FONDO` 720185, 507,83): 32/2 completa (207,83 +
    NC 10,94) y cuota 33 con cancela 300 y descuento 26,73 → pago 1 = 315,791, pago 2 pendiente = 218,769, NC
    N-0002-00006634 = -26,73. Sirve como segunda medición de la 1.1 (mismo resultado). Falta repetir con
    `chkGeneraNotaCredito` tildado (p. ej. cuota 34).
  - Correr con la cuota 34 del 131442 tildando `chkGeneraNotaCredito`, que hasta las tasks 2.4 y 2.5 dice
    "Generar nota de débito".
  - **Resultado (tepic-dev, 2026-11-17)**: recibo R-0002-00008592 (`COD_MOVIMIENTO_FONDO` 720188, 507,83): 33/2
    completa (207,83 + NC 10,94) y cuota 34 (T 534,56, C 300, D 26,73) → pago 1 saldado = 300, pago 2 pendiente =
    **234,56** (T - C), NC N-0002-00006635 = -26,73. El recibo queda 26,73 por encima de lo imputado. **Confirma la
    fila `CUOTAS` / 1 de la tabla de Context.**
- [x] 1.3 **Cuota periódica facturada, `GENERA_NOTA_CRED = 0`**: pago parcial con descuento. Si en tepic-dev no hay
  una cuota periódica facturada impaga, facturarla antes sin cobrarla, o registrar que el caso no tiene datos.
  - **Sin datos (decisión del desarrollador, 2026-11-17)**: en tepic-dev la única CP facturada impaga es la
    configuración 26962 (cuota 9), con 7 cuotas anteriores impagas que el cobro en orden obligaría a pagar. No se
    factura una CP a propósito para la prueba.
- [x] 1.4 **Cuota periódica sin factura, `GENERA_NOTA_CRED = 0`**: pago parcial con descuento. Se espera que el
  pendiente sea T - C - D (rama correcta hoy) y que la factura lleve D en `DET_COMPROBANTES_DESCUENTOS`.
  - **Resultado (tepic-dev, 2026-11-17)**: configuración 129973, cuota 1 (T 919), C 300, D 45,95 (cargado a mano,
    DESCUENTO PRONTO PAGO). Recibo R-0002-00008593 (`COD_MOVIMIENTO_FONDO` 720190, 300). Pago 1 saldado: `MONTO`
    345,95, `DESCUENTO` 45,95, `TOTAL` 300, factura F-0002-00003537. Pago 2 pendiente = **573,05** (T - C - D). Sin
    NC. Recibo = imputado (sin "Con Dif"). **Confirma la fila `CUOTAS_PERIODICAS` / 0 (correcta).** No se revisó
    `DET_COMPROBANTES_DESCUENTOS` de la factura.
- [x] 1.5 **Cuota periódica sin factura, `GENERA_NOTA_CRED = 1`**: pago parcial con descuento. Se espera que el
  pendiente quede en T - C y que el saldado + el pendiente sumen T + D.
  - **Resultado (tepic-dev, 2026-11-17)**: configuración 130204, cuota 1 (T 919), C 300, D 45,95, tildando
    `chkGeneraNotaCredito`. Recibo R-0002-00008594 (`COD_MOVIMIENTO_FONDO` 720192, 300). Pago 1 saldado = 345,95
    (`DESCUENTO` 0), factura F-0002-00003538; pago 2 pendiente = **619** (T - C, esperado 573,05); pago 3 NC
    N-0002-00006636 = -45,95. Saldado + pendiente = 964,95 = T + D. El recibo cuadra con lo imputado (300), así que
    **no aparece como "Con Dif"**: el error queda oculto y solo infla el saldo de la cuota en D. **Confirma la fila
    `CUOTAS_PERIODICAS` / 1.**
- [x] 1.6 Comparar los resultados contra la tabla de Context de `design.md`. Si alguna combinación no da lo
  previsto, parar y revisar la Decisión 1 con `jkmate-update` antes de seguir.
  - **2026-11-17**: las cuatro combinaciones medidas (1.1, 1.2, 1.4 y 1.5) dan exactamente lo que predice la tabla.
    Solo `CUOTAS_PERIODICAS` / 0 es correcta. La Decisión 1 se mantiene. Créditos: el error se ve como "Con Dif"
    (recibo mayor que lo imputado). CP con `GENERA_NOTA_CRED = 1`: el error no se ve en el recibo; solo deja la cuota
    con D de más pendiente.

## 2. Corrección de `PROC_PROCESAR_PAGOS_YF`

- [x] 2.1 Extraer el estado actual de `PROC_PROCESAR_PAGOS_YF` en tepic-dev a
  `db-scripts/imputyfacturacion/rollback/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF-rollback.sql`, con
  `extract_ddl` de `jk3-TEPIC`. Verificar que el hash sigue igual al de tepic-prod
  (`HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))`). Si cambió, regenerar el script de la 2.2 sobre la
  versión vigente.
- [x] 2.2 Aplicar `pendientes/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`. Respecto del script 18 de 6768,
  solo cambia el bloque `IF (:PAGO_PARCIAL = 1)`: `SALDO` y `PROP_PAGO` pasan a una sola fórmula, sin
  `GENERA_NOTA_CRED`, y se agrega una línea de "Ultima modificacion" en el encabezado. Verificar
  `RDB$PROCEDURES.RDB$VALID_BLR = 1` para `PROC_PROCESAR_PAGOS_YF`.
- [x] 2.3 Verificar en tepic-dev que `PROC_PROCESAR_PAGOS_YF` quedó con `RDB$VALID_BLR = 1` y que su hash ahora
  difiere del de tepic-prod (solo por este script; el resto del circuito sigue igual).

## 2b. Checkbox de NC del formulario

- [x] 2.4 `modificar_control` del control 11228 (`chkGeneraNotaCredito`): título "Generar nota de crédito". El ID
  no cambia.
- [x] 2.5 `modificar_control` del control 11230 (`CONTROL_FORM_11231`): `ACTIVO = 0`.
- [x] 2.6 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca de `form.json` y
  `form.html` el título nuevo de `chkGeneraNotaCredito` y que `CONTROL_FORM_11231` ya no se renderiza.

## 3. Matriz de pruebas con la versión corregida (tepic-dev)

- [x] 3.1 Repetir 1.1 a 1.5 con otras cuotas, o con los mismos créditos o configuraciones si les quedan cuotas. En
  todos los casos, el pago pendiente nuevo tiene que ser T - C - D y la suma de los pagos de capital tiene que ser T.
  Cuando el descuento va en NC, la NC tiene que ser por D y su pago llevar `DESCUENTO = D`. Cuando va en la factura,
  `DET_COMPROBANTES_DESCUENTOS` tiene que llevar D y no tiene que haber NC.
  - **Resultados (tepic-dev, 2026-11-17, EFRAILES / CAJA FRESNOS 1, C 300)**. En todos los casos el recibo es igual a
    lo imputado (ya no queda "Con Dif"):
    - Crédito 131442 cuota 35, sin NC (T 534,56, D 26,73): saldado 326,73, pendiente **207,83**, NC N-0002-00006637.
      Recibo R-0002-00008595 (720194). Antes: 315,791 / 218,769.
    - Crédito 131442 cuota 36, con NC (T 534,40, D 26,72): saldado 326,72, pendiente **207,68**, NC N-0002-00006638.
      Recibo R-0002-00008596 (720196). Antes: 300 / 234,56.
    - CP 129940 sin factura, sin NC (T 919, D 45,95): saldado `MONTO` 345,95 / `TOTAL` 300, pendiente **573,05**,
      factura F-0002-00003539, sin NC. Recibo R-0002-00008597 (720198). Igual que antes (rama ya correcta).
    - CP 130387 sin factura, con NC (T 919, D 45,95): saldado 345,95, pendiente **573,05**, NC N-0002-00006639,
      factura F-0002-00003540. Recibo R-0002-00008598 (720200). Antes: pendiente 619 (T + D en total).
    - No se revisó `DET_COMPROBANTES_DESCUENTOS` de la factura de CP sin NC.
- [x] 3.2 **Pago parcial sin descuento** (crédito y periódica): los pagos quedan como con la versión anterior
  (C y T - C).
  - CP 129797 (T 919): 300 / **619**. Recibo R-0002-00008599 (720202). Crédito 131443 cuota 31 (T 1789,78): 300 /
    **1489,78**. Recibo R-0002-00008600 (720204). Sin cambios respecto de la versión anterior.
- [x] 3.3 **Cancelación total con descuento** (un caso de crédito facturado): sigue igual que en las pruebas 4.1 a
  4.4 de 6768.
  - Crédito 131443: 31/2 completa (1489,78) y cuota 32 completa con D 89,49 (sin NC tildada; la cuota está
    facturada, así que el descuento va en NC): pago saldado `MONTO` 1789,78, NC N-0002-00006640 = -89,49. Recibo
    R-0002-00008601 (720206, 3190,07) = imputado.
- [x] 3.4 **Checkbox de NC**: con el formulario recompilado, tildar "Generar nota de crédito" en un cobro con
  descuento y verificar que el SP recibió `GENERA_NOTA_CRED = 1` (NC emitida por el descuento, según 1.2). El texto
  "Generar nota de débito" y el control 11230 no se ven.
  - En pantalla aparece solo "Generar nota de crédito"; `CONTROL_FORM_11231` no existe en el DOM. Tildado con clic
    real en los casos de cuota 36 y CP 130387: llegó `GENERA_NOTA_CRED = 1` (CP sin factura emitió NC
    N-0002-00006639; sin el flag habría ido el descuento en la factura, como en CP 129940).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Correr `npm test -- -g "imputyfacturacion"` (es un smoke genérico, y el change no toca la estructura ni el
  JS del formulario) y verificar que pasa.
  - **2026-11-17, `--project=DESARROLLO` (tepic-dev): 1 falla de entorno, ajena al change** (cerrada así por decisión
    del desarrollador). El único error del ritual es `pageerror: google is not defined`, lanzado por el script global
    `js/cMapJKMT.js` (la API de Google Maps no carga en tepic-dev). Ya aparecía en la consola antes de aplicar el
    change. El formulario abre y sus controles responden; el resto del ritual no reportó errores.

## Workflow follow-up

- Cerrar la task 4.6 de `ap-tarea-6768-nc-descuento-prorrateo-conceptos` remitiendo a este change.
- Archivar después de 6768, o en la misma sesión y en orden, con `jkmate-archive`. tepic-prod recibe el SP corregido
  por el repositorio central de migraciones.
- Avisar a los cajeros que el checkbox de NC pasa a decir "Generar nota de crédito" (hoy "Generar nota de débito")
  y llevar los cambios de los controles 11228 y 11230 a tepic-prod.
- Si hace falta, en un change aparte: analizar y corregir las cuotas ya partidas con el error en tepic-prod y Plenitud.
