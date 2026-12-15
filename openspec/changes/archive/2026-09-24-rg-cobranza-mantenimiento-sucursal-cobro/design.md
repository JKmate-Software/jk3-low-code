## Context

Ver `proposal.md` - Why. La versión vigente de `PROC_LIST_COBROS_MANTENIMIENTO`
(`db-scripts/cobranza_mantenimiento/aplicados/20260916-rg-cobranza-mantenimiento-cobrador-real.sql`)
aplica `C.COD_SUCURSAL = :FILTRO_SUCURSAL` en dos lugares:

1. La consulta de totalización general.
2. El `FOR` externo que recorre `CONFIG_CUOTAS_PERIODICAS` (un contrato por iteración); el `FOR`
   interno agrupa por comprobante los cobros de ese contrato.

`MOVIMIENTOS_FONDOS` no tiene `COD_SUCURSAL`. Fuentes evaluadas contra datos reales de Tepic
(comprobantes `R-0001-00014618`, `R-0002-00007182`, `R-0002-00007204`, todos de contratos con
`COD_SUCURSAL` 2010 CENTRO):

| Fuente | R-0001 (esperado CENTRO) | R-0002 (esperado FRESNOS) |
|---|---|---|
| `COMPROBANTES.COD_SUCURSAL` | 1 PARQUE | 1 PARQUE |
| `TIPOS_COMPROBANTES.COD_SUCURSAL` | 2010 CENTRO | 2009 FRESNOS |
| `USUARIOS.COD_SUCURSAL_LOGUEO` | 2010 | 2009 |

En septiembre 2026 todos los tipos de comprobante usados para cobrar mantenimiento tienen
`COD_SUCURSAL` cargada (562 movimientos: PARQUE 72, CANTERA 2, FRESNOS 246, CENTRO 242), incluidas
las series manuales/de cobrador (`AH`, `AO`, `AA`, `AF`, `AP`).

## Goals / Non-Goals

**Goals:**
- Filtrar y totalizar por sucursal donde se cobró.
- Evitar recorrer todos los contratos de la base en cada ejecución.

**Non-Goals:**
- No se agrega una columna de sucursal por fila al listado ni al reporte (misma firma de `RETURNS`).
- No se corrige configuración de `TIPOS_COMPROBANTES` (ver Riesgos, "Recibo MT CAJA AP").
- No se toca el combo de Cobrador (ya resuelto fuera de este change).

## Decisions

### 1. Sucursal del cobro = `TIPOS_COMPROBANTES.COD_SUCURSAL`
`INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = M.COD_TIPO_COMPROBANTE` (FK
obligatoria, `COD_TIPO_COMPROBANTE NOT NULL`, relación 1 a 1: no genera fan-out) y filtro
`(:FILTRO_SUCURSAL IS NULL OR TC.COD_SUCURSAL = :FILTRO_SUCURSAL)`.

**Alternativas descartadas:**
- `COMPROBANTES.COD_SUCURSAL`: en Tepic vale 1 (PARQUE) para cobros de Centro y Fresnos; no
  discrimina.
- `SUCURSALES_TALONARIOS`: relación N:N (un talonario puede estar habilitado en varias sucursales),
  duplicaría filas o daría una sucursal ambigua.
- `USUARIOS.COD_SUCURSAL_LOGUEO`: coincide en los casos probados, pero es la última sucursal de
  logueo del usuario (estado mutable del usuario), no un atributo del cobro — un usuario que cambia
  de sucursal reasignaría retroactivamente sus cobros históricos.

