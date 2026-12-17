**Tarea JKmate:** #7306 -- Plenitud: conciliar CxC vs. Balance por tercero de a 10 clientes, por mayor diferencia (corte 16/12/2026)
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

Cuentas por Cobrar y el Balance por tercero no coinciden en la 13050501. La revisión de las 10 mayores diferencias mostró tres
causas de datos que se repiten en otros clientes y se pueden corregir sin una decisión contable nueva.

**Corte del control: 15/12/2026**, decidido por el desarrollador el 17/12/2026. Reemplaza el 16/12/2026 del título de la tarea.

## What Changes

Medido en plenitud-prod el 17/12/2026, con las corridas 3724813 (al 16/12) y 3725124 (al 17/12). Es una corrección de datos.

| Grupo | Causa | Corrección | Alcance | Baja estimada, sin signo |
|---|---|---|---|---:|
| A | El recibo debita y acredita la 13050501. Contabilidad registró el banco con un asiento de ajuste, pero el crédito quedó sin tercero | Asignar cliente, documento y nombre a ese crédito | 26 líneas, 30.184.340 | 29.317.457 |
| B | Igual que A, pero no se encontró el ingreso registrado en el banco | Pasar el débito del recibo a la cuenta del banco que indica su concepto | 8 recibos, 18.269.744 | 18.269.744 |
| C | `CLIENTES.CUIT` vacío en lugar de NULL: CxC informa el saldo sin documento | Pasarlo a NULL | 32 clientes | 15.600.000 |

Total estimado: 63.187.201 sobre 329.320.393. Quedan conciliados 31 documentos: 19 de A, los 8 de B y 4 de C. En los otros 7 de A
baja o cambia la diferencia, y lo que queda tiene otra causa.

**El grupo B no se aplica hasta que contabilidad confirme los 8 ingresos contra el extracto.**

Las 10 mayores diferencias:

| # | Documento | Resultado |
|---:|---|---|
| 1 | Saldo inicial sin respaldo (19.918.602) | Contabilidad |
| 2 | 800215065 | Sus 5 facturas del 16/12 (9.604.000) no entran en el corte. El resto: nota de crédito duplicada, ajustada por contabilidad el 17/12, retenciones de 2024 y facturas con `TOTAL = 0` |
| 3 | 900074927 | Resuelto por contabilidad (C-0101-00002335) |
| 4 | R-1012-00025570 | Grupo B |
| 5 | Débito de 8.525.536 | Resuelto por contabilidad con fecha 16/12 (C-0101-00002333): **sigue apareciendo al 15/12** |
| 6 | Impuestos (DIAN) | Contabilidad |
| 7 | Saldo sin documento | Grupo C |
| 8 | R-1012-00009680 | Grupo A |
| 9 | M-0014-00005048 | Falta la nota de crédito: contabilidad |
| 10 | 890114655 | Grupo A |

Fuera de alcance:

- Lo que define o ya ajustó contabilidad, incluido C-0101-00002338 (17/12), que tampoco se ve al 15/12.
- Recibos dudosos, porque el ingreso podría estar ya registrado: R-1012-00019219, R-1012-00016549, R-1012-00024015, R-1012-00020712
  y R-1012-00020713.
- El crédito de 65.900 de C-0101-00000907 (ITEM 1861476): cita un documento que ya concilia.
- Comprobantes con `TOTAL = 0` (61 por 35.627.455) y retenciones de 2024 (17 por 5.103.810).
- Cambios de código. Las altas nuevas de clientes siguen grabando el CUIT vacío: va en una tarea aparte.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno. Cambian los datos que muestran Cuentas por Cobrar, Balance por tercero, el mayor de la
  13050501 y, por el grupo B, los libros de 4 bancos en julio, agosto, octubre y noviembre de 2026.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: sin cambios de esquema. En plenitud-prod se actualizan 34 filas de `DET_ASIENTOS`, 8 de
  `DET_MOVIMIENTOS_FONDOS` y 32 de `CLIENTES`. Usa la excepción temporal `EX_TMP_75757`, que ya existe. No se aplica nada en
  DESARROLLO ni se sube por migraciones.
- **Scripts**: `db-scripts/PLENITUD_CONCILIACION_CXC_T7306/otras-bases/`, 01 a 08.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
