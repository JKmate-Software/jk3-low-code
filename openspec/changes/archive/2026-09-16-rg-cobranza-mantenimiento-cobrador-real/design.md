## Context

Ver `proposal.md` - Why. El procedure `PROC_LIST_COBROS_MANTENIMIENTO` es el único objeto que
cambia; su firma (parámetros `FECHA_DESDE`, `FECHA_HASTA`, `FILTRO_SUCURSAL`, `FILTRO_COBRADOR` y
los campos de `RETURNS`) no cambia. Tablas involucradas, además de las ya usadas por el procedure
actual (`CUOTAS_PERIODICAS`, `MOVIMIENTOS_FONDOS`, `CONFIG_CUOTAS_PERIODICAS`, `MEDIOS_COBROS`,
`ZONA_COBRANZA`, `CLIENTES`, `PROPUESTA`, `DATOS_CAMPANIAS`, `SUCURSALES`, `COBRADORES`):
`ASIGNACIONES_COMP_NO_EMITIDOS` (asignación vigente de folios a un receptor, `RE_ASIGNADO = 0`) y
`RECEPTORES` (persona genérica con `COD_COBRADOR`/`COD_EMPLEADO`/`COD_USUARIO`/`COD_VENDEDOR`/
`COD_ENTIDAD` nullable, según el tipo de persona).

## Goals / Non-Goals

**Goals:**
- Agrupar el listado por comprobante en vez de por cuota.
- Resolver el Cobrador real de cada cobro a partir de la asignación de folios, no de la zona/ruta
  del cliente.
- Separar por defecto "Cobrador" de "Caja/Otros" cuando no se filtra por Cobrador puntual.

**Non-Goals:**
- No se toca el indicador de Medio de Cobro (domicilio/otras formas de pago) ni la Zona/Ruta de
  cobranza mostrados en el listado — siguen saliendo de `MEDIOS_COBROS`/`ZONA_COBRANZA` como hoy,
  porque describen la configuración de ruta del cliente, un concepto distinto de "quién cobró este
  comprobante puntual".
- No se agrega ningún control nuevo al formulario `abm/cobranza_mantenimiento` (el filtro de
  Cobrador ya existe y ya se comporta como "opcional"; solo cambia qué significa dejarlo vacío).
- No se modifica el formulario `abm/asignacion_comprobantes` ni las tablas `ASIGNACIONES_COMP_NO_EMITIDOS`/`RECEPTORES` — son fuente de lectura, no se les agrega dato nuevo.
- No se resuelve el caso de reasignaciones retroactivas (ver Riesgos): se usa la asignación
  *vigente* al momento de correr el reporte, no la que estaba vigente cuando se hizo el cobro.

## Decisions

### 1. Resolución del Cobrador vía cadena de asignación de folios, con LEFT JOIN
Para cada fila de `MOVIMIENTOS_FONDOS` (`M`), se agrega:

```sql
LEFT JOIN ASIGNACIONES_COMP_NO_EMITIDOS A
  ON A.COD_TALONARIO = M.COD_TALONARIO
  AND A.NRO_COMPROBANTE = M.NRO_COMPROBANTE
  AND A.RE_ASIGNADO = 0
LEFT JOIN RECEPTORES R ON R.COD_RECEPTOR = A.COD_RECEPTOR
LEFT JOIN COBRADORES COB ON COB.COD_COBRADOR = R.COD_COBRADOR
```

`COB.COD_COBRADOR`/`COB.NOMBRE` reemplazan a `COALESCE(MC.COD_COBRADOR_ASIGNADO, ZC.COD_COBRADOR)`
como fuente del Cobrador, tanto para la columna de salida `COBRADOR` como para el filtro
`FILTRO_COBRADOR`. Se usa `LEFT JOIN` (no `INNER`) en toda la cadena a propósito: un comprobante que
nunca pasó por "Asignación de Comprobantes" (series de cobro automático en caja, `R-`/`E-N`) no
encuentra fila en `ASIGNACIONES_COMP_NO_EMITIDOS` y resuelve `COB.COD_COBRADOR = NULL` de forma
natural — que es exactamente la señal que necesita el Requirement de "Caja/Otros" (no hace falta
ninguna lógica especial por prefijo de serie).

