# Design

## Context

Ver proposal.md (Why). Estado actual, sobre la versión vigente en PLENITEST (migración 38 aplicada):

- `PROC_PROCESAR_PAGOS_YF` solo carga las variables `PUNITORIO`/`GASTOS` dentro del recorrido de pago parcial. En el
  cobro total llegan NULL, se pasan a 0 y se mandan como tope global (`PGASTOS_AUX`/`PPUNITORIO_AUX`) a
  `PROC_PROCESAR_PAGOS_YF_DET_COMP`.
- `DET_COMP` recorre las cuotas sin factura previa de `SEMI_PAGOS_MOSTRADOR` y recorta el punitorio y los gastos de cada
  una a ese tope. Con tope 0 no inserta la línea de punitorio (`DET_COMPROBANTES_GASTOS`) ni la de gastos, no ejecuta
  los `UPDATE` de `PUNITORIO`/`GASTOS` en la cuota, y las líneas de la cuota van por lo cobrado completo.
- El tope tampoco compara contra un saldo que se descuente entre cuotas: cada cuota se compara contra el mismo tope, y
  en pago parcial con varias cuotas el valor es el de la última cuota recorrida.
- En el bloque de cargos del cobrador (`DET_COMPROBANTES_CARGOS`), `PUNITORIO_AUX_TOT`/`GASTOS_AUX_TOT` nunca se
  asignan (el tope queda NULL y no recorta) y `NOTA_DEBITO` queda NULL cuando no hay ND, por lo que
  `IF (:NOTA_DEBITO <> 1)` no entra y los recargos no se cargan.
