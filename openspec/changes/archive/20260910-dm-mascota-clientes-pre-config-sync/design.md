## Context

Ver `proposal.md` - Why/Impact. `PROC_ACT_CLIENTES_PRE_CONFIG` recibe `COD_CONFIGURACION`, itera las filas de `PRE_CONFIG_CLIENTE` de esa configuración y, por cada una, hace `INSERT INTO CLIENTES` (rama `COD_CLIENTE_EXISTENTE = 0`) o `UPDATE CLIENTES` (rama contraria). Ninguna de las dos ramas lee hoy `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA`/`COLOR_MASCOTA` de `PRE_CONFIG_CLIENTE` ni escribe esas columnas ni `ES_MASCOTA` en `CLIENTES`, aunque ambas tablas ya las tienen. Hay 25 casos ya confirmados en DESARROLLO con este gap (referencia de magnitud, no de alcance del backfill — ver más abajo).

## Goals / Non-Goals

**Goals:**
- Que `PROC_ACT_CLIENTES_PRE_CONFIG` propague tipo, raza y color de mascota en ambas ramas, calculando `ES_MASCOTA` de forma consistente.
- Corregir retroactivamente los clientes ya confirmados con este gap, sin asumir qué base lo va a ejecutar ni qué datos tiene.

**Non-Goals:**
- No se toca ningún formulario, webservice, browser ni reporte — el fix es enteramente dentro del procedure y un script de datos.
- No se resuelve el caso de un cliente que "deja de ser mascota" (no hay ningún flujo hoy que borre `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA` desde `PRE_CONFIG_CLIENTE` intencionalmente) — por eso la rama UPDATE preserva en vez de limpiar.
- No se modela `ES_MASCOTA` como columna calculada/generada ni se agrega constraint de BD — sigue siendo una columna seteada por lógica de procedure, igual que hoy tratan el resto de los campos de `CLIENTES` en este mismo procedure.

## Decisions

**Condición de `ES_MASCOTA`: `IIF(COD_TIPO_MASCOTA IS NOT NULL OR COD_RAZA_MASCOTA IS NOT NULL, 1, NULL)`.**
Es un OR explícito (confirmado con el desarrollador) y no fuerza `0` cuando no hay dato — mantiene el mismo criterio de "ausencia de dato = NULL" que ya usa el resto del procedure (ej. `COD_NACIONALIDAD`, `COD_ESTADO_CIVIL`).

**Rama UPDATE usa `COALESCE(:CAMPO_NUEVO, CLIENTES.CAMPO)` en vez de sobreescritura directa.**
Alternativa descartada: pisar siempre con lo que traiga `PRE_CONFIG_CLIENTE`. Se descarta porque un cliente puede ser reprocesado por este procedure más de una vez (ediciones de contrato) y una vuelta posterior sin datos de mascota no debe borrar lo ya cargado. Este patrón ya es el que usa el procedure para `COD_NACIONALIDAD`, `TELEFONO_REFERENCIA` y `PERSONA_REFERENCIA` en la misma rama — se sigue la misma convención en vez de introducir una nueva.

**Backfill como script SQL genérico por criterio, no por lista de códigos.**
Alternativa descartada: generar el `UPDATE` con los códigos de cliente puntuales detectados en DESARROLLO. Se descarta porque el desarrollador va a correr el script contra otra base con datos distintos — el criterio debe ser genérico para ser correcto en cualquier instancia. Mismo `COALESCE` que en el procedure, para no pisar un dato que `CLIENTES` ya tuviera cargado por otra vía.

**El puente hacia `CLIENTES` no es `PRE_CONFIG_CLIENTE.COD_CLIENTE` directo — es `CONFIG_CUOTA_PER_CLIENTES`.**
Encontrado durante el apply (corrección del desarrollador): `PRE_CONFIG_CLIENTE.COD_CLIENTE` solo se sincroniza en la rama de alta de `PROC_ACT_CLIENTES_PRE_CONFIG` (`UPDATE PRE_CONFIG_CLIENTE SET COD_CLIENTE = ...` después del `INSERT`); en la rama de cliente ya existente nunca se escribe, así que suele quedar distinto o desactualizado respecto al cliente real. El criterio correcto del backfill es `PRE_CONFIG_CLIENTE` → `CONFIG_CUOTA_PER_CLIENTES` por `(COD_CONFIGURACION, ORDEN)` → `CLIENTES` por `COD_CLIENTE` — el mismo camino que ya usan `PROC_GET_MASC_X_CERTI` y `PROC_GET_DATOS_REPORT_MASC` para leer estos datos. Validado contra DESARROLLO: el join directo (incorrecto) daba 25 casos; el join vía `CONFIG_CUOTA_PER_CLIENTES` da 7 — confirma que el primero traía falsos positivos por `COD_CLIENTE` desactualizados.

