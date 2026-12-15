**Tarea JKmate:** #6458 -- Optimizar procedimientos de carga de tickets.

## Why

`PROC_GET_TICKETS_ADMIN_PORTAL` (grilla de tickets del admin portal, formulario
`170421179-misTicketsInterno`) sigue tardando ~3,6s en una llamada típica (P_CANTIDAD=10000) incluso
después de corregir el cuello de botella principal (índice `IDX_DET_RECLAMOS_CLIENTES_ULT` para el
`NOT EXISTS` de "último detalle por reclamo", ya aplicado fuera de este change). El `ORDER BY` del
`FOR SELECT` está armado con `CASE WHEN` sobre los parámetros `P_ORDEN_DESC`/`P_ORDEN_POR_AGENDA` para
soportar las 4 combinaciones de orden (por fecha asc/desc, por próxima agenda asc/desc). Firebird no
puede usar un índice para ordenar por una expresión calculada: tiene que materializar y sortear en
memoria/disco los ~34.805 candidatos en cada llamada, sin importar cuál sea el resultado final.
Reproducido en esta sesión: la misma consulta con `ORDER BY D.FECHA_ORDEN DESC` literal (sin `CASE`)
bajó de ~3,59s a ~2,37s promedio (3 corridas, `analyze-query-performance`).

## What Changes

- Reestructurar el `FOR SELECT` de `PROC_GET_TICKETS_ADMIN_PORTAL` para que el `ORDER BY` sea literal
  en cada combinación de `P_ORDEN_DESC`/`P_ORDEN_POR_AGENDA`, en vez de una expresión `CASE` calculada,
  para que el optimizador pueda usar el índice existente en lugar de un sort completo.
- Sin cambios en parámetros de entrada, columnas de salida, filtros ni orden de resultado percibido
  por el usuario: es una reescritura interna del procedure, el comportamiento observable no cambia.

## Capabilities

Sin capabilities nuevas ni modificadas: es una optimización interna de un procedure existente, no
cambia ningún requisito de comportamiento observable (mismos filtros, mismas columnas, mismo criterio
de orden resultante). `skip_specs: true` en `.openspec.yaml`.

## Impact

- **Código/formulario afectado**: `170421179-misTicketsInterno` (ningún control/evento del formulario
  cambia; el procedure no se edita desde el VFS sino vía script SQL).
- **Tools MCP**: ninguna (no hay cambio estructural de formulario, controles ni columnas de grilla).
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` (recrea el cuerpo del procedure,
  mismos parámetros y columnas de retorno). Sin cambios de esquema (tablas/índices): el índice
  `IDX_DET_RECLAMOS_CLIENTES_ULT` que usa ya existe, aplicado en un fix previo fuera de este change.
- **Dependencias**: sin cambios en `dependencias/dependencias.json`.
- **Fuera de alcance**: el procedure equivalente del lado cliente (no identificado ni explorado
  todavía) y `PROC_GET_CONTEO_BANDEJAS`/`PROC_GET_CONTEO_MIS_PENDIENTES` (comparten el patrón
  `NOT EXISTS` pero no tienen `ORDER BY` dinámico, este problema no les aplica).
