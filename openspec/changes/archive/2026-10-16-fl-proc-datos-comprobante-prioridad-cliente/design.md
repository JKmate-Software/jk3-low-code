## Context

`PROC_DATOS_COMPROBANTE_JK3` arma hoy el bloque de datos de facturación (`CLIENTE`, `CUIT_CLIENTE`,
`NRO_DOCUMENTO`, `DIRECCION_CLIENTE`, `LOCALIDAD_CLIENTE`, `TELEFONO_CLIENTE`) siempre desde
`CLIENTES` vía `COD_CLIENTE` (ver proposal.md - Why). La tabla `COMPROBANTES` tiene columnas
propias de facturación (`CLIENTE`, `CUIT`, `CUIT2`, `DNI`, `NRO_DOCUMENTO`, `DIRECCION`,
`LOCALIDAD`, `EMAIL`, `TELEFONO`, `PROVINCIA`, `CALLE`, `BARRIO`, `CODIGO_POSTAL`,
`COD_LOCALIDAD`, `COMP_PISO_DEPARTAMENTO`) que hoy no se leen en ningún punto del procedure.

## Goals / Non-Goals

**Goals:**
- Elegir un único campo "ancla" de `COMPROBANTES` que determine si el comprobante tiene sus
  propios datos de facturación cargados.
- Mantener la firma pública del procedure (parámetros de entrada, columnas de salida) idéntica.

**Non-Goals:**
- No se normaliza ni se migra el dato histórico de `COMPROBANTES` (si hoy algún comprobante viejo
  tiene cargado parcialmente algún campo de facturación sin el campo ancla, sigue resolviendo por
  cliente, igual que hoy).
- No se toca el resto del procedure (detalle de artículos, montos, CAE, talonario,
  empresa/sucursal).
- No se crea ningún SP nuevo ni se cambia el naming de `PROC_DATOS_COMPROBANTE_JK3` (es un
  procedure ya existente, fuera del alcance de este change renombrarlo al prefijo `PROC_GET_`).

## Decisions

### Campo ancla para decidir el origen de los datos de facturación

**Decisión:** usar `COMPROBANTES.CLIENTE` (el nombre/razón social propio del comprobante) como
campo ancla: si `COMPROBANTES.CLIENTE IS NOT NULL` (tras `TRIM`, no vacío), el bloque completo de
datos de facturación sale de `COMPROBANTES`; si no, sale de `CLIENTES` como hoy.

**Alternativas consideradas:**
- Usar `COMPROBANTES.NRO_DOCUMENTO` o `COMPROBANTES.CUIT` como ancla: descartado porque un
  comprobante puede tener cargado el nombre pero no el documento/CUIT (ej. consumidor final sin
  CUIT), y en ese caso igual se lo quiere facturar con SUS datos, no los del cliente genérico.
- Usar una combinación de varios campos (`CLIENTE` o `NRO_DOCUMENTO` o `DIRECCION`, cualquiera no
  nulo): descartado por ambigüedad — distintos comprobantes podrían "activar" el bloque propio por
  campos distintos, dificultando razonar sobre el comportamiento y complicando las pruebas.
- Agregar una columna booleana explícita (`USA_DATOS_PROPIOS`) a `COMPROBANTES`: descartado por
  alcance — implica una migración de datos y no es parte de lo pedido en la tarea (fuera de
  alcance en proposal.md); se puede reconsiderar a futuro si el campo ancla por nombre resulta
  insuficiente en la práctica.

### Dónde se resuelve la prioridad dentro del procedure

**Decisión:** resolver la prioridad en el mismo bloque donde hoy se arma `CLIENTE`/`CUIT_CLIENTE`/
etc. (justo después de leer `COMPROBANTES` y antes de la consulta a `CLIENTES`), con un `IF` sobre
el campo ancla que, en la rama "datos propios", asigna directamente las variables de salida desde
los campos ya leídos de `COMPROBANTES` y evita la consulta a `CLIENTES`/
`DOMICILIO_COMPLETO_TODOS_PARAM` para ese comprobante.

**Alternativa considerada:** ejecutar siempre ambas consultas (cliente y comprobante) y resolver
la prioridad al final con `COALESCE` campo por campo: descartado porque viola el requirement de
"nunca combinar campos de ambas fuentes" (un `COALESCE` por campo individual mezclaría fuentes si
un campo del comprobante viniera vacío y otro cargado).

### Fallback de composición para `DIRECCION_CLIENTE` cuando `COMPROBANTES.DIRECCION` viene vacío

**Decisión (revisada durante implementación, confirmada con el desarrollador):** en la rama de
datos propios, si `COMPROBANTES.DIRECCION` es `NULL` o vacío tras `TRIM`, no dejar
`DIRECCION_CLIENTE` vacío — componerlo igual que lo hace el fallback existente del lado
`CLIENTES` (bloque `DOMICILIOS`/`BARRIOS`/`LOCALIDADES`/`PROVINCIAS`), pero con las columnas
propias ya disponibles en `COMPROBANTES`: `CALLE || ' ' || COMP_PISO_DEPARTAMENTO || ' - ' ||
BARRIO || ' - ' || LOCALIDAD || ' - ' || PROVINCIA` (cada segmento con `COALESCE` a `''` para no
imprimir literales `NULL`/separadores huérfanos, igual criterio que el fallback de `CLIENTES`).
`LOCALIDAD_CLIENTE` no necesita el mismo fallback: en los casos reales relevados
(`COD_TALONARIO=54, NRO_COMPROBANTE='M-0012-00411740'` y `'M-0012-00411764'`), `COMPROBANTES.
LOCALIDAD` seguía cargado aunque `DIRECCION` estuviera vacío.

**Motivo:** se detectó durante la verificación manual (tasks.md - sección 5) que existen
comprobantes reales con `CLIENTE` propio cargado pero `DIRECCION=''`, mientras `BARRIO`/
`LOCALIDAD`/`PROVINCIA` sí tienen datos (ej. los dos comprobantes citados arriba). Sin este
fallback, el fix dejaría `DIRECCION_CLIENTE` vacío en esos casos — exactamente el tipo de pérdida
de datos que este change busca evitar.

## Risks / Trade-offs

- [Un comprobante viejo con datos de facturación propios cargados "a medias" antes de este fix
  (por ejemplo, con `DIRECCION` cargada pero `CLIENTE` vacío) iba a resolver por cliente, igual que
  hoy, en vez de usar esa dirección cargada] → Es el comportamiento esperado según el requirement
  "nunca combinar fuentes": no se interpreta como regresión, pero conviene mencionarlo al
  desarrollador/QA al validar con datos reales de producción.
- [`getDatosComprobantesJK3` y `cuponesPlenitud` no están montados en esta instancia, no se pudo
  confirmar por lectura directa de su JS que ambos consuman estos campos por nombre sin asumir
  "siempre viene de cliente"] → Mitigar en tasks.md con una verificación explícita durante la
  implementación (abrir ambos objetos en el IDE JK3 antes de dar el cambio por probado).

## Open Questions

- Carpeta `db-scripts/` destino del script: no hay formulario dueño de este procedure en esta
  instancia (ver proposal.md - Impact). Se deja como pregunta directa al desarrollador antes de
  escribir el script (ver tasks.md) — no bloquea la especificación ni el diseño, solo la ubicación
  del archivo `.sql`.
