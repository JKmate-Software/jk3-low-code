## Context

Ver `proposal.md` - Why. El formulario `abm/importar_usuarios_empleados_vendedores` (COD_PROCESO_SISTEMA 111741698) existe en blanco, sin `NOMBRE_TABLA` asociada. El patrón de referencia ya implementado en JK3 es el formulario `abm/importacion_movimientos_fondos` (COD_PROCESO_SISTEMA 100841289): `INPUT FILE` + `HTMLBOX` con SheetJS (`xlsx.full.min.js` vía CDN) que parsea el Excel en el navegador, botones `Cargar archivo` / `Validar` / `Importar`, y dos `SELGRID` (datos a importar con `MENSAJE_ERROR`, y resultados). Se replica ese mismo esqueleto de UI, adaptado a que la carga inserta directo a una tabla de staging en vez de mantener el parseo solo en memoria del navegador.

Las tablas destino (`USUARIOS`, `EMPLEADOS`, `VENDEDOR`) tienen referencias circulares entre sí (`EMPLEADOS.COD_USUARIO` ↔ `USUARIOS.COD_EMPLEADO`, `USUARIOS.COD_VENDEDOR_POR_DEFECTO` → `VENDEDOR.COD_VENDEDOR` → `VENDEDOR.COD_EMPLEADO`), y `USUARIOS` no tiene columna de perfil de seguridad propia: esa relación vive en la tabla puente `USUARIOS_PERFILES_SEGURIDAD`.

## Goals / Non-Goals

**Goals:**
- Completar el formulario 111741698 con un flujo de carga masiva Excel → staging → validación → alta definitiva, reutilizando el patrón ya validado en `abm/importacion_movimientos_fondos`.
- Aislar el parseo del Excel (cliente) de la lógica de alta (stored procedures), para que la validación y el alta puedan re-ejecutarse sobre el mismo lote sin volver a leer el archivo.

**Non-Goals:**
- Generar el Excel en blanco con los catálogos (queda para una versión futura).
- Detección de duplicados (por ALIAS, documento, o cualquier otro criterio).
- Reutilizar un domicilio existente: siempre se crea uno nuevo por fila.
- Editar los datos de una fila ya cargada desde la grilla (la corrección de un error se resuelve corrigiendo el Excel y volviendo a cargar, o encarándolo en una versión futura).

## Decisions

**1. Tabla de staging `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` en vez de mantener el lote solo en memoria del navegador.**
Refleja el patrón JK3 ya establecido de tablas `SEMI_*` para lotes pendientes de procesar (visto en `SEMI_MOVIMIENTOS_FONDOS`). Permite que `Validar` y `Guardar` sean acciones de servidor independientes y reentrantes sobre el mismo lote, sin depender del estado del navegador. Columnas: las mismas de la hoja "Planilla imp" (ya con los `COD_*` resueltos por el Excel) + `MENSAJE_ERROR` (VARCHAR, vacío = sin error) + `COD_DOMICILIO_GENERADO`, `COD_EMPLEADO_GENERADO`, `COD_USUARIO_GENERADO`, `COD_VENDEDOR_GENERADO` (para trazar qué se creó a partir de cada fila, usados por `PROC_LIST_RES_USR_EMP_VEND`).

**2. Tres stored procedures separados (`PROC_VAL_SEMI_USR_EMP_VEND`, `PROC_INS_USR_EMP_VEND`, `PROC_LIST_RES_USR_EMP_VEND`) en vez de uno solo.**
Decisión explícita del usuario por principio de responsabilidad única: validar (solo lectura), importar (escritura), y listar resultados (solo lectura) son operaciones con ciclos de vida distintos — se puede re-validar sin re-importar, y el listado de resultados no necesita repetir la lógica de alta. Nombres ajustados a los prefijos de la skill `firebird-conventions` (`PROC_VAL_`/`PROC_INS_`/`PROC_LIST_`); `PROC_LIST_RES_USR_EMP_VEND` reemplaza el literal original `PROC_LISTAR_RESULT_IMPORT_USR_EMP_VEND` (38 caracteres, supera el límite de 31 de Firebird 3.0).

