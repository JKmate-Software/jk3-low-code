## Context

Ver `proposal.md` - Why. `PROC_CONTRATOS_CLIENTES_PAR` alimenta el webservice `contratosClientesPar`, consumido además de por `consultageneralcliente` por `abm/consultageneralxcliente` (en desuso) y `abm/infoparcelas` (activo). La SP tiene 4 bloques `SELECT ... INTO ...` casi idénticos, uno por cada vía de búsqueda (parcela sin contrato-parcela, parcela con contrato-parcela, cliente, propuesta); todos ya joinean `CLIENTES CLI ON CL.COD_CLIENTE = CLI.COD_CLIENTE`.

## Goals / Non-Goals

**Goals:**
- Exponer si la persona de cada fila de `PROC_CONTRATOS_CLIENTES_PAR` falleció, sin romper a `abm/infoparcelas` (otro consumidor real del mismo webservice).
- Mostrar ese dato en `GRILLAHOJA2` de `consultageneralcliente`.

**Non-Goals:**
- No se agrega la columna nueva a la UI de `abm/infoparcelas` ni de `abm/consultageneralxcliente` (fuera de alcance; ver proposal.md - Impact).
- No se toca el alta de `CLIENTES.FECHA_FALLECIMIENTO` (ya funciona desde `llamada_dat_per`).
- No se agrega ningún flag/columna a `CONTRATOS_CLIENTES` ni se reasigna titularidad — es puramente de lectura/visualización.

## Decisions

**Exponer la fecha cruda (`FECHA_FALLECIMIENTO DATE`), no un booleano calculado.**
La SP ya devuelve otras fechas crudas que el JS formatea del lado cliente (ej. `FECHA_BAJA`, formateada en `cargarContratosClientes()` con `(item.FECHA_BAJA == null) ? "" : moment(item.FECHA_BAJA).format("DD/MM/YYYY")`). Seguir el mismo patrón evita introducir una segunda convención (fecha vs. flag) en la misma SP y deja la decisión de cómo mostrarlo (texto condicional, ícono, tooltip) en la capa de presentación, que es donde ya se resuelven las demás columnas de esta grilla. Alternativa considerada: un `SMALLINT` tipo `TITULAR_FALLECIDO` (0/1) — descartada por duplicar información que ya está en la fecha y por needing una decisión de formato en la SP en vez de en el JS.

**Nombre del campo: `FECHA_FALLECIMIENTO` (igual al nombre de columna en `CLIENTES`).**
No hay colisión con ningún output existente de `PROC_CONTRATOS_CLIENTES_PAR`. Reusar el mismo nombre que la columna origen evita ambigüedad y sigue la convención de este repo de nombrar por el concepto de negocio real.

**Modificar la SP compartida en vez de crear una copia/wrapper exclusivo para `consultageneralcliente`.**
Agregar un campo de resultado es un cambio aditivo (`JKMT_DONDE_SE_USA` lo confirma como riesgo BAJO): los consumidores existentes usan `SELECT *` sobre el resultado y bindean por nombre de campo, así que no dejan de funcionar por una columna adicional que no usan. Aislar la lógica en una SP nueva hubiera evitado tocar código compartido, pero habría duplicado las 4 queries casi idénticas de `PROC_CONTRATOS_CLIENTES_PAR` (con el mismo costo de mantenimiento a futuro) solo para evitar un cambio de bajo riesgo ya evaluado.

## Risks / Trade-offs

- **Los 4 bloques casi duplicados de la SP deben editarse en paralelo** → un desarrollador que edite solo uno introduce inconsistencia entre vías de búsqueda (ej. buscar por cliente muestra el dato, buscar por propuesta no). Mitigación: el task de implementación lista explícitamente los 4 bloques a tocar, y la verificación manual debe probar las 3 formas de búsqueda de `consultageneralcliente` (por cliente, por propuesta, por parcela), no solo una.
- **`abm/infoparcelas` consume la misma SP y no se prueba en este change** → si en el futuro esa pantalla empieza a fallar por algo no relacionado, alguien podría sospechar de este cambio. Mitigación: dejarlo anotado en proposal.md - Impact (ya hecho) para que quede trazable.
