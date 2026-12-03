## Context

Ver proposal.md (Why). `PROC_GET_MENSAJES_CLIENTES` lee `MENSAJES_CLIENTES` del cliente con `INNER JOIN CLIENTES` y `USUARIOS`, y resuelve `CATEGORIA` con un subselect a `CAT_MENSAJE` (por eso hoy devuelve también los mensajes sin categoría). No filtra nada. Lo consumen ~18 formularios y el reporte `DatosCliente` a través de 4 webservices.

## Goals / Non-Goals

**Goals:**
- Ocultar por configuración, por base y por categoría, sin cambiar lo que se graba.
- Comportamiento idéntico en las bases que no marquen ninguna categoría.

**Non-Goals:**
- `PROC_GET_MENSAJES_CLIENTES_EXT`, `PROC_GET_MENSAJES_CLIENTES_AGG`, `PROC_GET_MENSAJESCLIE_X_CLIE` y demás SPs de mensajes: no se filtran.
- Exponer la marca en el ABM de categorías de mensaje: se carga por SQL en la base del cliente. Si hace falta editarla desde una pantalla, es otro change.
- Borrar o modificar mensajes ya grabados.

## Decisions

### D1. Columna nueva y no una existente
`GESTION_PROSPECTOS` y `PROSPECCION` ya existen, pero las leen ~15 SPs de paneles y pendientes del CRM (`PROC_GET_PANEL_PROSP_*`, `PROC_GET_MNSJE_PEND_PROSP_*`, etc.); marcarlas cambiaría esos paneles. `ES_PRIVADO` tiene otro significado (`PROC_GET_CAT_MENSAJE_X_USU`). Nombre `OCULTA_EN_MENSAJES_CLIENTE` (26 caracteres, ≤ 31): genérico, porque aplica a todos los consumidores del SP, no solo a Consulta General de Cliente.
- `SMALLINT DEFAULT 0` como el resto de los flags de `CAT_MENSAJE`. Firebird 3 no completa el default en filas existentes al agregar una columna nullable: el script hace `UPDATE ... SET ... = 0 WHERE ... IS NULL` para dejar todo en 0. Igual el SP trata NULL como 0 (no oculta).

### D2. Filtro en el SP compartido
Elegido por el desarrollador: como la marca arranca en 0, ninguna base cambia hasta que se configure. En una base con marcas, la categoría se oculta en todas las pantallas que usan el SP, que es lo coherente con "no mostrar en mensajes del cliente".
- Alternativa descartada: SP y webservice nuevos solo para `consultageneralcliente`. Solo se justifica si en las otras pantallas de la misma base hay que seguir viendo esos mensajes.
- El filtro se hace con `NOT EXISTS` sobre `CAT_MENSAJE` con la marca en 1, para no perder los mensajes sin categoría ni cambiar los `INNER JOIN` existentes. Se mantienen firma, columnas y orden; se agrega el encabezado Nombre/Descripción/Última modificación (convención firebird-conventions).

### D3. Scripts en db-scripts/consultageneralcliente
La capability vive bajo `consultageneralcliente`. Dos scripts: `01` agrega la columna (y deja las filas en 0), `02` altera el SP. El `02` depende del `01` (referencia la columna). La columna es `CREATE` nuevo; su inverso (`ALTER TABLE CAT_MENSAJE DROP OCULTA_EN_MENSAJES_CLIENTE`) va en el encabezado y requiere antes reaplicar el rollback del SP. El SP es destructivo sobre algo existente: respaldo previo en `rollback/`.

## Risks / Trade-offs

- [En Jardín de la Paz las categorías marcadas desaparecen también de `clientes`, `imputyfacturacion`, `OtorgamientoTurnos`, `creditos`, `infoparcelas`, reporte `DatosCliente`, etc.] -> Aceptado por el desarrollador (D2).
- [198 mensajes de esas categorías cargados fuera del CRM también se ocultan] -> Aceptado; el filtro es por categoría, no por origen.
- [Consumidores fuera de JK3 (escritorio) que lean `CAT_MENSAJE` con `SELECT *` o inserten con lista de columnas implícita] -> Columna nullable con default: un `INSERT` sin lista de columnas fallaría. En DESARROLLO ningún SP hace `INSERT INTO CAT_MENSAJE`; el ABM de categorías de escritorio no se pudo revisar desde acá (verificación manual 5.1).
- [Hoy `jardines-paraguay-test` no tiene la columna] -> Viaja por la migración al archivar; recién después se marcan las categorías.

## Migration Plan

1. DESARROLLO: respaldo del SP en `rollback/`, aplicar `01` y `02` en orden (`jkmate-apply`, con confirmación).
2. Pase a Jardín de la Paz (desarrollador, fuera de `db-scripts/`): la columna y el SP viajan por la migración al archivar; luego `UPDATE CAT_MENSAJE SET OCULTA_EN_MENSAJES_CLIENTE = 1 WHERE COD_CATEGORIA_MENSAJE IN (16, 17, 40, 41, 42, 53)`.
3. Rollback: reaplicar `rollback/` del SP; la columna puede quedar (sin uso no tiene efecto) o borrarse con el inverso del `01`.
