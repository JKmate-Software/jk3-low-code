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

## Corrida base al 15/12/2026

Transacción 3728034, del 17/12/2026: 2.552 no concilian, 459.603.549 sin signo y 121.632.009 neto.

Son muchas más que al 16/12 por el corte, no por errores nuevos: 2.175 clientes (232.299.071) tienen saldo a favor en el Balance y
CxC en 0. En 1.865 de ellos (190.985.146) la diferencia es igual a lo facturado el 16 y 17/12: pagaron hasta el 15 y se les facturó
después. Los otros 310 (41.313.925) no se revisaron. Estos casos tapan a los de la tanda si se ordena solo por importe.

Los 26 documentos del grupo A siguen con diferencia, por 30.254.629; en 19 coincide con el crédito sin tercero.

## Resultado con los grupos A y C aplicados

| Corrida al 15/12 | No concilian | Sin signo | Neto |
|---|---:|---:|---:|
| 3728034 (base) | 2.552 | 459.603.549 | 121.632.009 |
| 3728096 (final) | 2.522 | 394.132.225 | 151.920.149 |

La baja sin signo es de 65.471.323:
- **Grupo A**: 29.317.457. De los 26 documentos, 19 concilian y 7 quedan con resto por otra causa (937.172).
- **Grupo C**: 15.600.000.
- **Ajeno a este change**: 20.553.866, por clientes cuyo documento cambió entre las dos corridas: 900511771, 900045255, 800052851 y
  1000415873. El 1036681203 pasó a tener una diferencia de 103.800.

El grupo B sigue pendiente de contabilidad.

### Próxima tanda

Las 10 mayores que quedan, sin contar los casos ya vistos, los del grupo B ni los facturados después del corte:

| Documento | Balance | CxC | Diferencia |
|---|---:|---:|---:|
| 816005444 | 4.865.000 | 0 | -4.865.000 |
| 934397915 | 240.773.906 | 236.072.615 | -4.701.291 |
| 8002150654 (800215065 con dígito de verificación) | -4.807.800 | -250.000 | 4.557.800 |
| 800192105 | 63.767.455 | 68.271.860 | 4.504.405 |
| 900765094 | 4.451.000 | 0 | -4.451.000 |
| 43615042 | 3.650.000 | 0 | -3.650.000 |
| 1111764397 | 0 | 3.200.000 | 3.200.000 |
| 1037629919 | -3.013.231 | 0 | 3.013.231 |
| 890922487 | 14.322.548 | 11.475.858 | -2.846.690 |
| 830087666 | 19.364.895 | 16.626.000 | -2.738.895 |

## Corte: el día de la corrida

`PROC_CUENTAS_X_COBRAR_PLENITUD` resta el saldo a favor actual (`SALDOS_A_FAVOR.SALDO`), no el que había a la fecha de corte. Con un
corte anterior, cada factura nueva que consume un pago previo crea una diferencia. Ejemplo: 1036681203, con la factura
M-0012-00796733 del 17/12/2026. Por eso el desarrollador decidió el 17/12/2026 hacer el control al día de la corrida.

Antes de correr, no tiene que haber comprobantes sin asiento contable. Estado el 17/12/2026 a las 14:45, ejercicio 2026:
- Facturas, NC y ND (`ASIENTOS_MODULOS.COD_ASIENTO_CONTABLE`): 421 facturas por 28.099.063 y la NC C-0104-00021699 por 403.600.
- Movimientos de fondos con cliente (`MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`): 720 por 73.707.925, cargados el 17/12 con fechas del
  3 al 17/12.
- De 2025 quedan 2 recibos sin asiento: R-1012-00018144 (111.810.000) y R-1012-00021895 (54.100, igual a la diferencia de ese cliente).

### Pasaje hecho por nosotros

No requiere cambios de código: son `PROC_GEN_ASIENTOSVENTAS_MASIVO` (asiento de módulo) y `PROC_IMPORTAR_ASIENTOS_CONTAB` (contabilidad,
incluye fondos). Queda en el script 09 del change, limitado a ventas y recibos de clientes. El 17/12/2026 a la tarde: 424 comprobantes
por 28.604.363,03 y 723 recibos y reversiones por 74.068.434,53. Sin el filtro por tipo, también entrarían pagos a proveedores y la
INTEGRACION NOMINA del 15/07/2026 (442.020.542), que sigue pendiente.

Aplicado el 17/12/2026 a las 15:20, con corte a ese día: 1.147 asientos contables (COD_ASIENTO 3140371 a 3141517), todos balanceados y
con documento en la 13050501. Filtros: comprobantes 3728297, tipos 3728296, módulo 3728295, asientos creados 3728301. No quedaron
ventas ni movimientos de fondos de clientes de 2026 sin asiento.

## Recibos que debitan y acreditan la 13050501 (2025 y 2026)

| Situación | Recibos | Importe |
|---|---:|---:|
| Deducciones DEDUC: el crédito lo da la nómina, los honorarios o la liquidación | 1.531 | 67.609.130 |
| Reversados | 15 | 10.385.607 |
| Ajustados por contabilidad, con asiento encontrado | 13 | 31.008.564 |
| A definir por contabilidad | 69 | 346.784.126 |

De los 69, uno de 2025 suma 290.279.339 y su cliente concilia. Los 8 del grupo B siguen sin asiento de ajuste encontrado.
R-1012-00021371 (253.227) no va a banco: el ingreso ya está en Davivienda contra 28109501 (C-0101-00002121).

## C-0101-00002338 (17/12/2026): parece tener los signos invertidos

**Borrado el 17/12/2026** (script 22 de `PLENITUD_TERCEROS_DOC_T7277`): valen los saldos de la columna "Antes".

Saldo de la 13050501 por documento, antes y después del asiento:

| Documento | Antes | Después | CxC al 15/12 |
|---|---:|---:|---:|
| 1032422954 | 2.067.399,91 | 3.617.949,91 | 0 |
| 35321811 | -1.550.550 | -3.101.100 | 0 |
| 830136939 | 847.430 | 1.694.860 | 0 |
| 901948994 | -804.795 | -1.652.225 | 398.810 |
| 901264223 | 1.666.772,91 | 2.050.816,83 | 1.282.728,99 |
| 901553415 | 628.346,51 | 244.302,60 | 1.012.399,95 |
| 8002150654 | -4.807.800 | -9.615.600 | -250.000 |

El par de 800052851 no tiene efecto: las dos líneas llevan el mismo documento.
