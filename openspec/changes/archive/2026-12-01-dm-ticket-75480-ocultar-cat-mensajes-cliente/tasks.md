## 1. Respaldo previo (antes de cualquier cambio de BD)

- [x] 1.1 Extraer con `extract_ddl` (jk3-DESARROLLO) el DDL vigente de `PROC_GET_MENSAJES_CLIENTES`, envolverlo en `SET TERM` y guardarlo en `db-scripts/consultageneralcliente/rollback/02-proc-get-mensajes-clientes-ocultar-categorias-rollback.sql`. Verificar que tenga la firma (`COD_CLIENTE_ENTRA`, 7 columnas de salida) y que el `WHERE` sea solo `MC.COD_CLIENTE = :COD_CLIENTE_ENTRA` (si no, la base cambió desde la propuesta: revisar el script 02 antes de aplicar).

## 2. Base de datos (DESARROLLO, con confirmación en jkmate-apply)

- [x] 2.1 Aplicar `db-scripts/consultageneralcliente/pendientes/01-cat-mensaje-oculta-en-mensajes-cliente.sql`. Verificar con `SELECT COUNT(*) FROM CAT_MENSAJE WHERE OCULTA_EN_MENSAJES_CLIENTE IS DISTINCT FROM 0` que dé 0.
- [x] 2.2 Aplicar `db-scripts/consultageneralcliente/pendientes/02-proc-get-mensajes-clientes-ocultar-categorias.sql`. Verificar que `RDB$PROCEDURE_SOURCE` contenga `OCULTA_EN_MENSAJES_CLIENTE` y que la firma siga igual (1 parámetro de entrada, 7 de salida).

## 3. Verificación funcional (DESARROLLO, solo lectura)

- [x] 3.1 Elegir un cliente con mensajes de varias categorías y alguno sin categoría (si existe). Comparar `SELECT COUNT(*) FROM PROC_GET_MENSAJES_CLIENTES(<cliente>)` contra `SELECT COUNT(*) FROM MENSAJES_CLIENTES MC INNER JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO WHERE MC.COD_CLIENTE = <cliente>`: deben coincidir (sin categorías marcadas no cambia nada), y los mensajes sin categoría deben aparecer con `CATEGORIA` vacía.
- [x] 3.2 Ocultamiento de una categoría marcada (cambia configuración, así que lo hace el desarrollador fuera de `db-scripts/`, no el agente): marcar una categoría de prueba en DESARROLLO, ver que sus mensajes desaparezcan de `GRID_MENSAJE_USUARIOS` en `abm/consultageneralcliente` y volver la marca a 0. Confirmación del desarrollador (captura o descripción).

## 4. Testing automatizado (Playwright)

- [x] 4.1 `consultageneralcliente` ya está en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "consultageneralcliente"` (toolchain externo, ver `playwright/README.md`) y verificar que pase. No hace falta spec puntual (no cambia el formulario).

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador que el ABM de categorías de mensaje de escritorio (si se usa en Jardín de la Paz) sigue grabando categorías nuevas con la columna agregada (no usa `INSERT` sin lista de columnas).
  - 2026-11-30, el desarrollador confirmó que el ABM de escritorio sí se usa en Jardín de la Paz. Su actualización queda para un ticket nuevo que va a cargar Juan, fuera de este change. No se comprobó en este change si el ABM sigue grabando con la columna nueva.

## 6. Pase a Jardín de la Paz (lo hace el desarrollador, fuera de db-scripts/)

- [x] 6.1 Después de que la columna y el SP lleguen por la migración, ejecutar en esa base `UPDATE CAT_MENSAJE SET OCULTA_EN_MENSAJES_CLIENTE = 1 WHERE COD_CATEGORIA_MENSAJE IN (16, 17, 40, 41, 42, 53)` y confirmar que en Consulta General de Cliente ya no aparecen las gestiones del CRM. Confirmación del desarrollador.
