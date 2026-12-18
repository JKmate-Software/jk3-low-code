# Tarea #7277: terceros con documento distinto entre comprobante, movimiento de fondo y asiento

**Tarea:** #7277 | **Ticket:** #75757 | **Base:** plenitud-prod (solo lectura)
**Datos:** 16/12/2026, de 10:30 a 10:36 (hora del servidor) | **Cuenta:** 13050501 (`COD_CUENTA` 4057)

Excel: `workspace/Plenitud/tarea-7277/terceros-documento-distinto-20261216.xlsx`. Tiene datos personales: no se versiona.

## Resultado

Hay **217 casos**, con 547 comprobantes y 468 recibos o movimientos. Los asientos van del 02/03/2025 al 15/12/2026.

| Tipo | Casos | Comprobantes | Recibos y mov. | Débitos | Créditos | Neto |
|---|---:|---:|---:|---:|---:|---:|
| Terceros distintos | 177 | 443 | 390 | 109.175.423,51 | 64.161.371,00 | 45.014.052,51 |
| Mismo tercero: dígito de verificación o formato | 13 | 23 | 6 | 67.896.063,11 | 32.132.712,00 | 35.763.351,11 |
| Mismo tercero: error de tipeo | 13 | 30 | 24 | 4.533.018,00 | 2.197.418,00 | 2.335.600,00 |
| Mismo tercero: mismo nombre, otro número | 8 | 46 | 45 | 548.236,00 | 545.736,00 | 2.500,00 |
| Asiento sin documento | 6 | 5 | 3 | 13.250.000,00 | 5.450.000,00 | 7.800.000,00 |
| **Total** | **217** | **547** | **468** | **195.402.740,62** | **104.487.237,00** | **90.915.503,62** |

- En 130 casos la factura y el recibo están en documentos distintos. Son los que dejan la deuda en un número y el cobro en
  otro.
- En 37 casos los dos están en el mismo documento equivocado y el neto es 0: no generan diferencia en la conciliación.
- 54 casos tienen solo asientos de 2025.

El neto no es la diferencia de la conciliación: es la suma de las líneas listadas.

## Corrección aplicada (2026)

Aplicada en plenitud-prod el 16/12/2026 con el change `ap-tarea-7277-corregir-documento-terceros-2026`. Las cifras de arriba
son anteriores a la corrección.

| Qué se corrigió | Comprobantes | Líneas | 13050501 debe | 13050501 haber |
|---|---:|---:|---:|---:|
| Asientos de facturas | 95 | 280 | 76.987.014 | 0 |
| Asientos de recibos | 272 | 278 | 311.500 | 73.242.603 |
| Detalle de movimientos de fondos | 45 | 85 | - | - |

El saldo de la 13050501 no cambió: debe 31.631.495.824,47 y haber 29.127.688.887,22.

**Exclusiones:** las de `proposal.md`. Tres recibos se corrigieron y se revirtieron el mismo día, porque pagan dos facturas de
documentos distintos y ya tenían el de la primera: X-0010-00317722, R-1012-00019053 y X-0010-00283363. Sus segundas facturas
(M-0012-00778017, R-0022-00097233 y M-0012-00778028) siguen con diferencia, por 102.000, 14.632 y 102.574.

**Efecto en la conciliación** (transacciones 3724790, antes, y 3724813, después): 183 documentos pasan a conciliar y 24 dejan
de hacerlo. Está descontada la reversión de los 3 recibos, que se verificó por saldo sin repetir el control.

| Documentos que dejan de conciliar | Cantidad | Motivo |
|---|---:|---|
| De los 13 clientes con otro documento en Cuentas por Cobrar | 16 | Previsto. Quedan 11 documentos de factura con diferencia, por 22.661.700 |
| Recibos con la factura del 16/12/2026 todavía sin asiento | 3 | La diferencia ya existía en el documento anterior |
| Ajenos a la corrección | 5 | Cambió Cuentas por Cobrar entre las dos corridas (377.483). No se verificó por qué |

## Control de la extracción

| Cruce | Medido en la propuesta | Extraído | Nota |
|---|---|---|---|
| A. Comprobante y cliente contra asiento | 100 (2026) y 222 (2025) | 100 y 222 | Igual |
| B. Cliente del movimiento contra asiento | 250 (2026) | 257 (2026) y 158 (2025) | 2 líneas de 2026 son de un cliente sin documento con el asiento vacío |
| C. Recibo contra factura, cuotas periódicas | 362 (2026) | 362 y 70 (2025) | Igual |
| C. Recibo contra factura, créditos | 15 (2026) | 15 y 8 (2025) | Igual |

