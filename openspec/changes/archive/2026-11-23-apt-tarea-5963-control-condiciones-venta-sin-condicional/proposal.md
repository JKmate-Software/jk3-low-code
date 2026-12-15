**Tarea JKmate:** #5963 -- Ajustar reporte de recupero de IVA - corregir cálculo de montos

# Proposal

## Why

En el reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`, panel 914 del exportador) la columna
`CONDICION_VENTA` salía vacía para el contrato 134064 (factura 10269 `F-0001-90003227`). La columna no
muestra la condición de venta: muestra el condicional contable 1/2/3 de la factura (COND VTA CONTADO /
CORTO PLAZO / LARGO PLAZO), que `PROC_ACT_CONDICIONAL_COMP` carga en `COMPROBANTES_CONDICIONALES` desde
`COND_VENTAS_CONDICIONALES` según `COD_CONDICION_VENTA`. La condición 349 "46 Meses 202 Semanas" no
tenía ese mapeo. El desarrollador ya lo corrigió a mano el 2026-11-23. Falta una forma de detectar el
problema antes de que lo reporte el usuario, cada vez que se da de alta una condición de venta nueva.

## What Changes

- Nueva consulta de control (un único `SELECT`, solo lectura) para tepic-prod, documentada en
  `docs/auditorias/control-condiciones-venta-sin-condicional.md`, con dos tipos de fila (columna `TIPO`):
  - `CONDICION_SIN_CONFIGURAR`: condiciones de venta usadas en contratos desde una fecha que no tienen
    condicional 1, 2 ni 3 en `COND_VENTAS_CONDICIONALES`, con la cantidad de contratos y facturas
    afectadas.
  - `FACTURA_SIN_CONDICIONAL`: facturas de contratos desde esa fecha cuya condición de venta sí está
    configurada pero que no tienen condicional 1/2/3 en `COMPROBANTES_CONDICIONALES` (no se recalcularon
    sus condicionales).
- No se crean ni modifican objetos de base. No se corrige ningún dato: la consulta solo lista.

## Capabilities

### New Capabilities

- `proc_list_recupero_iva/control-condicionales-condicion-venta`: consulta de control que detecta
  condiciones de venta y facturas de contratos sin condicional contable de plazo, la causa de
  `CONDICION_VENTA` vacía en el reporte de recupero de IVA.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: ninguno. La consulta se corre a mano en un cliente SQL (IBExpert, DBeaver o similar)
  contra tepic-prod.
- **Tools MCP**: ninguna.
- **BD**: sin cambios de esquema ni de datos. Lee `CONDICIONES_VENTAS`, `COND_VENTAS_CONDICIONALES`,
  `CONTRATOS`, `PROPUESTA`, `COMPROBANTES` y `COMPROBANTES_CONDICIONALES`.
- **Objetos existentes**: no se modifica ningún SP, webservice, browser ni reporte, así que no aplica
  `JKMT_DONDE_SE_USA`.
- **dependencias.json**: sin cambios.
- **Documentación**: nuevo `docs/auditorias/control-condiciones-venta-sin-condicional.md`.
