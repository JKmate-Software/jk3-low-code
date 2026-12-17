# Design

## Context

`PROC_CUENTAS_X_COBRAR_PLENITUD` arma el resultado con cuatro `FOR SELECT`. El cambio está solo en el segundo, el de
movimientos de fondos con saldo a favor, que hoy no devuelve filas. Motivación en proposal.md.

Cuentas en plenitud-prod: 13050501 "Clientes nacionales" y 23802001 "Reintegros por pagar".

## Goals / Non-Goals

**Goals:**
- Corregir en el SP, para que lo tomen el Excel y `PROC_GEN_CONTROL_INFORMES`.
- No cambiar los otros tres bloques ni la firma.

**Non-Goals:**
- Corregir asientos o datos de `SALDOS_A_FAVOR`.
- Reconstruir el saldo a favor a una fecha pasada.

## Decisions

1. **Filtrar por la cuenta del asiento.** Simulado al 16/12/2026, restar todos los sobrantes haría conciliar 505
   documentos y desconciliar 515, por 71,9 millones. Con el filtro, concilian 508 y no se desconcilia ninguno. Por eso
   se descarta corregir solo `FECHA_CORTE_1`.
2. **Excluir el recibo entero si acredita la 23802001.** En esos asientos la 13050501 recibe la parte aplicada a
   facturas y la 23802001, el sobrante (R-1012-00017509: 3.482.000 y 5.272.525).
3. **Cuentas fijas en el SP, por `CUENTAS.CODIGO`.** El SP es exclusivo de Plenitud. Se usa el código y no
   `COD_CUENTA` (4057 y 4441), que es interno de cada base. Alternativa descartada: un parámetro nuevo, que cambia la
   firma y obliga a tocar el webservice y el control.
4. **Asignar `FECHA_CORTE_1` fuera del comentario.** Deja como está la condición de reversión, que ya es correcta.
5. **Mismo criterio que las NC.** `0 - S.SALDO` y `S.SALDO <> 0`, como el bloque corregido el 15/12/2026.
6. **Saldo actual.** Con un corte pasado, un sobrante aplicado después no resta. El control se compara a la fecha del
   día.

## Risks / Trade-offs

- [El total de CxC baja 39,3 millones y aparecen 1.182 filas] → Avisar a contabilidad en el ticket.
- [Se aplica en producción sin probar antes en DESARROLLO, que no tiene estos datos] → Rollback ya guardado; comparar
  la fuente antes de aplicar. Si no compila, queda la versión actual.
- [Los `EXISTS` sobre `DET_ASIENTOS` demoran el SP] → Medir antes y después.
- [Hay 3 sobrantes con saldo negativo: X-0010-00206748 por -700 y dos menores a un centavo] → Salen en positivo. Son
  datos a revisar, sin efecto relevante.
- [Los importes cambian durante el día] → Medir antes y después con pocos minutos de diferencia.

## Migration Plan

1. Aplicar en plenitud-prod `db-scripts/cuentas_por_cobrar_plenitud/aplicados/20261216-proc_cuentas_x_cobrar_plenitud_sobrantes_recibos.sql`,
   con el ok del desarrollador. Es la excepción a la regla de no aplicar scripts en bases de clientes.
2. Llevarlo a DESARROLLO y a migraciones cuando termine la conciliación, para que una actualización no lo pise.

Rollback: `db-scripts/cuentas_por_cobrar_plenitud/rollback/20261216-proc_cuentas_x_cobrar_plenitud_sobrantes_recibos-rollback.sql`.