`PROC_VAL_SEMI_USR_EMP_VEND` y `PROC_INS_USR_EMP_VEND` son invocados directo por la app (botones `Validar`/`Guardar`), por lo que exponen el contrato estándar de la skill (`RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)`) además del `MENSAJE_ERROR` por fila ya existente en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` — son cosas distintas: uno es el resultado de la ejecución completa del SP, el otro es el detalle por fila del lote. `PROC_LIST_RES_USR_EMP_VEND` es un listado (`SUSPEND`) y no lleva ese contrato.

**3. `PROC_INS_USR_EMP_VEND` procesa todo el lote de una sola ejecución, salteando filas con `MENSAJE_ERROR`.**
Alternativa considerada: bloquear el botón `Guardar` por completo si queda algún `MENSAJE_ERROR` sin resolver en el lote. Se descarta porque obligaría a corregir y re-subir el Excel completo por un solo registro con problemas, cuando el resto del lote ya es válido. Salteando las filas con error, el lote válido se importa igual y las filas con problemas quedan visibles en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` (sin `COD_USUARIO_GENERADO`) para corregir y reintentar. La corrección de una fila individual sin volver a cargar el Excel completo queda fuera de alcance de esta versión (ver Non-Goals).

**4. Autogeneración de `LEGAJO` (Empleado y Vendedor) a partir del último valor existente.**
El Excel no trae `LEGAJO` (columna no presente en la plantilla del cliente). Se resuelve dentro de `PROC_INS_USR_EMP_VEND` con `SELECT MAX(LEGAJO) + 1` (o el generador que ya use el ABM manual de Empleados/Vendedor, a confirmar en tasks) por separado para `EMPLEADOS.LEGAJO` y `VENDEDOR.LEGAJO`, ya que son secuencias independientes.

**5. Orden de alta fila por fila: Domicilio → Empleado → Usuario → Vendedor → cierres circulares → Perfil de Seguridad.**
Impuesto por las FK: `EMPLEADOS.COD_DOMICILIO` requiere el domicilio ya creado; `USUARIOS.COD_EMPLEADO` requiere el empleado ya creado; `VENDEDOR.COD_EMPLEADO` requiere el empleado; y los círculos `EMPLEADOS.COD_USUARIO` / `USUARIOS.COD_VENDEDOR_POR_DEFECTO` solo pueden cerrarse con un `UPDATE` posterior a que ambos lados existan.

**6. Valores por defecto para columnas `NOT NULL` no cubiertas por el Excel.**
Se resuelven dentro de `PROC_INS_USR_EMP_VEND` con el valor por defecto de dominio de cada campo (ej. flags booleanos en 0, textos de referencia con constante razonable) — el detalle campo por campo se define en `tasks.md` durante la implementación, no cambia el contrato de la spec.

## Risks / Trade-offs

- **[Riesgo] `PROC_VAL_SEMI_USR_EMP_VEND` no puede anticipar todos los errores posibles** (ej. una violación de constraint no prevista) → **Mitigación**: ninguna — `PROC_INS_USR_EMP_VEND` no usa transacción autónoma por fila ni captura excepciones (`WHEN ANY DO`), por decisión explícita de no usar esos mecanismos salvo pedido puntual. Si una fila falla a mitad del alta, la excepción se propaga sin capturar y deshace todo lo insertado en esa ejecución del procedure (no solo la fila en curso); quien opera el formulario deberá corregir el dato que rompió el alta y volver a ejecutar "Guardar" sobre el lote completo.
- **[Riesgo] Recarga del mismo Excel duplica todo el lote** (no hay detección de duplicados, decisión explícita del usuario) → **Mitigación**: ninguna en esta versión; es una limitación conocida y aceptada para la primera entrega, a comunicar a quien opera el formulario.
- **[Riesgo] Dependencia de un CDN externo (`cdn.jsdelivr.net`) para SheetJS** → **Mitigación**: ninguna adicional; es el mismo patrón ya en producción en `abm/importacion_movimientos_fondos`, el riesgo ya está aceptado por el proyecto.

## Open Questions

(ninguna — las decisiones pendientes de la exploración quedaron resueltas en la sección Decisions)
