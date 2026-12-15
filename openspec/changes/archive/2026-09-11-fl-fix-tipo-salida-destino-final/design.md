## Context

Ver `proposal.md` -- Why/What Changes para la motivación. Puntos técnicos relevados:

- `PROC_GET_SALIDAS_FUN_DIA` arma `TIPO_SALIDA` en un `UNION ALL` de dos branches: uno para salidas
  retiradas desde sala (branch afectado por este change) y otro para retiros de instalación (se
  elimina de este SP -- pasa a la pantalla nueva del punto 6, fuera de este change).
- `ENTIDADES.ES_ENT_DESTINO_FINAL SMALLINT` existe en el esquema pero **no se usa en este change** --
  el branch de sala no lleva ninguna condición nueva sobre el destino, se mantiene igual que hoy. Ese
  flag queda reservado para el día que el negocio necesite distinguir un destino final real de un
  destino intermedio dentro de ese mismo branch (no es este caso: hoy ese branch entero pasa a
  llamarse "Cierre" sin condición adicional).
- `SERVICIO_SEPELIO.FECHA DATE` es la fecha del servicio en sí (no la fecha de alta/registro) -- es la
  columna a usar para decidir si un servicio sin coordinar es "de hoy o futuro".
- `SERVICIO_SEPELIO.COD_SALA` / `COD_ENTIDAD_DESTINO` son las dos coordinaciones a chequear para
  "Sin coordinación": deben faltar **ambas** -- si falta una sola, el servicio ya se muestra hoy con
  normalidad (confirmado con el desarrollador) y no entra en esta categoría nueva.
- El bloque `<style>` del dashboard vive embebido en el control `CONTROL_FORM_11258207` (HTMLBOX), no
  en `form.html` directo -- cualquier CSS nuevo (el `@keyframes` del parpadeo) se agrega ahí vía
  `modificar_control`.
- El único consumidor del SP es el propio formulario `abm/salidasFuneraria` (relevado con
  `JKMT_DONDE_SE_USA` en la revisión anterior de este change).

## Goals / Non-Goals

**Goals:**
- `PROC_GET_SALIDAS_FUN_DIA` deja de traer el branch de Instalación -- devuelve solo salidas
  retiradas desde sala (sin cambiar su `WHERE` actual) más un branch nuevo de "Sin coordinación".
- El literal de TIPO_SALIDA para salidas retiradas desde sala pasa a ser `'Cierre'`.
- Servicios de hoy/futuros (`FECHA >= CURRENT_DATE`) sin `COD_SALA` **ni** `COD_ENTIDAD_DESTINO`
  aparecen al final del listado como `'Sin coordinación'`, sin importar qué día se esté consultando.
- Las filas de tipo `Cierre` cuyo `HORA_SALIDA` esté a 30 minutos o menos (y no haya pasado ya) se
  resaltan con un parpadeo rojo sutil.
- El dashboard permite navegar a otros días (no solo "hoy"), reutilizando el parámetro `PFECHA` que
  el SP ya acepta.

**Non-Goals:**
- No se introduce ninguna condición sobre `ENTIDADES.ES_ENT_DESTINO_FINAL` en el branch de sala --
  ese flag sigue reservado para una categorización futura más fina, no para este change.
- No se construye acá la pantalla de instalación/desinstalación (punto 6 del pedido del cliente) --
  es un change nuevo y separado.
- No se resuelve ninguna categorización de Cremación/Inhumación (ya excluidas por
  `SE.COD_CREMACION IS NULL AND SE.COD_INHUMACION IS NULL`).
- El branch "Sin coordinación" no intenta mostrar `HORA_SALIDA` real (no existe todavía) ni aplica
  parpadeo -- el resaltado es exclusivo de filas `Cierre` con hora concreta.
- La navegación de fecha no persiste una preferencia de usuario ni cambia el intervalo de
  auto-refresh (`SF_INTERVALO_MS`, 5 min) -- solo cambia qué `PFECHA` se consulta.

## Decisions

### Eliminar el branch de Instalación del SP
Se quita por completo la segunda mitad del `UNION ALL` (la que arma `'Instalación' AS TIPO_SALIDA`)
y su `WHERE`. El SP pasa a tener un solo branch "coordinado" (sala) más el branch nuevo de "Sin
coordinación".

Alternativa descartada: mantener el branch de Instalación pero filtrarlo para que nunca devuelva
filas. Se descarta por prolijidad -- no tiene sentido dejar código muerto en el SP cuando la pantalla
de instalación/desinstalación va a vivir en su propio SP nuevo (change separado, punto 6).