**Ubicación de los scripts: `db-scripts/crm/`.**
El repo pide `db-scripts/<NombreFormulario>/pendientes/`, pero este cambio no pertenece a un formulario puntual (toca un procedure compartido por 6 flujos de venta distintos). Confirmado con el desarrollador durante el apply: van ambos scripts (procedure + backfill) a `db-scripts/crm/pendientes/`.

**El procedure también se aplica como script manual, no vía tool MCP — no hay una tool de "modificar procedure".**
Descubierto durante el apply: a diferencia de `modificar_webservice`/`modificar_browser`, el catálogo de `jk3-DESARROLLO` no tiene ninguna tool para alterar un stored procedure directamente, y `query_database` está explícitamente restringida a SELECT (lo prohíbe incluso con confirmación). La única tool relacionada (`agregar_script_sql_pedido`) tampoco ejecuta nada — solo registra el DDL en el historial de un "Pedido" de un formulario puntual, y exige un `formId` que este cambio no tiene. Conclusión: el `CREATE OR ALTER PROCEDURE` completo se redacta como script en `db-scripts/crm/pendientes/` igual que el backfill, y lo aplica el desarrollador manualmente — no hay ninguna vía para que el agente lo ejecute, ni siquiera con confirmación explícita.

## Risks / Trade-offs

- **[Riesgo] El backfill puede tocar clientes que ya tenían `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA`/`COLOR_MASCOTA` cargados en `CLIENTES` por otra vía distinta de `PRE_CONFIG_CLIENTE`, y el `COALESCE` los deja como estaban — pero si `CLIENTES.ES_MASCOTA` estuviera en `0` explícito (no `NULL`) para alguno de esos casos, el script lo pisa a `1`.** → Mitigación: antes de ejecutar el script en cada base, revisar cuántas filas matchean la condición con `ES_MASCOTA = 0` explícito (no solo `NULL`) y confirmar con el desarrollador si corresponde tocarlas.
- **[Riesgo] El procedure modificado es compartido por 6 flujos de venta/contrato distintos (ver Impact en proposal.md).** → Mitigación: el cambio solo agrega columnas al `INSERT`/`UPDATE` interno a `CLIENTES`, no cambia la firma de entrada/salida del procedure ni el comportamiento para clientes sin datos de mascota — riesgo clasificado BAJO, pero conviene una verificación manual en al menos uno de los 6 flujos después de compilar.

## Migration Plan

1. Capturar el DDL actual de `PROC_ACT_CLIENTES_PRE_CONFIG` con `extract_ddl` (referencia de rollback).
2. Redactar el `CREATE OR ALTER PROCEDURE` completo con los 4 campos agregados y dejarlo en `db-scripts/crm/pendientes/act-clientes-pre-config-sync-mascota.sql`, sin ejecutar.
3. Redactar el `UPDATE` de backfill y dejarlo en `db-scripts/crm/pendientes/backfill-mascota-clientes-pre-config.sql`, sin ejecutar.
4. Mostrarle ambos scripts al desarrollador y pedir confirmación explícita, uno por uno, antes de que cualquiera de los dos se aplique.
5. El desarrollador aplica ambos manualmente contra la base (no hay ninguna tool MCP para ejecutar DDL de procedure, y `query_database` está restringida a SELECT). Recién cuando confirma que cada script quedó aplicado, se mueve ese archivo a `db-scripts/crm/aplicados/` con prefijo `AAAAMMDD-`.
6. Verificación post-aplicación del procedure: releer con `extract_ddl` en frío y confirmar que las 4 columnas están en ambas ramas.
7. Rollback del procedure: `CREATE OR ALTER PROCEDURE` con el DDL anterior (capturado en el paso 1). El backfill no tiene rollback automático — de ser necesario revertirlo, requeriría otro script a medida a partir de un backup previo.
