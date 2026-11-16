# Tasks

El script está en `db-scripts/imputyfacturacion/pendientes/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`.
Lo aplica en DESARROLLO `jkmate-apply`, con confirmación del programador. En tepic-test lo aplica a mano el
desarrollador, porque las pruebas corren en la app web `http://192.168.70.19:7100/` (base `JARDINESTEPICTEST`).

Para cada caso de las pruebas se registra: cuota, total T, cancela C, descuento D, `GENERA_NOTA_CRED`, los pagos que
quedan en `CUOTAS`/`CUOTAS_PERIODICAS` (monto, descuento, total, comprobantes), la factura (con
`DET_COMPROBANTES_DESCUENTOS`) y la NC si la hay. Se compara el pago pendiente nuevo contra T - C - D.

## 1. Matriz de pruebas con la versión actual (tepic-test, antes de corregir)

- [ ] 1.1 **Crédito facturado, `GENERA_NOTA_CRED = 0`**: tomar como medición el caso ya corrido en la 4.6 de 6768.
  Fue el crédito 131442, cuota 32: pago 1 = 315,791 y pago 2 = 218,769, cuando lo esperado era 207,83. Registrarlo
  acá sin volver a correrlo.
- [ ] 1.2 **Crédito facturado, `GENERA_NOTA_CRED = 1`**: pago parcial con descuento en otra cuota de un crédito
  facturado (p. ej. la 33 del 131442). Se espera que el pago pendiente quede en T - C, sin absorber D.
- [ ] 1.3 **Cuota periódica facturada, `GENERA_NOTA_CRED = 0`**: pago parcial con descuento. Si en tepic-test no hay
  una cuota periódica facturada impaga, facturarla antes sin cobrarla, o registrar que el caso no tiene datos.
- [ ] 1.4 **Cuota periódica sin factura, `GENERA_NOTA_CRED = 0`**: pago parcial con descuento. Se espera que el
  pendiente sea T - C - D (rama correcta hoy) y que la factura lleve D en `DET_COMPROBANTES_DESCUENTOS`.
- [ ] 1.5 **Cuota periódica sin factura, `GENERA_NOTA_CRED = 1`**: pago parcial con descuento. Se espera que el
  pendiente quede en T - C y que el saldado + el pendiente sumen T + D.
- [ ] 1.6 Comparar los resultados contra la tabla de Context de `design.md`. Si alguna combinación no da lo
  previsto, parar y revisar la Decisión 1 con `jkmate-update` antes de seguir.

## 2. Corrección de `PROC_PROCESAR_PAGOS_YF`

- [ ] 2.1 Extraer el estado actual de `PROC_PROCESAR_PAGOS_YF` en DESARROLLO a
  `db-scripts/imputyfacturacion/rollback/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF-rollback.sql`, con
  `extract_ddl` de `jk3-DESARROLLO`. Verificar que el hash sigue igual al de tepic-test
  (`HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))`). Si cambió, regenerar el script de la 2.2 sobre la
  versión vigente.
- [ ] 2.2 Aplicar `pendientes/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`. Respecto del script 18 de 6768,
  solo cambia el bloque `IF (:PAGO_PARCIAL = 1)`: `SALDO` y `PROP_PAGO` pasan a una sola fórmula, sin
  `GENERA_NOTA_CRED`, y se agrega una línea de "Ultima modificacion" en el encabezado. Verificar
  `RDB$PROCEDURES.RDB$VALID_BLR = 1` para `PROC_PROCESAR_PAGOS_YF`.
- [ ] 2.3 Confirmar con el desarrollador que aplicó el mismo script en tepic-test. Verificar que el hash del SP es
  igual en DESARROLLO y tepic-test.

## 3. Matriz de pruebas con la versión corregida (tepic-test)

- [ ] 3.1 Repetir 1.1 a 1.5 con otras cuotas, o con los mismos créditos o configuraciones si les quedan cuotas. En
  todos los casos, el pago pendiente nuevo tiene que ser T - C - D y la suma de los pagos de capital tiene que ser T.
  Cuando el descuento va en NC, la NC tiene que ser por D y su pago llevar `DESCUENTO = D`. Cuando va en la factura,
  `DET_COMPROBANTES_DESCUENTOS` tiene que llevar D y no tiene que haber NC.
- [ ] 3.2 **Pago parcial sin descuento** (crédito y periódica): los pagos quedan como con la versión anterior
  (C y T - C).
- [ ] 3.3 **Cancelación total con descuento** (un caso de crédito facturado): sigue igual que en las pruebas 4.1 a
  4.4 de 6768.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Correr `npm test -- -g "imputyfacturacion"` (es un smoke genérico, y el change no toca la estructura ni el
  JS del formulario) y verificar que pasa.

## Workflow follow-up

- Cerrar la task 4.6 de `ap-tarea-6768-nc-descuento-prorrateo-conceptos` remitiendo a este change.
- Archivar después de 6768, o en la misma sesión y en orden, con `jkmate-archive`.
- Si hace falta, en un change aparte: analizar y corregir las cuotas ya partidas con el error en tepic-prod y Plenitud.
