# Ticket #75757, tarea #7306: primera tanda de mayores diferencias

Cuenta 13050501 (COD_CUENTA 4057), ejercicio 2026, plenitud-prod. Relevado el 17/12/2026 sobre las corridas 3724813 (corte 16/12) y
3725124 (corte 17/12). El control del change `ap-tarea-7306-conciliar-cxc-tanda-1` se hace al **15/12/2026**.

| Corrida | No concilian | Sin signo | Neto |
|---|---:|---:|---:|
| 3724813 | 856 | 328.333.159 | -65.275.846 |
| 3725124 | 865 | 329.320.393 | -64.174.692 |

## Causas

1. **Recibo que debita y acredita la 13050501.** El saldo del cliente no baja. Hay dos situaciones, con arreglos distintos:
   - Contabilidad ya registró el banco con un asiento C-0101. Falta el tercero en el crédito de ese ajuste. Pasar el recibo a banco
     duplicaría el ingreso.
   - El ingreso no aparece en el banco. Hay que pasar el débito del recibo a la cuenta del banco.
2. **`CLIENTES.CUIT` vacío en lugar de NULL.** CxC usa `COALESCE(CUIT, NRO_DOCUMENTO)` e informa el saldo sin documento. Las altas
   nuevas lo siguen grabando así.
3. **Comprobantes con `TOTAL = 0`**: 61, por 35.627.455. Sin corregir.
4. **Retenciones de 2024**: 17 documentos, por 5.103.810. Sin corregir.
5. **Saldo inicial sin respaldo**: 3 documentos, por 20.541.907. Contabilidad.

## Ajustes de contabilidad del 16 y 17/12

C-0101-00002333 (fecha 16/12) y C-0101-00002338 (fecha 17/12) resuelven varios casos, pero quedan después del corte: esos clientes
siguen con diferencia en un control al 15/12. C-0101-00002335 tiene fecha 30/11 y sí entra.

El detalle por caso y el alcance de la corrección están en el `proposal.md` del change.