**Alternativa descartada**: identificar "caja" por prefijo de serie (`R-`/`E-N`) tal como se
planteó inicialmente. Se descartó porque el cliente confirmó que una cajera puede tener asignada
manualmente una serie con otro prefijo (ej. `AF`, `AH`), así que el prefijo no es un indicador
confiable — la fuente de verdad es la asignación real en `ASIGNACIONES_COMP_NO_EMITIDOS`/`RECEPTORES`.

### 2. Agrupación por comprobante con SUM, dentro del FOR existente por `COD_CONFIGURACION`
En vez del `FOR` interno que hace `SUSPEND` por cada fila de `CUOTAS_PERIODICAS`, se agrupa por
`NRO_COMPROBANTE` (`SELECT M.NRO_COMPROBANTE, SUM(CU.MONTO), SUM(CU.DESCUENTO), MIN(M.FECHA), ...
GROUP BY M.NRO_COMPROBANTE, M.COD_TALONARIO, M.FECHA`) antes de aplicar el formateo de importes y
`SUSPEND`. El resto de los campos por fila (fecha, cliente, propuesta, zona, medio de cobro, gestión
cobrador) no varía entre cuotas del mismo comprobante (comparten `COD_MOVIMIENTO_FONDO`), así que
agrupar no pierde información en esas columnas.

### 3. Medio de Cobro y Zona/Ruta se mantienen con la lógica vieja (MC/ZC)
Aunque se reemplaza el uso de `MC`/`ZC` para resolver el Cobrador, esas tablas se siguen joineando
para calcular `MEDIO_COBRO` (`IIF(ZC.COD_COBRADOR IS NOT NULL, 'DOMICILIO', 'OTRAS FORMAS DE PAGO')`)
y `ZONA_COBRANZA` de salida — son un atributo de configuración del cliente (a qué ruta pertenece),
no de quién efectivamente cobró ese comprobante puntual, y ningún punto del reclamo pidió cambiar
ese indicador.

## Risks / Trade-offs

- **[Riesgo] Reasignación retroactiva**: si un comprobante se reasignó de un receptor a otro después
  de haberse usado para cobrar, el filtro `RE_ASIGNADO = 0` toma el receptor *actual*, no el que
  tenía asignado el comprobante al momento del cobro → el reporte podría, en un caso así, mostrar el
  cobro bajo el nuevo dueño de la serie en vez de quien realmente lo cobró en su momento.
  → Mitigación: no se resuelve en este change (no surgió como caso real en la validación con datos
  de septiembre 2026); si en producción aparece un caso de reasignación retroactiva que lo requiera,
  se puede resolver con un `JOIN` a `HIST_ASIG_COMP_NO_EMITIDOS` filtrando por `FECHA_ASIGNACION <=
  M.FECHA` en un change posterior — queda anotado, no bloquea esta corrección.
- **[Riesgo] Comprobantes de series nunca asignadas manualmente**: hoy solo la serie `A-O002` (José
  Juan Villa Arias) tiene receptor-cobrador cargado en `RECEPTORES`; el resto cae en "Caja/Otros"
  por defecto (incluye a otros cobradores que todavía no tengan su serie dada de alta en
  `abm/asignacion_comprobantes`). → Mitigación: es un tema de carga de datos del lado del cliente,
  no del reporte — cuando den de alta la asignación de un cobrador nuevo, sus cobros van a
  empezar a resolver correctamente sin tocar el procedure de nuevo.
- **[Trade-off] BREAKING de comportamiento por defecto**: el reporte sin Cobrador seleccionado deja
  de mostrar "todo mezclado" y muestra "Caja/Otros" — ya validado y confirmado explícitamente con el
  desarrollador/cliente (ver proposal.md).

## Migration Plan

Cambio de un solo stored procedure (`CREATE OR ALTER PROCEDURE`), sin cambio de firma. Se aplica vía
script en `db-scripts/cobranza_mantenimiento/pendientes/`, con confirmación explícita del
desarrollador antes de ejecutarse (protocolo estándar del repo). No requiere migración de datos ni
rollback especial: `CREATE OR ALTER` es reversible corriendo la versión anterior del mismo script.
