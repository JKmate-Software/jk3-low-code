## Context

`PROC_GET_SALIDAS_FUN_DIA` arma su resultado con dos `SELECT` (uno para `TIPO_SALIDA = 'Traslado'`,
otro para `'Instalacion'`) unidos por `UNION ALL`, y hoy ordena solo `ORDER BY 1 ASC` (columna 1 =
`HORA_SALIDA`, por posición — ver `dependencias/webservices/PROC_GET_SALIDAS_FUN_DIA.md`). El
control `CONTROL_FORM_11258207` pinta el resultado tal cual llega, sin reordenar en JS
(`sfPintarFilas` en `eventos/1125813951-FORM_SCRIPTS.js` itera el dataset en el orden recibido). El
mismo control define el bloque `<style>#salidasFunTV</style>` con un único juego de reglas (sin media
queries) pensado para el monitor horizontal/TV. Ver `proposal.md - Why` para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Definir cómo expresar el nuevo `ORDER BY` (agrupado por `TIPO_SALIDA`, Traslado antes que
  Instalación, luego `HORA_SALIDA`) de forma consistente con el `UNION ALL` existente.
- Definir la estrategia de media query para el layout vertical sin duplicar el bloque `<style>`
  completo ni romper el layout horizontal.

**Non-Goals:**
- No se rediseña el contrato de datos del procedure (mismos parámetros de entrada, mismas columnas
  de salida) ni la lógica de negocio de qué es Traslado vs Instalación.
- No se toca la lógica de pintado en `sfPintarFilas`/`sfArmarFilaVehiculos`/`sfBadgeClase` — ya
  itera el dataset en el orden en que llega, así que ordenar en el SP alcanza.

## Decisions

**Orden en el SP vía `CASE` en el `ORDER BY` de un `SELECT` externo sobre el `UNION ALL` envuelto
como subconsulta.**
El `CASE` devuelve 0 para `'Traslado'` y 1 para `'Instalación'` (cualquier otro valor futuro cae al
final, orden 2, para no alterar sorpresivamente el layout si aparece una tercera categoría) — no un
`ORDER BY` alfabético simple, porque `'Instalación' < 'Traslado'` alfabéticamente es el orden inverso
al pedido.

**Corrección tras el primer intento fallido**: Firebird no permite una expresión (como un `CASE`) en
el `ORDER BY` de una consulta que es directamente un `UNION ALL` — ahí solo se admite posición
ordinal o el alias simple de una columna del primer `SELECT` (confirmado contra la base real:
`CREATE OR ALTER PROCEDURE ... failed. Dynamic SQL Error. SQL error code = -104. Invalid command.
Invalid ORDER BY clause.` al intentar `CASE 2 WHEN 'Traslado' ... END, 1 ASC` — usar un número
posicional dentro del `CASE` tampoco es válido salvo como ítem directo de `ORDER BY`). La solución es
envolver el `UNION ALL` en una subconsulta (`SF`) y aplicar el `CASE` en el `ORDER BY` del `SELECT`
externo, que ya no es un `UNION` directo:
```sql
SELECT SF.HORA_SALIDA, SF.TIPO_SALIDA, SF.NOMBRE_EXTINTO, SF.VEHICULO_EMPLEADO, SF.ORIGEN, SF.DESTINO
FROM (
  SELECT ... 'Traslado' AS TIPO_SALIDA, ... FROM ...
  UNION ALL
  SELECT ... 'Instalación' AS TIPO_SALIDA, ... FROM ...
) SF
ORDER BY
  CASE SF.TIPO_SALIDA
    WHEN 'Traslado' THEN 0
    WHEN 'Instalación' THEN 1
    ELSE 2
  END,
  SF.HORA_SALIDA ASC
```
No cambia ninguna columna de salida ni el `INTO` (sigue bindeando por posición).