- Las 1.015 líneas de asiento distintas de los tres cruces están en el Excel, cada una en un solo caso.
- Ningún movimiento sin cliente paga una cuota facturada en otro documento. Por eso el cruce C no los trae.
- Los saldos de 10 documentos coinciden con los que guardó `LIST_BALANCE_PRUEBA_3RO_CONTAB` en `SEMI_CONTROL_INFORMES`
  (transacción 3722439, del 01/01 al 16/12/2026). No se ejecutó el SP, porque escribe en tablas.

## Casos de la tarea

| Documentos | Clasificación | Qué se ve |
|---|---|---|
| 900511771 / 9005117718 | Dígito de verificación o formato | Dos facturas en 900511771, por 4.591.580. La de 2025 está en la apertura 2026 con 9005117718 (2.494.580) |
| 21787823 / 663405 | Terceros distintos | El recibo X-0010-00199304 acredita 21787823 y la factura P-0022-00000630 debita 663405: 1.257.000 |
| 32400463 / 8278267 | Terceros distintos | Cinco recibos de 530.103 en 32400463. Sus facturas se emitieron el 25/11/2026 en 8278267 |

La propuesta indicaba que los recibos de 32400463 no tenían factura. Ya la tienen, y hay un quinto recibo
(X-0010-00336768).

## Reglas de clasificación

Se aplican entre todos los documentos del caso, y vale la más grave:

1. **Asiento sin documento:** `NRO_DOCUMENTO_CALC` vacío.
2. **Dígito de verificación o formato:** iguales al sacar lo que no es dígito, o uno es el otro con un dígito más al final.
3. **Error de tipeo:** mismo nombre y un dígito cambiado, o dos vecinos invertidos.
4. **Mismo nombre, otro número:** mismo nombre, y ninguno de los números figura en `CLIENTES` a nombre de otra persona.
5. **Terceros distintos:** el resto.

Importes: cada línea se cuenta completa. La excepción es la factura que aparece solo por el cruce C: ahí se considera lo que
pagaron los recibos del caso.

## Límites

- El nombre se compara exacto, sin acentos ni espacios repetidos. **Nueve casos de "Terceros distintos" parecen ser la misma
  persona** con el nombre abreviado o mal escrito, o con el documento cargado también a otra persona: 27, 51, 53, 133, 136,
  142, 152, 162 y 174.
- `DET_ASIENTOS.TERCERO` no sirve para saber de quién es el documento: en varios asientos tiene el nombre del cliente del
  comprobante, aunque el número sea de otra persona. "A nombre de" sale de `CLIENTES`.
- Quedan afuera 27 líneas de 2026 con el asiento sin documento, de movimientos sin cliente (30.250.240 de crédito).
- No se investigó por qué el asiento tomó otro documento.

## Consultas

**Cruce A**

```sql
SELECT ...
FROM DET_ASIENTOS D
JOIN ASIENTOS A ON A.COD_ASIENTO = D.COD_ASIENTO
JOIN ASIENTOS_MODULOS AM ON AM.COD_ASIENTO_CONTABLE = D.COD_ASIENTO
JOIN COMPROBANTES C ON C.COD_TALONARIO = AM.COD_TALONARIO AND C.NRO_COMPROBANTE = AM.NRO_COMPROBANTE
LEFT JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
WHERE D.COD_CUENTA = 4057
AND ((TRIM(COALESCE(C.NRO_DOCUMENTO, '')) <> '' AND TRIM(C.NRO_DOCUMENTO) <> TRIM(COALESCE(D.NRO_DOCUMENTO_CALC, '')))
  OR (TRIM(COALESCE(CL.NRO_DOCUMENTO, '')) <> '' AND TRIM(CL.NRO_DOCUMENTO) <> TRIM(COALESCE(D.NRO_DOCUMENTO_CALC, '')))
  OR TRIM(COALESCE(D.NRO_DOCUMENTO_CALC, '')) = '')
```

**Cruce B**

```sql
SELECT ...
FROM DET_ASIENTOS D
JOIN ASIENTOS A ON A.COD_ASIENTO = D.COD_ASIENTO
JOIN MOVIMIENTOS_FONDOS M ON M.COD_ASIENTO_CONTABLE = D.COD_ASIENTO
LEFT JOIN CLIENTES CL ON CL.COD_CLIENTE = M.COD_CLIENTE
WHERE D.COD_CUENTA = 4057 AND M.COD_CLIENTE IS NOT NULL
AND ((TRIM(COALESCE(CL.NRO_DOCUMENTO, '')) <> '' AND TRIM(CL.NRO_DOCUMENTO) <> TRIM(COALESCE(D.NRO_DOCUMENTO_CALC, '')))
  OR TRIM(COALESCE(D.NRO_DOCUMENTO_CALC, '')) = '')
```

