**Tarea JKmate:** #7261 -- Revisar y corregir NC pendientes en CxC Plenitud que descuentan en el Balance por tercero
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

Plenitud necesita conciliar Cuentas por Cobrar contra el Balance por tercero, y el control de clientes de
`abm/control_informes_contable` no muestra esa diferencia. En plenitud-prod, al 30/09/2026 y para la cuenta
13050501 (transacción 3722406):

- Un documento con varios nombres sale en varias filas, cada una con parte del `OPERATIVO` y el balance completo.
  Eso inventa diferencias: 800192105 (Recordar) aparece en tres filas con diferencias de 86.191.985, -87.503.632 y
  164.283.107, y sumado por documento da 0. Por documento, `OPERATIVO` y `SALDOS_3RO` coinciden en los 42.801.
- `DIFERENCIA_CUENTAS_POR_COBRAR` es 0 siempre que `CUENTAS_POR_COBRAR` es 0. Así quedan ocultos 3.459 documentos con
  saldo en el balance y sin CxC: 3.195 a favor (372.512.839) y 264 deudores (84.989.173).

La diferencia real, por documento, es de 277.568.246,80 netos y hoy hay que calcularla a mano.

## What Changes

- El control arma **una fila por documento**, aunque los asientos, CxC o CxP traigan al tercero con varios nombres. Vale
  para los tres controles (clientes, proveedores y pasivos). CxC y CxP sin documento siguen en una fila por nombre.
- En el control de clientes, `DIFERENCIA_CUENTAS_POR_COBRAR` pasa a ser `CUENTAS_POR_COBRAR - SALDOS_3RO`, también
  cuando `CUENTAS_POR_COBRAR` es 0. El check "Ver diferencias" de CxC/CxP muestra esos terceros.
- Sin cambios en el formulario: usa las mismas columnas y checks.

Fuera de alcance:

- Modificar datos. En particular, no se ajusta `CUOTAS.FECHA_RENDICION` (cambiaría 8.254 cuotas, 1.545 de otro mes, por
  un efecto de 1,2 millones como máximo) ni `SALDOS_A_FAVOR` (6 NC a revisar a mano, unos 4,5 millones).
- La regla equivalente de proveedores (`DIFERENCIA_CUENTAS_POR_PAGAR` en 0 cuando CxP es 0).
- Controlar varias cuentas a la vez. Las facturas de Protección Plenitud LLC están en la 13051001 y seguirán saliendo
  como diferencia en el control de la 13050501.
- Explicar los 2.893 documentos a favor sin causa conocida (258,6 millones): se retoma en otra exploración.

## Capabilities

### New Capabilities

- `control_informes_contable/control-clientes-contable`: cruce por documento, para una cuenta contable de clientes,
  entre asientos, balance por tercero y cuentas por cobrar a una fecha de corte.

### Modified Capabilities

(ninguna: la spec de pasivos sigue en el change `ap-ticket-75629-control-pasivos-contable`, sin archivar, y sus
requisitos no cambian)

## Impact

- **Código / formulario afectado**: ninguno. `abm/control_informes_contable` (111741629) no se modifica ni hace falta
  tomarlo.
- **Consumidores** (`JKMT_DONDE_SE_USA` en DESARROLLO) de `PROC_GEN_CONTROL_INFORMES` (riesgo MEDIO: misma firma, cambia
  la lógica interna): solo `abm/control_informes_contable` (`FORM_SCRIPTS` y `BTNVERDETALLES_CLICK`). Delphi: no figura
  en el índice (2026-12-03); la búsqueda directa de `ap-ticket-75629-control-pasivos-contable` tampoco encontró usos.
- **Change relacionado**: `ap-ticket-75629-control-pasivos-contable` modificó este mismo SP y sigue abierto. Este change
  parte de esa versión. Los controles de proveedores y pasivos pueden mostrar menos filas. Los totales
  no cambian, salvo en proveedores cuando un documento con asientos tenía varias razones sociales en CxP: hoy queda solo
  el último saldo y pasa a sumarlos.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD** (DESARROLLO): `CREATE OR ALTER` de `PROC_GEN_CONTROL_INFORMES`
  (`db-scripts/control_informes_contable/pendientes/proc_gen_control_informes_clientes_balance.sql`). Sin cambios de esquema.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
