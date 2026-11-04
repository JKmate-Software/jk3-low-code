## Context

`GRILLA_DET_ASIENTOS` (DATAGRID, `TABLA_ASOCIADA` `DET_ASIENTOS`) se llena con la plataforma y solo
trae los códigos. Un `setInterval` de 300 ms en FORM_SCRIPTS espera la primera fila y llama a
`completarGrillaDetAsientos()`. Esa función recorre las filas y, por cada código distinto de `""`,
llama con `WebserviceJKMT.Ejecutar(..., false)` (sincrónico) a `getCuentasXCodigo`,
`PROC_GET_PROVEEDORES_X_COD`, `PROC_GET_EMPLEADO_X_CODIGO` y `PROC_GET_CLIENTES_X_CODIGO`. Los SPs de
empleado y cliente devuelven 60 a 70 columnas para usar 1, y el de cliente además calcula el domicilio
completo de cada uno.

La PK de `DET_ASIENTOS` es `(COD_ASIENTO, COD_CUENTA, ITEM)`: `ITEM` solo no identifica la fila.

`PROC_GET_DET_ASIENTO_X_COD(COD_ASIENTO_ENTRA, ITEM_ENTRA)` ya devuelve el detalle de un asiento con
`CUENTAS.CODIGO_DESCRIPCION`, que no es el texto que muestra hoy la grilla (`CUENTAS.DESCRIPCION`).
Filtra con `DA.COD_ASIENTO = COALESCE(:COD_ASIENTO_ENTRA, DA.COD_ASIENTO)`, un patrón que en general
impide a Firebird usar el índice de `COD_ASIENTO`. No lo confirmamos con el plan, porque el MCP no lo
expone. Su único consumidor es `Browser_asientos_nuevo` (1008439), sin formulario linkeado ni
referencias en JS (DESARROLLO y Valles). No tiene webservice. `PROC_GET_DET_ASIENTOS` (sin
parámetros, devuelve la tabla entera) no tiene consumidores y no sirve.

## Goals / Non-Goals

**Goals:**
- Una llamada de red por asiento para todas las descripciones, con el mismo texto que hoy.
- Reutilizar `PROC_GET_DET_ASIENTO_X_COD` sin romper su firma ni su resultado actual.

**Non-Goals:**
- Reemplazar el `setInterval` de 300 ms que dispara la carga (no influye en el costo de la carga).
- Cambiar la forma de resolver las descripciones al elegir un valor con browser (`CLICKBUSCAR`), que
  ya guarda código y descripción juntos.
- Deslinkear los 4 webservices por código de `dependencias.json`, o dar de baja el browser huérfano.
- Llevar los cambios a bases de clientes (Valles Unidos): va por el circuito de pase.

## Decisions

**1. Reutilizar `PROC_GET_DET_ASIENTO_X_COD` en lugar de crear un SP nuevo.**
Ya resuelve "el detalle de un asiento" y su único consumidor está huérfano, así que conviene no duplicar
lógica. Alternativa descartada: un SP nuevo `PROC_GET_DET_ASIENTOS_DESCRIP` (sin riesgo para
consumidores, pero duplica la consulta del detalle).
Se agregan al **final** de la salida `CUENTA VARCHAR(50)`, `PROVEEDOR VARCHAR(250)`,
`EMPLEADO VARCHAR(100)` y `CLIENTE VARCHAR(100)`. Los parámetros y las 7 columnas actuales no cambian
(riesgo BAJO para el browser).

**2. Filtro que use el índice, con la misma semántica.** `IF (:COD_ASIENTO_ENTRA IS NOT NULL)` usa
`WHERE DA.COD_ASIENTO = :COD_ASIENTO_ENTRA`, y el `ELSE` conserva el comportamiento original (sin
filtro de asiento). `ITEM_ENTRA` sigue con `COALESCE` en las dos ramas: se aplica sobre un conjunto ya
acotado. Las dos ramas repiten el SELECT, el mismo patrón que `PROC_GET_PROVEEDORES_X_COD`.
Alternativa descartada: `(:P IS NULL OR DA.COD_ASIENTO = :P)`, que Firebird 3 tampoco garantiza que
indexe. Como `COD_ASIENTO` e `ITEM` son PK (nunca `NULL`), el resultado es idéntico al original
(riesgo MEDIO por lógica interna, sin cambio de resultado).

**3. Joins: se mantiene el `INNER JOIN CUENTAS` original y se usa LEFT JOIN para el resto.**
Mantener el INNER JOIN conserva las filas que devuelve hoy (hay 0 filas de `DET_ASIENTOS` sin cuenta
en DESARROLLO). `PROVEEDORES` (+ `SUBCATEGORIAS_PROVEEDORES`), `EMPLEADOS` y `CLIENTES` van con LEFT
JOIN: un código `NULL` da una descripción `NULL` sin traer padrones. El texto del proveedor copia la
expresión de `PROC_GET_PROVEEDORES_X_COD`
(`RAZON_SOCIAL || COALESCE(' | ' || SP.DESCRIPCION, '') || COALESCE(' | MP: ' || MATRICULA_PROFESIONAL, '') || COALESCE(' | COD: ' || COD_PROVEEDOR, '')`).
`VARCHAR(250)` cubre el peor caso (100 + 50 + matrícula + código + separadores). Ese SP usa INNER JOIN
a subcategorías: con LEFT JOIN, un proveedor sin subcategoría mostraría su razón social en vez de
vacío (hoy no hay casos).