### Renombrar el literal a 'Cierre' (no 'Destino Final')
Reemplaza directamente `'Traslado' AS TIPO_SALIDA` por `'Cierre' AS TIPO_SALIDA` en el branch de
sala, sin ninguna condición nueva -- mismo criterio que la revisión anterior de este change, solo
cambia el texto final (`'Cierre'` en vez de `'Destino Final'`).

### Branch nuevo "Sin coordinación"
```sql
SELECT
  CAST(S.FECHA AS TIMESTAMP) AS HORA_SALIDA,
  'Sin coordinación' AS TIPO_SALIDA,
  EXX.APELLIDO_NOMBRE AS NOMBRE_EXTINTO,
  CAST(NULL AS VARCHAR(1000)) AS VEHICULO_EMPLEADO,
  CAST(NULL AS VARCHAR(200)) AS ORIGEN,
  CAST(NULL AS VARCHAR(200)) AS DESTINO
FROM SERVICIO_SEPELIO S
LEFT JOIN SERVICIOS_SEPELIOS_EXTINTOS SE ON SE.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
LEFT JOIN EXTINTOS EXX ON EXX.COD_EXTINTO = SE.COD_EXTINTO
WHERE
  SE.COD_CREMACION IS NULL
  AND SE.COD_INHUMACION IS NULL
  AND S.FECHA >= CURRENT_DATE
  AND S.COD_SALA IS NULL
  AND S.COD_ENTIDAD_DESTINO IS NULL
```
Nota deliberada: el filtro de fecha usa `CURRENT_DATE` real, **no** `:PFECHA` -- esta categoría es una
lista de pendientes operativos, no algo atado al día que se esté navegando. Si el desarrollador
prefiere que solo aparezca cuando se está mirando "hoy" (no al navegar a otro día), avisar antes de
aplicar -- es una decisión de negocio, no técnica.

### `ORDER BY` a dos grupos
```sql
CASE SF.TIPO_SALIDA
  WHEN 'Cierre' THEN 0
  ELSE 1
END,
SF.HORA_SALIDA ASC
```

### Navegación de fecha: control nuevo + `PFECHA` real
Se agrega un control de navegación (día anterior / día siguiente, con texto de la fecha mostrada) al
dashboard. `sfCargarSalidas` deja de llamar `WebserviceJKMT.Ejecutar("PROC_GET_SALIDAS_FUN_DIA", {})`
sin parámetros y pasa a enviar `{ PFECHA: <fecha navegada> }`. El auto-refresh cada 5 minutos
(`SF_INTERVALO_MS`) sigue recargando la misma fecha navegada, no vuelve a "hoy" solo.

### Parpadeo: `@keyframes` en el control existente + timer en JS
El `@keyframes` (rojo sutil, ej. animar `box-shadow`/`background-color` de la fila, no el badge) se
agrega al `<style>` que ya vive en `CONTROL_FORM_11258207` (`modificar_control`). En JS, un
`setInterval` corto (30-60s) recorre las filas ya pintadas y aplica/quita una clase
`sf-fila--proxima` según si `HORA_SALIDA - ahora` está entre 0 y 30 minutos -- sin volver a pedir
datos al servidor (separado del `setInterval` de `sfCargarSalidas`, que sigue en 5 min).

### Badge visual: sin cambios de clase
`sfBadgeClase` sigue sin distinguir `'Cierre'` explícitamente -- cae en el mismo fallback
`sf-badge--traslado` que ya cubría `'Traslado'` y luego `'Destino Final'`. Se agrega sí un nuevo caso
para `'Sin coordinación'` (clase propia, ej. `sf-badge--sin-coordinacion`, para diferenciarla
visualmente del resto).

## Risks / Trade-offs

- [Riesgo] Al dejar de devolver instalación, cualquier consumidor no relevado de
  `PROC_GET_SALIDAS_FUN_DIA` que dependiera de ese branch se rompe silenciosamente. → Mitigado por el
  relevamiento ya hecho (un solo consumidor), pero vale re-confirmar antes de aplicar dado que ahora
  el cambio es de comportamiento, no solo de texto.
- [Riesgo] Atar "Sin coordinación" a `CURRENT_DATE` real (no a `:PFECHA`) puede sorprender si alguien
  espera que la navegación de fecha también filtre esa categoría. → Documentado como decisión
  explícita arriba; confirmar con el desarrollador antes de aplicar.
- [Riesgo/Non-Goal] El rename de `'Traslado'`/`'Destino Final'` a `'Cierre'` es la segunda vez que
  cambia el literal en este mismo change -- deja rastro de "iteración" en el historial de OpenSpec,
  pero es preferible a mezclarlo con un change nuevo dado que nada de esto se implementó todavía
  (`tasks.md` sigue en 0/6).