- La rama de ND (cuotas con factura previa) vive en `PROC_PROCESAR_PAGOS_YF_GENND` / `GENNDCOM`, que calculan su propio
  tope y graban el punitorio en un pago nuevo de la cuota apuntando a la ND. Incluye el interés prorrateado de
  `PRJ_TEPIC` (tarea #6335). `DET_COMP` nunca ve esas cuotas.

## Goals / Non-Goals

**Goals:**
- En cobros sin nota de débito, punitorio y gastos de cada cuota sin factura previa correctos en la cuota, la factura y
  el cargo del cobrador, con el mismo tope por cuota en los tres lugares.
- Cobros con nota de débito idénticos a hoy, sin tocar ningún SP de esa rama.

**Non-Goals:**
- Corregir el caso "Generar nota de crédito" con cuotas sin factura previa con punitorio, ni los cobros mixtos con ND.
- `NOTA_CREDITO` NULL en los cargos (descuentos).
- Cambiar firmas, el formulario o los reportes.

## Decisions

### 1. Tope por cuota, activado con el tope global en NULL
`DET_COMP` conserva sus parámetros. Si `PGASTOS_AUX` y `PPUNITORIO_AUX` llegan NULL, cada cuota usa como tope lo que
cubre su `CANCELA`: gastos hasta `CANCELA`, punitorio hasta `CANCELA` menos esos gastos (la misma regla del recorrido
de pago parcial de `PROC_PROCESAR_PAGOS_YF`). Con valor, el bloque de tope global se ejecuta igual que hoy.

Con NULL, el bloque global existente no recorta (`IF (:PUNITORIO > NULL)` no entra), así que el tope por cuota se
agrega a continuación sin reescribir lo existente. En el primer recorrido del modo agrupado (sumas por configuración)
el mismo tope va dentro de la suma con `MINVALUE` (Firebird 3).

- Alternativa descartada: calcular en `YF` un tope global correcto (suma de lo cubierto por cuota). Sigue mal con varias
  cuotas y una parcial, porque `DET_COMP` compara cada cuota contra el total sin descontarlo.
- Alternativa descartada: tope por cuota siempre, sin modo NULL. Cambiaría los cobros con ND ("Generar nota de
  crédito"), que se quieren intactos.

### 2. `PROC_PROCESAR_PAGOS_YF` decide el modo con `NOTA_DEBITO`
Antes de llamar a `DET_COMP`, si `COALESCE(:NOTA_DEBITO, 0) <> 1` pasa los topes en NULL; si no, los de hoy. Así todo
cobro con ND sigue exactamente el camino actual.

### 3. Cargos del cobrador
En el recorrido de cargos, para las cuotas sin factura previa de un cobro sin ND se aplica el mismo tope por cuota
(antes de calcular `PROP_PAGO` e imputar), y las tres condiciones `IF (:NOTA_DEBITO <> 1)` pasan a
`COALESCE(:NOTA_DEBITO, 0) <> 1`. Resultado: `CARGOS_ACTUALIZAR_COMPROBANTES` imputa lo cobrado menos punitorio y
gastos, y `CARGAR_RECARGOS_DESCUENTOS` carga punitorio y gastos en `RECARGOS` del cargo de la factura, que es el diseño
original del bloque. En cobros sin ND no hay cuotas con factura previa con punitorio o gastos (si las hubiera,
`NOTA_DEBITO` sería 1), así que el `COALESCE` solo alcanza a cuotas sin factura previa.

### 4. Descuento prorrateado sobre la línea de punitorio
`PROC_INSERT_DETCOMP_DESC_XDETFI` prorratea el descuento de la cuota sobre las líneas de `DET_COMPROBANTES` y de
`DET_COMPROBANTES_GASTOS` del mismo filtro. Con punitorio facturado, la línea de punitorio entra en ese prorrateo. Es
el comportamiento ya previsto por ese SP (lee `D.TOTAL` de la línea, no el `IMPORTE` del filtro); no se cambia.

### 5. Validar la configuración antes de grabar
Al aplicar se vio que `DET_COMP`, ante punitorio sin `COD_GASTO` o gastos sin artículo de gastos de cobranza, corta con
`ERROR` sin excepción ni `RESULTADO = 0`: `YF` no lo detecta y el cobro queda grabado con la factura incompleta (sin
`PROC_ACT_TOTAL_COMPRO_DE_DET`). En PLENITEST ningún perfil tiene `COD_ARTICULO_GASTOS_COBRANZA`. Por eso `YF`, en un
cobro sin nota de débito que factura punitorio o gastos (con el mismo tope por `CANCELA`), valida esa configuración
antes de cualquier escritura (junto a la validación del movimiento de fondos) y, si falta, devuelve `RESULTADO = 0` y
`ERROR` sin grabar nada. Decidido con el desarrollador el 2026-12-03.

- Alternativa descartada: si falta la configuración, seguir sin discriminar ese concepto. Nunca bloquea, pero el
  punitorio o los gastos se seguirían perdiendo sin aviso.

## Risks / Trade-offs

- [Cobros con punitorio sin categoría de moratorio] Hoy no fallan porque el punitorio nunca llega a `DET_COMP`; ahora
  se rechazan con un mensaje claro (Decision 5). -> El formulario ya exige "Cat. Cliente Moratorio" con punitorio
  (salvo `PRJ_TEPIC`) y `YF` toma `COD_GASTO` del perfil si no viene. Verificar el perfil del cliente antes de
  desplegar.
- [Gastos de cobranza sin artículo en el perfil] Mismo caso: el cobro con gastos se rechaza hasta configurar
  `PERFIL_IMPUT_FACT.COD_ARTICULO_GASTOS_COBRANZA` (ningún perfil de PLENITEST lo tiene). -> Configurarlo en PLENITEST
  para la prueba 3.3 y verificarlo en el cliente antes de desplegar.
- [Cambio visible en todas las instalaciones] La factura pasa a discriminar punitorio y gastos (mismo total), y la
  cuota los guarda. -> Es el comportamiento esperado; se avisa en la tarea.
- [`abm/movimientosfondos` también usa `setProcesarPagosYF`] -> Misma lógica, misma firma; probar un cobro desde ahí.
- [Pago parcial que no cubre el punitorio] Lo cobrado va primero a gastos y punitorio: la factura lleva la línea de la
  cuota en 0 y el punitorio no cubierto no pasa al pago pendiente (el saldo pendiente ya se calculaba así). Visto en la
  prueba 3.5 (M-0012-00421685). -> Comportamiento previo, fuera de alcance; queda para otro change si hace falta.
- [Caso "Generar nota de crédito" sigue perdiendo el punitorio de cuotas sin factura previa] -> Documentado como
  limitación; queda para otro change coordinado con quien mantiene la rama de ND.

## Migration Plan

1. Respaldos en `db-scripts/imputyfacturacion/rollback/` (ya extraídos de la versión vigente).
2. Aplicar en DESARROLLO (PLENITEST) `DET_COMP` y después `YF` (`DET_COMP` primero: con la versión nueva de `YF` y la
   vieja de `DET_COMP`, el tope NULL no recortaría y pasaría el punitorio completo aun en pago parcial).
3. Probar los escenarios de la spec desde `abm/imputyfacturacion`.
4. Despliegue al cliente: además de estos dos SP, las versiones vigentes de `PROC_PROCESAR_PAGOS_YF_GENNC` (migración 7)
   y lo de las migraciones 32 y 38, que el cliente no tiene.
5. Rollback: correr los dos `-rollback.sql` (en orden inverso).
