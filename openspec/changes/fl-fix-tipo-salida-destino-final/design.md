## Context

Ver `proposal.md` - Why/What Changes para la motivación. Puntos técnicos ya relevados:

- `PROC_GET_SALIDAS_FUN_DIA` arma `TIPO_SALIDA` en un `UNION ALL` de dos branches: uno para
  salidas retiradas desde sala (hoy siempre `'Traslado'`) y otro para retiros de instalación (hoy
  siempre `'Instalación'`, sin cambios en este change).
- `ENTIDADES.ES_ENT_DESTINO_FINAL SMALLINT` ya existe en el esquema y sería el flag a usar el día
  que se implemente la categorización real (traslado intermedio vs. destino final de verdad) --
  no se usa en este change, que solo renombra el literal existente.
- El único consumidor del SP es el propio formulario `abm/salidasFuneraria`
  (`JKMT_DONDE_SE_USA` no encontró otros formularios/webservices/reportes dependientes).

## Goals / Non-Goals

**Goals:**
- Que el branch de salidas retiradas desde sala del SP devuelva `TIPO_SALIDA = 'Destino Final'`
  en vez de `'Traslado'`, sin cambiar la firma de entrada/salida del SP.

**Non-Goals:**
- No se implementa todavía ninguna distinción real entre un destino intermedio y un destino final
  propiamente dicho -- eso queda pospuesto para una categorización futura (potencialmente basada
  en `ENTIDADES.ES_ENT_DESTINO_FINAL`), cuando exista más de un tipo de traslado a discriminar
  dentro de este mismo branch.
- No se toca el branch de "Instalación" del SP.
- No se agrega ninguna columna nueva al resultado del SP ni ningún parámetro nuevo.
- No se modifica `eventos/1125813951-FORM_SCRIPTS.js` ni ningún control del formulario -- el badge
  ya muestra el texto de forma dinámica y su clase CSS por defecto sigue aplicando sin cambios.
- No se resuelve acá ninguna categorización de Cremación/Inhumación (esas salidas ya están
  excluidas de este SP por `WHERE SE.COD_CREMACION IS NULL AND SE.COD_INHUMACION IS NULL` en el
  branch afectado).

## Decisions

### Renombrar el literal de 'Traslado' a 'Destino Final'
Reemplazar directamente `'Traslado' AS TIPO_SALIDA` por `'Destino Final' AS TIPO_SALIDA` en el
branch de salidas retiradas desde sala, sin ninguna condición ni subselect nuevo -- todas las filas
de ese branch siguen etiquetándose igual entre sí, solo cambia el texto.

Alternativa descartada: agregar ya en este change la condición contra
`ENTIDADES.ES_ENT_DESTINO_FINAL` para distinguir traslado intermedio de destino final real (lo que
proponía una versión anterior de este mismo change). Se descarta por pedido explícito del
desarrollador -- el negocio hoy solo tiene dos categorías de salida (retiro desde sala e
instalación) y no necesita todavía esa distinción más fina; queda documentada acá como el camino a
seguir el día que sí se necesite.

### Actualizar el `ORDER BY` con el nuevo literal
El `ORDER BY` actual agrupa por `CASE SF.TIPO_SALIDA WHEN 'Traslado' THEN 0 WHEN 'Instalación'
THEN 1 ELSE 2 END`. Como `'Traslado'` deja de existir como valor posible del SP, el `CASE` debe
comparar contra el nuevo literal para preservar el mismo criterio de agrupamiento (retiro desde
sala antes que instalación):

```sql
CASE SF.TIPO_SALIDA
  WHEN 'Destino Final' THEN 0
  WHEN 'Instalación' THEN 1
  ELSE 2
END
```

### Badge visual: sin cambios
No se modifica `sfBadgeClase` ni el CSS del control `CONTROL_FORM_11258207`. El fallback existente
(`return "sf-badge--traslado";`, para cualquier `TIPO_SALIDA` no reconocido explícitamente) ya
cubre el nuevo texto `"Destino Final"` con el mismo estilo visual que tenía `"Traslado"` hasta
ahora -- el nombre interno de la clase CSS no necesita coincidir con el texto que se muestra.

Alternativa descartada: renombrar también la clase CSS/función a `sf-badge--destino-final` por
prolijidad. Se descarta por ahora para no tocar código (evento + control del formulario) que no
requiere ningún cambio funcional -- si en el futuro se agrega una categoría con estilo visual
propio, es el momento de hacer ese rename.

## Risks / Trade-offs

- [Riesgo] Este rename dejará una futura categorización real (traslado intermedio vs. destino
  final) con más terreno que cubrir -- va a tener que introducir una tercera etiqueta o volver a
  tocar este mismo literal. → Sin acción necesaria ahora; documentado como Non-Goal explícito para
  que quede claro que es un trabajo futuro, no un olvido de este change.
