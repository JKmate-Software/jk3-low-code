# Design

## Context

Ver el motivo y el alcance en proposal.md. Lo que condiciona la solución:

- Diferencia = CxC - Balance por tercero. El Balance agrupa por `DET_ASIENTOS.NRO_DOCUMENTO_CALC`, y el control omite las líneas
  que lo tienen en NULL. CxC agrupa por `COALESCE(CLIENTES.CUIT, CLIENTES.NRO_DOCUMENTO)`.
- Los recibos de A y B no bajan el saldo del cliente: debitan y acreditan la misma cuenta.
- `DET_ASIENTOS` no tiene triggers activos. El de `DET_MOVIMIENTOS_FONDOS` solo historiza si se borra el cliente, proveedor o
  empleado de la línea. `TR_CLIENTES_AU_DOCUMENTO` reescribe el documento en los asientos del cliente cuando cambia el CUIT.
- Fondos está cerrado hasta el 01/01/2026 inclusive. Todas las líneas a corregir son posteriores.
- No hay conciliaciones bancarias cargadas en el sistema para los bancos y meses del grupo B.
- plenitud-prod admite escritura directa hasta el 31/12/2026, con ok del desarrollador en cada ejecución.

## Goals / Non-Goals

**Goals:**

- Corregir la causa y no compensar la diferencia con otro asiento.
- Que cada grupo se aplique todo o nada, y se pueda revertir por separado.

**Non-Goals:**

- Llevar a cero la diferencia total, o evitar que se carguen recibos nuevos con este error.

## Decisions

### D1. En el grupo A se corrige el ajuste, no el recibo

El ingreso ya está en el banco por el asiento de ajuste. Alternativa descartada: pasar también el recibo a banco. Duplicaría el
ingreso. Es el mismo criterio que usó contabilidad el 17/12/2026 en C-0101-00002335, donde cargó el crédito con su tercero. Además,
permite resolver recibos de 2025 sin tocar ese ejercicio.

### D2. Cómo se identificó el tercero de cada línea

- 15 líneas: la leyenda cita el recibo, y el tercero es el de ese recibo.
- 11 líneas: la leyenda de la contrapartida de banco cita la fecha o el documento, y hay un recibo de ese cliente por el mismo
  importe y fecha cercana.

En las 26, el cliente tenía una diferencia negativa antes de corregir. En 19 coincide con el importe (tolerancia de 1.000).

### D3. Guardar también `COD_CLIENTE` en la línea

`PROC_ACT_NRO_DOC_3RO_ASIENTO` recalcula documento y nombre desde el cliente de la línea. Estos asientos no tienen cliente en la
cabecera: sin ese dato, un recálculo volvería a dejarlas sin tercero. Alternativa descartada: cambiar solo el documento.

### D4. Grupo B: banco según el concepto del recibo

| Sufijo | Cuenta contable | Fondo | Caja | Recibos |
|---|---|---:|---:|---|
| 012 | 11100502 (4026) | 13541 | 88680 | X-0010-00292290, R-1012-00021793, R-1012-00021144 |
| 203 | 11100505 (4029) | 13544 | 88683 | R-1012-00025559, R-1012-00023527 |
| 362 | 11200501 (4031) | 13545 | 88684 | R-1012-00025472 |
| 542 | 11100503 (4027) | 13542 | 88681 | R-1012-00025570, R-1012-00024568 |

La relación sale de los recibos correctos de 2026. Desde julio, sus más de 5.000 líneas en esos bancos usan el usuario 1304 y su caja
abierta. Por eso los 3 recibos del usuario 1074 pasan a 1304 en la línea de banco. La cabecera conserva el usuario original.

Alternativa descartada: un asiento de ajuste, como hizo contabilidad. El libro de bancos seguiría sin mostrar el recibo.

### D5. Lista fija en los scripts, sin tablas de plan

Cada script lleva las claves y los importes revisados, y se detiene si una fila cambió. Los documentos y nombres se leen de la base,
así no quedan datos personales en el repositorio.

## Risks / Trade-offs

- **[Un ingreso del grupo B ya está en el banco con otro importe o agrupado]** → Quedaría duplicado. Contabilidad confirma los 8
  contra el extracto, y C3 del script 01 lista los débitos del mismo importe. Si falla uno, se saca del 04 y del 05 y se pide un ok
  nuevo.
- **[El grupo B cambia saldos de banco de meses ya informados]** → Contabilidad lo aprueba junto con la confirmación.
- **[Contabilidad sigue ajustando los mismos casos]** → Avisarle qué líneas se corrigen. Los scripts detectan si cambió la línea,
  pero no un asiento nuevo: por eso se repite C1 y la corrida base justo antes de aplicar.
- **[El trigger de `CLIENTES` reescribe asientos]** → C5 dio 0 líneas con cambio de valor el 17/12/2026. Se repite antes de aplicar.
- **[El rollback del CUIT no repone un espacio doble en el nombre de un cliente]** → Se acepta.
- **[El filtro del servidor rechaza consultas con `UNION`, como pasó con C3 el 17/12/2026]** → No se reescriben: las corre el
  desarrollador a mano. Puede pasar también con C1 y los scripts 02 a 05.
- **[La corrida del control no es solo lectura]** → Escribe en `SEMI_CONTROL_INFORMES` y ajusta fechas de pago de proveedores, igual
  que el formulario. Va con ok.

## Migration Plan

1. Corrida base al 15/12 (08) y controles (01).
2. Aplicar 02 y 06. No dependen de contabilidad ni entre sí.
3. Con la confirmación de contabilidad, aplicar 04.
4. Repetir 01 y la corrida, y comparar.
5. Para revertir: 03, 05 o 07, según el grupo.

## Open Questions

- ¿Contabilidad confirma los 8 ingresos del grupo B? No bloquea los grupos A y C.