**4. Sin contrato `RESULTADO`/`MENSAJE_ERROR` y sin `WHEN ANY`.** El SP no lo tiene hoy y agregarlo
cambiaría su firma. Es un SP de consulta de dataset, como los `PROC_GET_*` que reemplaza. Por
convención de la casa, no se agrega un manejador genérico `WHEN ANY`.

**5. El webservice se da de alta con `crear_webservice_desde_procedure`**
(`nombreProcedure: PROC_GET_DET_ASIENTO_X_COD`). El webservice se llama igual que el SP, la tool es
idempotente y lo linkea al formulario en la misma llamada. Se crea **después** de aplicar el ALTER,
para que registre las columnas nuevas. Antes de usarlo, verificar con `consultar_webservice_por_nombre`
que los parámetros quedaron registrados como `COD_ASIENTO_ENTRA`/`ITEM_ENTRA`. Desde el JS se manda
solo `COD_ASIENTO_ENTRA`; `ITEM_ENTRA` se omite (nulos como campo omitido).

**6. JS: una llamada y asignación por clave `COD_CUENTA|ITEM`.** `completarGrillaDetAsientos()` toma el
`COD_ASIENTO` de la primera fila no vacía de la grilla, no de `#asiento`, porque `FORM_ONLOADRECORD`
puede correr después del timer. Si no hay `COD_ASIENTO` (alta), no llama a nada. Arma un mapa
`COD_CUENTA + "|" + ITEM` → descripciones y asigna `CUENTA`, `PROVEEDOR`, `EMPLEADO` y `CLIENTE` a cada
fila, con `""` si el valor es `null`. Usa solo esas 4 columnas de la respuesta: DEBE/HABER/LEYENDA de
la grilla no se pisan. Sigue haciendo lo de hoy con `LEYENDA` y DEBE/HABER, y termina en
`calcularTotalesAsiento()`.
**Disparo (corrección 2026-11-03, probado en Plenitud):** el `setInterval` cortaba con
`filas.length > 0`, pero al editar la plataforma pone primero una fila `[undefined]` y después carga
las filas del asiento: la función corría sobre la fila vacía y no llamaba a nada. `validarGrilla`
ahora completa la grilla cuando llega una fila con `COD_ASIENTO` (y recién ahí corta el timer). Sin
esas filas (alta), hace una sola pasada inicial sobre la fila vacía y no vuelve a tocar la grilla, así
las filas que agrega el usuario (sin `COD_ASIENTO`) no pierden sus descripciones. Trade-off: en el
alta el timer de 300 ms sigue activo mientras el formulario está abierto (un `some` sobre pocas filas).
**Pantalla de carga (2026-11-04):** en Plenitud el asiento 2226369 (5.815 filas) tarda ~6 s entre
`abm/getJsonGrilla` (plataforma) y la llamada al webservice. Se agregó el control "Pantalla de
cargando" (tipo 38, `ID: spinner`, 1117412475), el mismo patrón que `proveedores`: `validarGrilla`
lo muestra al llegar las filas del asiento, cede 50 ms para que el navegador lo dibuje y lo oculta
en un `finally` después de `completarGrillaDetAsientos()`. No cubre el tramo de `getJsonGrilla`.
La llamada se mantiene **sincrónica** (`false`). Con una sola llamada el costo es mínimo, y así la
asignación de `FuncionesGrillas.data(...).filas` y los totales quedan en el mismo orden que hoy, sin
riesgo de que el usuario edite la grilla a mitad de una carga asincrónica. Errores con `BSAlert`, no
con `alert`.

**7. Las funciones `getDescripcionCod*` se comentan**, no se borran, con una nota de fecha y change
(convención del JS de JK3). Ningún otro evento las usa: `ONPINTARCELDA` y los `CLICKBUSCAR` no las
llaman.

## Risks / Trade-offs

- [Un consumidor de `PROC_GET_DET_ASIENTO_X_COD` que no vimos] (otra base de cliente o una app fuera
  de JK3) → La firma no cambia, solo se agregan columnas al final, y el resultado de las existentes es
  idéntico. Un `SELECT *` recibe columnas de más; un `SELECT` de columnas puntuales no se entera.
- [El texto del proveedor deja de coincidir si alguien cambia `PROC_GET_PROVEEDORES_X_COD`] → Se
  documenta en el encabezado del script que la expresión es una copia. El browser
  `BrowserProveedores` ya guarda otro texto, así que la coincidencia exacta no es crítica.
- [Una fila con `COD_CUENTA|ITEM` sin pareja en la respuesta] (por ejemplo, una fila agregada en el
  cliente antes del timer) → queda con descripciones vacías, igual que hoy si el webservice no
  devuelve filas.
- [Asientos de casi 2.000 filas: la respuesta crece] → Son 11 columnas cortas por fila, mucho menos
  que hoy, que podía descargar el padrón de proveedores en cada fila.

## Migration Plan

1. Extraer el cuerpo actual a `rollback/alter-proc-get-det-asiento-x-cod-rollback.sql`.
2. Aplicar `pendientes/alter-proc-get-det-asiento-x-cod.sql` en DESARROLLO (con ok del
   desarrollador, vía `jkmate-apply`).
3. Alta y link del webservice, edición de FORM_SCRIPTS y compilación.
4. Rollback: aplicar el script de `rollback/` (restaura el SP; el webservice sigue funcionando con
   las 7 columnas) y volver a escribir la versión anterior de FORM_SCRIPTS (el `.js` montado antes del
   cambio, o la versión previa en BD).