**Cruce C** (se corre igual sobre `CUOTAS`)

```sql
SELECT ...
FROM CUOTAS_PERIODICAS Q
JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = Q.COD_MOVIMIENTO_FONDO
JOIN ASIENTOS_MODULOS AM ON AM.COD_TALONARIO = Q.COD_TALONARIO_FACTURACION
  AND AM.NRO_COMPROBANTE = Q.NRO_COMPROBANTE_FACTURACION
JOIN DET_ASIENTOS DF ON DF.COD_ASIENTO = AM.COD_ASIENTO_CONTABLE AND DF.COD_CUENTA = 4057
WHERE EXISTS (SELECT 1 FROM DET_ASIENTOS DR WHERE DR.COD_ASIENTO = M.COD_ASIENTO_CONTABLE AND DR.COD_CUENTA = 4057)
AND NOT EXISTS (SELECT 1 FROM DET_ASIENTOS DR WHERE DR.COD_ASIENTO = M.COD_ASIENTO_CONTABLE AND DR.COD_CUENTA = 4057
  AND TRIM(COALESCE(DR.NRO_DOCUMENTO_CALC, '')) = TRIM(COALESCE(DF.NRO_DOCUMENTO_CALC, '')))
```

Las líneas de los 270 recibos del cruce C se leyeron aparte, por `COD_ASIENTO`: cada uno tiene una sola en la cuenta.

**Saldo actual por documento**

```sql
SELECT TRIM(D.NRO_DOCUMENTO_CALC), SUM(D.DEBE - D.HABER)
FROM DET_ASIENTOS D
JOIN ASIENTOS A ON A.COD_ASIENTO = D.COD_ASIENTO
WHERE D.COD_CUENTA = 4057 AND A.COD_DATO_EJERCICIO = 20 AND A.DE_CIERRE = 0
AND D.NRO_DOCUMENTO_CALC IN (...)
GROUP BY 1
```

## Notas de crédito (17/12/2026, tarea #7261)

La corrección movió facturas y recibos, pero no las notas de crédito, que no tienen documento cargado. En 4 de ellas la factura
quedó en un documento y la nota en el anterior: C-0104-00020346, C-0104-00020347, C-0104-00021450 y C-0104-00021451
(5.955.000). Se pasaron al documento de su factura con `plenitud-prod-10-notas-credito.sql` (17 líneas de asiento). El
rollback es `plenitud-prod-11-rollback-notas-credito.sql` y va antes que el 05.

La factura de cada nota sale de `COMPROBANTES.NRO_COMPROBANTE_ASOCIADO_1`. Otras 5 notas de 2026 tienen un documento distinto
al de su factura y no se tocaron: C-0104-00019464 (factura de 2025), C-0104-00017639, C-0104-00017814 y C-0104-00020452
(documento inválido en la factura) y C-0104-00018174 (nota y factura de clientes distintos, ambos concilian).

## Respuestas de la contadora y causa (17/12/2026, tarea #7261)

La contadora aceptó corregir o asociar los 8 clientes al documento de la factura. Al preparar los arreglos se vio por qué difieren.

**Causa en 3 de los casos: el registro del cliente se sobrescribió con otra persona después de facturar.** `TR_CLIENTES_AU_DOCUMENTO`
pasó entonces todos sus asientos, también los de 2025, al documento nuevo. `CLIENTES.LEGAJO_EXTRA` conserva el documento original.

| COD_CLIENTE | Documento actual | `LEGAJO_EXTRA` | Edición (`HIST_CAMBIOS_CLIENTE`) | Servicio de sepelio |
|---|---|---|---|---|
| 4794489 | 2776172 | 800052851-6 | 15/12/2026 | 64780, 15/12 |
| 5194913 y 5195729 | 43039341 y 43020581 | 43020581 y 43039341 (cruzados) | 11/12/2026 | 64748, 11/12 |
| 4942159 y 5194816 | 43017939 y 1000415873 | 1000415873 y 43017939 (cruzados) | 03/12/2026 | 64640, 29/11 |

- `HIST_CAMBIOS_CLIENTE` no guarda documento ni nombre: la fecha sale del cambio de teléfono, correo o domicilio.
- `PROC_GET_ADQ_FE_COLOMBIA` arma el documento que va a la DIAN desde `CLIENTES`, no desde `COMPROBANTES`. El de la factura coincide
  con el presentado solo si el maestro no cambió entre la factura y el envío. La confirmación final es la consulta por CUFE (`COMPROBANTES.CDC`).
- Volver el maestro al documento original también devuelve los asientos de 2025 al documento con que se hizo la apertura 2026
  (4794489 y 6669822).
