## Context

Ver proposal.md (Why). `LIST_REPORTE_MAYOR` es un SP compartido por varios clientes y reportes; la
versión vigente es idéntica en DESARROLLO, el VCS, flores-test, tepic-test y plenitud-test (mismo
largo 9882 y hash). No hay scripts pendientes del repositorio de migraciones sobre
`LIST_REPORTE_MAYOR`, `_FMT`, `_FILTRO`, `ASIENTOS_MODULOS` ni `MOVIMIENTOS_FONDOS`.

`NRO_COMPROBANTE` es `CHAR(15)` en `ASIENTOS_MODULOS`, `MOVIMIENTOS_FONDOS` y
`COMPROBANTES_PROVEEDORES`, y la salida del SP es `VARCHAR(15)`: no hay truncamiento.

En DESARROLLO (ejercicio 33, 31/12/2020, empresa 23) el bug se reproduce: hoy el SP devuelve
comprobantes de otros asientos por coincidencia de códigos.

| Asiento | Origen | Antes | Esperado |
|---|---|---|---|
| 6659 (30/11/2020) | `ASIENTOS_MODULOS` (una fila) | `A-0101-00032734` | `A-0131-00000402` |
| 6744 (31/12/2020) | `MOVIMIENTOS_FONDOS` (una fila) | `A-0101-00033826` | `A-0001-00000704` |
| 6697 (31/12/2020) | manual | `A-0101-00033849` | `NULL` |

A diferencia de los clientes, DESARROLLO tiene entre 2014 y 2021 cientos de **asientos resumen** por
año (un asiento contable con muchas filas de `ASIENTOS_MODULOS` o `MOVIMIENTOS_FONDOS`; p. ej. el
6453 de diciembre de 2020 con ~330 movimientos de fondos). En flores-test (2025-2026) y
plenitud-test (2026) no hay ninguno; en tepic-test (2026), 6 con dos movimientos de fondos.

## Goals / Non-Goals

**Goals:**
- `NRO_COMPROBANTE` correcto en las dos ramas, con la misma firma y el mismo resto de la salida.

**Non-Goals:**
- Desglosar pagos en cheques o en facturas canceladas (decisión del 26/11, ver validación).
- Quitar u ocultar el CUIT (no se trató).
- Corregir `LIST_REPORTE_MAYOR_FILTRO` (Libro Diario), que no usa `NRO_COMPROBANTE`.
- Tocar el renglón "SIN MOVIMIENTOS" (`TIPO = 1`): sigue la misma búsqueda con el `COD_ASIENTO` que
  trae hoy, sin cambio de comportamiento buscado.
- Otros posibles bugs del Mayor de Módulos Detallado (saldo duplicado por cheque).

## Decisions

- **Corregir el SP compartido en lugar de crear uno nuevo o un precompilador.** Es un bug, no una
  variante de cliente: en todos los clientes la clave usada es incorrecta (en Tepic muestra datos
  equivocados). Alternativa descartada: `PRV_`/proxy por cliente, que dejaría el error en los demás.
- **Orden de búsqueda: módulos primero, fondos después.** En las tres bases de testing ningún asiento
  está en las dos tablas, así que el orden no cambia resultados hoy; módulos primero conserva el
  comportamiento previo (incluido el fallback a `COMPROBANTES_PROVEEDORES`).
- **`FIRST 1` sin `ORDER BY`, también en asientos resumen** (decisión del desarrollador,
  2026-12-01). En los clientes la relación es 1 a 1 salvo 6 asientos de Tepic con dos movimientos
  de fondos (`T-AC00-…`, tipo 10895, consultado a Andrés Pelaez). En un asiento resumen se muestra
  uno de sus comprobantes; se descartaron devolver `'VARIOS'` o `NULL`. Si Andrés define otro
  criterio se ajusta sin cambiar la firma.
- **Mismo texto del SP salvo los dos bloques de búsqueda y el encabezado de comentario** exigido por
  las convenciones: facilita el diff y el review. Sin `WHEN ... DO`.
- **Dos `SELECT` puntuales por renglón** (índice por `COD_ASIENTO_CONTABLE` en ambas tablas, a
  verificar en la task de rendimiento) en vez de reescribir el `FOR SELECT` con `LEFT JOIN`: cambio
  mínimo y de bajo riesgo sobre un SP muy usado.

## Risks / Trade-offs

- [Rendimiento: un segundo `SELECT` en renglones sin módulo] → Verificar con `get_indices` que
  `ASIENTOS_MODULOS.COD_ASIENTO_CONTABLE` y `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE` estén indexados
  y medir un mayor de un ejercicio completo antes y después en DESARROLLO.
- [Usuarios de Tepic acostumbrados a ver un número (equivocado)] → Lo informa el mensaje de cierre.
- [`ReporteLibroMayorOriginal`/`ReporteLibroMayor6.1`/`sr_libro_mayor` sin la columna en el diseño] →
  Sin efecto negativo; se revisa en la vista previa del reporte.

## Migration Plan

1. Respaldo del SP vigente en `db-scripts/mayor_contabilidad/rollback/`.
2. Aplicar en DESARROLLO con `jkmate-apply` (ok explícito).
3. Archivar: adoptar el DDL y subirlo a ClienteFlutterMigraciones; desde ahí se aplica en cada cliente.
4. Rollback: ejecutar el script de `rollback/` (restaura la versión anterior, misma firma).

## Open Questions

- Criterio para los 6 asientos de Tepic con dos movimientos de fondos (consultado a Andrés). No
  cambia la firma ni las tasks.