Alternativa descartada: agregar una columna auxiliar `ORDEN_TIPO` calculada en cada rama del
`UNION ALL` y ordenar por esa columna nueva — se descarta por agregar una columna de salida que no
aporta valor de negocio (el `Impact` de la propuesta ya deja constancia de que la firma de salida no
cambia) cuando el mismo resultado se logra con `CASE` directo en el `ORDER BY` del `SELECT` externo.

**Media query por `orientation: portrait`, no por `max-width` fijo.**
El monitor vertical es un dispositivo dedicado (pantalla TV), no una ventana de navegador
redimensionable por el usuario final, así que lo que define si hay que aplicar el layout angosto es
la orientación física del panel, no un ancho de breakpoint arbitrario que podría no coincidir con la
resolución real instalada. Se agrega un único bloque `@media (orientation: portrait)` dentro del
mismo `<style>#salidasFunTV</style>` que redefine `--sf-grid-cols` (menos columnas en paralelo o
anchos más angostos), reduce paddings (`.sf-fila`, `.sf-encabezados`, `.sf-footer`) y tipografía
(`.sf-hora`, `.sf-extinto`) — todas las demás reglas (colores, estructura de `.sf-header`, etc.) se
heredan sin cambios porque el media query solo pisa las propiedades necesarias.
Alternativa descartada: duplicar todo el bloque `<style>` en dos variantes (horizontal/vertical)
condicionadas por JS — se descarta porque duplica ~150 líneas de CSS para un cambio que un media
query resuelve en unas pocas reglas, y porque el layout ya es puramente CSS (no depende de JS para
decidir la disposición).

**Corrección tras la verificación manual (task 4.1) — `min-width: 0` en las columnas de
grid/flex.** La primera versión del media query (solo `--sf-grid-cols`, paddings y tipografía de
`.sf-hora`/`.sf-extinto`) pasó el test de Playwright pero en el monitor vertical real las columnas
Vehículo/Empleado y Origen—Destino se pisaban entre sí con datos reales (nombres de empleados,
vehículos y entidades más largos que el texto sintético usado en el primer test). Causa: por
defecto, un hijo de CSS Grid o Flexbox tiene `min-width: auto`, lo que le impide achicarse por
debajo del ancho de su propio contenido — con texto largo, la columna desborda visualmente sobre la
siguiente en vez de achicarse o hacer wrap. El media query ahora también agrega `min-width: 0` a los
hijos directos de `.sf-fila-grid` y de `.sf-vehiculo-par`, reduce un poco más la tipografía de
`.sf-vehiculo`/`.sf-empleado`/`.sf-trayecto`, y agrega `overflow-wrap: break-word` en
`.sf-vehiculo`/`.sf-empleado`/`.sf-origen`/`.sf-destino` para que el texto haga wrap dentro de su
columna en vez de desbordar. El spec de Playwright (`salidasFuneraria.spec.js`) se actualizó con
textos de longitud realista (tomados de un caso real de la instancia) para que este bug quede
cubierto por el test automatizado, no solo por la verificación manual.

## Risks / Trade-offs

- [El `CASE` en `ORDER BY` asume que `TIPO_SALIDA` solo toma los valores `'Traslado'`/`'Instalacion'`
  hoy; si en el futuro se agrega una tercera categoría sin actualizar este `CASE`, esa categoría cae
  al final del listado en vez de tener una posición explícita] → Mitigación: la rama `ELSE 2` ya deja
  ese caso en un lugar predecible (al final) en vez de un comportamiento indefinido; si se agrega una
  categoría nueva con posición propia, actualizar el `CASE` es parte de ese cambio futuro, no de este.
- [Ajustar `--sf-grid-cols`/paddings/tipografía "a ojo" sin conocer la resolución exacta del monitor
  vertical real puede no encajar perfecto en el hardware final] → Mitigación: la tarea de
  implementación valida contra un viewport de referencia (~1080x1920) en DevTools/Playwright antes de
  cerrar, y el criterio de aceptación pide verificación manual contra el monitor real o una captura
  equivalente.