- `TR_COMPROBANTES_BU_CLI_FE` (tarea #7171) impide asociar una factura presentada a un cliente con otro NIT. Compara los dos
  maestros, no el documento de la factura. Alcanza a 4942159, 7541661 y 7517168.
- El asiento manual 3137602 (17/12/2026, "AJUSTE DE CARTERA CRUCE CON DNI") pasa 2.662.200 de 2776172 a 800052851 y 1.550.550 de
  35321811 a 1032422954. El de Fonelsa repetía lo que la 7277 ya había movido el 16/12. El de 35321811 no: la 7277 solo movió dos
  recibos de 516.850, y este pase parece tener invertidos el debe y el haber (acredita a 35321811, que ya tenía saldo a favor).

### Arreglo aplicado en plenitud-prod (17/12/2026, scripts 12 a 15; 16 controles, 17 a 19 rollback)

Scripts en `db-scripts/PLENITUD_TERCEROS_DOC_T7277/otras-bases/`. Corrige lo anterior en dos puntos:

- **5194913 / 5195729 no se descruzan.** El contrato 467566 sigue a nombre de 5194913. Según el servicio 64748, la persona
  fallecida sería la que facturaba (43020581) y quien lo solicitó, la otra. Descruzarlos devolvería el contrato a la persona
  fallecida. Se asocian las facturas y recibos de 2026, como respondió la contadora. Igual criterio en 4942159 / 5194816.
- **La Luz queda con 900511771** (decisión del 17/12): el maestro no cambia y vuelven a ese documento 4 líneas de 2026.

| Caso | Arreglo | Script |
|---|---|---|
| Fonelsa 4794489 | Restaurar el registro del fondo; el trigger pasa 58 líneas a 800052851 (47 de 2025) | 13 |
| Mondragón 7534047 | Maestro a 900045255 | 13 |
| La Luz 6669822 | 4 líneas de 2026 a 900511771 | 13 |
| Salazar, Urrego, Exequiales, Murillo | Asociar al cliente con el documento de la factura | 14 (bloqueo) y 15 |

- La línea de Fonelsa del asiento 3137602 tiene cliente 4794489: el trigger la pasa a 800052851 y el pase duplicado se anula solo.
- `FECHA_FALLECIMIENTO` está en 5194913 y debería estar en 5195729: a confirmar, fuera de estos scripts.
- `COD_CAT_IVA` de Fonelsa es 7, que no usa ningún otro cliente con NIT: a confirmar, no se toca.
- Al cerrar 2025, La Luz tenía 9005117718: las 2 líneas de cierre de ese año quedan así.
- M-0012-00535259 se presentó con 800052851 (confirmado el 17/12). Su asiento (2334379), los de sus NC (3096025 y 3098872) y el del
  recibo 2309844 ya están entre las 58 líneas del script 13. La factura no tiene documento cargado y queda así: el bloqueo de la
  #7171 impide completarlo y CxC usa el del maestro.
- Resultado: 62 líneas de asiento, 33 comprobantes, 34 asientos, 12 movimientos y 4 saldos a favor. Los controles del script 16 dieron
  lo esperado. Cliente nuevo de Murillo: 7543414. El script 05 pasó a esperar 640 líneas.
- Pendiente: llevar el cambio de `TR_COMPROBANTES_BU_CLI_FE` a DESARROLLO y a la spec de la #7171.
- CxC contra 13050501 después del arreglo (corte 17/12/2026): iguales La Luz, Mondragón, Urrego, Salazar y Murillo. Quedan dos
  diferencias que no son de documento:
  - **Fonelsa, 894.947** (CxC 1.767.253, contabilidad 2.662.200): la NC C-0104-00021442 sigue sin aplicar en CxC. Su contrapartida
    está en 23802001 desde el recibo del 06/01 (asiento 2309844), que el sistema aplicó completo a la factura.
  - **Exequiales, 2.305.000** (CxC 0): el cobro de R-0024-00003106 (movimiento 1706923, 15/12) no tenía asiento. Resuelto el 17/12 con el
    pasaje a contabilidad de la tanda 1 (asiento 3141469): las dos dan 0.
  - **Fonelsa, resuelto el 17/12 (script 20, rollback 21):** la NC C-0104-00021442 quedó aplicada a la factura y los 894.947 pasaron a
    saldo a favor del recibo R-1012-00014616. CxC = 13050501 = 2.662.200. Categoría de IVA: de 7 a 5.
- **C-0101-00002338 borrado el 17/12 (script 22)**, con su movimiento 1706187 y su asiento 3137602: cuatro de sus cinco pases agrandaban
  las diferencias y el de Fonelsa no tenía efecto. Los saldos volvieron a los de antes del ajuste, así que esas diferencias siguen abiertas.