### 2. Recorrido único guiado por `MOVIMIENTOS_FONDOS`, sin `FOR` por contrato
Se reemplaza el `FOR` anidado (contratos → comprobantes) por un único `FOR SELECT` que parte de
`CUOTAS_PERIODICAS` + `MOVIMIENTOS_FONDOS` del período, con joins a `CONFIG_CUOTAS_PERIODICAS`,
`TIPOS_COMPROBANTES`, la cadena de asignación de folios (`ASIGNACIONES_COMP_NO_EMITIDOS` →
`RECEPTORES` → `COBRADORES`, `LEFT JOIN`, igual que hoy) y `MEDIOS_COBROS`/`ZONA_COBRANZA`
(`LEFT JOIN`, igual que hoy), agrupando por `C.COD_CONFIGURACION, M.NRO_COMPROBANTE, M.FECHA` (más
las columnas no agregadas del contrato). Se conserva la granularidad actual (una fila por
comprobante dentro de cada contrato) y el orden observable (`ORDER BY C.COD_CONFIGURACION, M.FECHA`,
equivalente al orden actual: contratos en orden natural y comprobantes por fecha).

Motivo: sin el filtro de sucursal a nivel contrato, el `FOR` externo recorrería todos los contratos
de la base aunque la mayoría no tenga cobros en el período. Partir de `MOVIMIENTOS_FONDOS` filtrado
por fecha acota el trabajo al período.

**Alternativa descartada**: mantener el `FOR` externo sin filtro y mover el filtro al `FOR` interno.
Menor diff, pero con costo proporcional al total de contratos por ejecución.

Los campos por fila que hoy se calculan por contrato (`CLIENTE`, `PROPUESTA`, `ZONA_COBRANZA`,
`MEDIO_COBRO`, `GESTION_COBRADOR`) se siguen calculando igual, a partir del `COD_CONFIGURACION` de
la fila agrupada.

### 3. Totalización con el mismo criterio
La consulta de totales reemplaza `C.COD_SUCURSAL` por `TC.COD_SUCURSAL` (mismo join), para que los
totales coincidan siempre con la suma de las filas listadas.

## Risks / Trade-offs

- **[Riesgo] Tipo de comprobante mal configurado** → el cobro se atribuye a la sucursal
  configurada en `TIPOS_COMPROBANTES`. Caso detectado: "Recibo MT CAJA AP" tiene sucursal 2010
  CENTRO, mientras que el resto de los tipos "MT" están en 1 PARQUE (1 movimiento en septiembre
  2026). Mitigación: consultar al cliente; si es un error de carga, se corrige en la configuración
  del tipo de comprobante, no en el reporte.
- **[Riesgo] Tipo de comprobante sin sucursal** (`COD_SUCURSAL` nulo, no se presenta hoy) → ese
  cobro solo aparece sin filtro de Sucursal ("Todas"). Mitigación: se acepta; la verificación de
  suma por sucursal = total (tasks 3.x) lo detectaría.
- **[Trade-off] BREAKING de significado del filtro**: un mismo filtro de Sucursal devuelve otros
  cobros que antes. Es exactamente lo pedido por el cliente.
- **[Riesgo] Regresión de lo resuelto en `rg-cobranza-mantenimiento-cobrador-real`** por la
  reestructuración → Mitigación: los casos de verificación de ese change (comprobante
  `R-0001-00014232` en una sola fila de $5000; `A-O002-00049865`/`A-O002-00049912` bajo José Juan
  Villa Arias; encabezado "Caja y otros") se vuelven a verificar en este change.

## Migration Plan

Un solo `CREATE OR ALTER PROCEDURE`, sin cambio de firma, vía
`db-scripts/cobranza_mantenimiento/pendientes/rg-cobranza-mantenimiento-sucursal-cobro.sql` con
confirmación explícita del desarrollador. Rollback: volver a correr
`db-scripts/cobranza_mantenimiento/aplicados/20260916-rg-cobranza-mantenimiento-cobrador-real.sql`.

## Open Questions

- ¿"Recibo MT CAJA AP" en CENTRO es correcto o es un error de carga? No cambia el diseño (el
  reporte respeta la configuración); solo define si el cliente debe corregir `TIPOS_COMPROBANTES`.
