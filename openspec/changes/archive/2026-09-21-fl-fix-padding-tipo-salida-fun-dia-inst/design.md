## Context

Ver `proposal.md` - Why para el diagnóstico completo. En resumen: `PROC_GET_SALIDAS_FUN_DIA_INST`
arma `TIPO_SALIDA` con un `UNION ALL` entre `'Instalación' AS TIPO_SALIDA` (rama coordinada) y
`'Sin coordinación' AS TIPO_SALIDA` (rama sin coordinación). Firebird tipa los literales de string
como `CHAR` por defecto, y al unificar dos `CHAR` de distinto largo en un `UNION`, adopta el largo del
más largo (16, por `'Sin coordinación'`) para toda la columna -- `'Instalación'` (11 caracteres)
llega con 5 espacios de relleno. Ese padding sobrevive a la asignación final a `:TIPO_SALIDA`
(declarado `VARCHAR(20)` en `RETURNS`), porque los espacios ya son parte del contenido del string, no
un efecto de presentación que se recorte solo por declarar la variable como `VARCHAR`.

## Goals / Non-Goals

**Goals:**
- Que `TIPO_SALIDA` llegue al cliente exactamente como `Instalación` o `Sin coordinación`, sin
  padding, para que el badge (`sfBadgeClase`) y el resaltado/parpadeo de fila próxima a salir en
  `eventos/1125813954-FORM_SCRIPTS.js` funcionen.

**Non-Goals:**
- No se toca `PROC_GET_SALIDAS_FUN_DIA` (SP distinto, de `salidasFuneraria`, ya corregido en el
  change archivado `2026-09-21-fl-fix-parpadeo-tipo-salida-cierre-espacios`) -- el `UNION` con
  padding es puntual de este procedure.
- No se agrega trim/normalización en el front-end (`eventos/1125813954-FORM_SCRIPTS.js`) como
  workaround -- se corrige la causa raíz en el SP.

## Decisions

**Castear explícitamente los dos literales a `VARCHAR(20)` en el SELECT, en vez de confiar en el
tipo declarado en `RETURNS`.**

```sql
CAST('Instalación' AS VARCHAR(20)) AS TIPO_SALIDA,
...
CAST('Sin coordinación' AS VARCHAR(20)) AS TIPO_SALIDA,
```

`VARCHAR(20)` porque es el tipo ya declarado en `RETURNS` para esta columna, y `firebird-conventions`
confirma que el tipo preferido para texto corto en este ecosistema es siempre `VARCHAR(n)`, nunca
`CHAR` fijo. Castear en las dos ramas (no solo en la más corta) porque lo que determina el tipo final
de una columna de `UNION` es el tipo declarado de *cada* rama -- alcanza con que una sola rama quede
como `CHAR` para que Firebird vuelva a inferir el ancho fijo a partir de ella.

**Alternativa descartada: `TRIM()` en el JS del front-end.** Serviría como parche puntual
(`tipoSalida.trim() === "Instalación"`), pero no ataca la causa raíz -- cualquier otro consumidor
futuro de este mismo SP (browser, reporte, otro formulario) heredaría el mismo padding y el mismo
tipo de bug, con el mismo síntoma silencioso (visualmente indistinguible porque HTML colapsa
espacios). Corregir el tipo en el SP es la única solución que previene la clase completa de bug para
cualquier consumidor presente o futuro.

## Risks / Trade-offs

- [El cast podría no alcanzar si Firebird igual decide un `CHAR` fijo por alguna otra razón interna
  del optimizador] → Mitigación: el script de `db-scripts/salidasFunerariaInstalacion/pendientes/`
  incluye una verificación post-aplicación con `CHAR_LENGTH(TIPO_SALIDA)` (debe dar 11 y 16
  respectivamente, sin espacios) antes de mover el script a `aplicados/`.
- [Bajo impacto en consumidores]: según `JKMT_DONDE_SE_USA`, el único consumidor real es
  `abm/salidasFunerariaInstalacion` (`FORM_SCRIPTS`), que ya espera el valor sin padding -- no hay
  riesgo de romper otro consumidor con este cambio (ver `proposal.md` - Impact).
