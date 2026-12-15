## Context

Ver `proposal.md` - Why para el detalle de las 3 causas confirmadas. Puntos relevantes para el
diseño que no están en la spec:

- `PROC_INSERT_DOMICILIO_WEB` y `PROC_MODIF_DOMICILIO_WEB` son compartidos por 16 formularios además
  de `abm/frame_domicilios` (ver `proposal.md` - Impact, sección `JKMT_DONDE_SE_USA`). Ninguno de
  esos consumidores tiene lógica propia sobre la rama `ELSE`; todos reciben `DIRECCION` tal como la
  arma el SP.
- El guard `FDomicilio_contadorCargaDomicilio` es una variable global de módulo (no de instancia por
  registro), arranca en 10 y se decrementa en cada llamada a `FDOMICILIO_armardireccion` durante la
  carga. Nunca se resetea al invocar `cargarDomicilioExistente` para un nuevo registro.
- El hallazgo de `OBSERVACIONES` con copia manual de la dirección es un problema de dato, no de
  código - no corregible por una regla determinística sin criterio de negocio (¿cuándo `OBSERVACIONES`
  es "copia de la dirección" vs. una observación real que empieza igual?).

## Goals / Non-Goals

**Goals:**
- Corregir los 3 bugs de código confirmados sin tocar las demás ramas de país del frame.
- Que el fix de los SPs compartidos no cambie el comportamiento para ningún consumidor existente
  cuando la calle resuelta no está vacía (ese es el caso de uso normal de todos los demás
  formularios).

**Non-Goals:**
- Unificar el armado de dirección entre ramas de país (Colombia, México, Ecuador, Chile, Paraguay) -
  fuera de alcance, ver `proposal.md`.
- Resolver la inconsistencia de detección de `PRJ_ARGENTINA` entre `InicializarFrameDomicilios` y
  `cargarDomicilioExistente` (hallazgo colateral, no bloqueante).
- Automatizar la detección de `OBSERVACIONES` duplicada para todos los clientes - se decide y, si
  corresponde, se ejecuta como limpieza puntual sobre los registros ya identificados.

## Decisions

**1. Fallback de calle vía `NOMBRE_CALLE`, sin tocar el webservice.**
`Get_Domicilio_Completo` (`PROC_GET_DOMICILIO_COMP_WEB`) ya devuelve `NOMBRE_CALLE` resuelto - el fix
es puramente de lectura en `cargarDomicilioExistente` (`resultados[0].CALLE || resultados[0].NOMBRE_CALLE`
o equivalente). Alternativa descartada: resolver `NOMBRE_CALLE` en el SP y sobrescribir `CALLE`
directamente - se descarta porque cambiaría el contrato de datos existente (arriesga otros
consumidores del mismo webservice) para resolver un problema que es solo de visualización en este
frame.

**2. Duplicado de pantalla: eliminar la reconcatenación, no reescribir el armado completo.**
En la rama `else` de `FDOMICILIO_armardireccion`, dejar de partir de
`FDomicilio_txtdireccionAux` (que ya trae la dirección completa persistida) para reconstruirla.
Alternativa descartada: reescribir `FDOMICILIO_armardireccion` para que arme la dirección desde cero
en todos los casos (calle + altura + barrio + localidad + provincia, ignorando `txtdireccionAux`) -
se descarta porque cambiaría el comportamiento incluso cuando no hay bug (edición manual del campo
Direccion por el usuario se perdería), ampliando el alcance más allá de lo reportado.

**3. Guard de carga: resetear el contador al iniciar `cargarDomicilioExistente`, no eliminar el guard.**
El guard sigue siendo necesario (evita que el armado de dirección corra mientras se están poblando
los campos del formulario), pero debe resetearse a su valor inicial al arrancar la carga de cada
registro, no heredar el remanente de la carga anterior.

**4. SPs compartidos: modificar en el mismo change, no clonar en un SP nuevo.**
Se corrige la rama `ELSE` de `PROC_INSERT_DOMICILIO_WEB`/`PROC_MODIF_DOMICILIO_WEB` directamente en
vez de crear una variante nueva solo para `abm/frame_domicilios`. Justificación: el bug (falta de
localidad cuando la calle queda vacía) es genérico a cualquier consumidor, no específico de este
frame - los 16 formularios listados en `Impact` se benefician del mismo fix, y ninguno depende del
comportamiento roto actual (no hay evidencia de que algún consumidor lea `DIRECCION` esperando que
la localidad falte). Riesgo clasificado MEDIO en `Impact` porque no cambia firma ni campos de salida,
solo lógica interna de una rama.

**5. Limpieza de `OBSERVACIONES` duplicada: fuera de esta propuesta, requiere decisión de negocio.**
No se incluye una tarea de limpieza automática. Si el desarrollador decide limpiar los 3 registros
puntuales identificados (`COD_DOMICILIO` 33413, 33431, 33432) u otros que aparezcan, corresponde un
script en `db-scripts/frame_domicilios/pendientes/` con confirmación explícita antes de aplicar - no
se agrega como tarea de este change para no bloquear el fix de código con una decisión de dato.

## Risks / Trade-offs

- [Cambiar la rama `ELSE` de dos SPs compartidos por 16 formularios podría alterar sutilmente el
  formato de `DIRECCION` para consumidores que hoy dependen (sin documentarlo) del formato actual
  incompleto] → Mitigación: el cambio solo agrega texto (barrio/localidad/provincia) al final de la
  cadena existente, replicando la lógica ya probada de la rama hermana (`IF :CALLE <> ''`); no
  quita ni reordena nada de lo que ya se concatena hoy. Verificar manualmente al menos un alta/
  modificación en `abm/proveedores` y `abm/actualizacion_clientes_publicos` (los dos consumidores
  con lógica propia en `FORM_SCRIPTS`/`FORM_ONBEFOREUPDATERECORD` sobre estos SPs) antes de dar la
  tarea por cerrada.
- [El guard de carga reseteado incorrectamente podría, en el peor caso, dejar de proteger durante una
  carga puntual si el reset se ubica en el punto equivocado del flujo] → Mitigación: resetear al
  inicio exacto de `cargarDomicilioExistente`, antes de poblar cualquier campo que dispare
  `FDOMICILIO_armardireccion`.
- [`JKMT_DONDE_SE_USA` es búsqueda de texto, no dependencia estructural - puede haber consumidores no
  detectados si invocan el SP con un alias o desde una función no indexada] → Mitigación: ninguna
  automática; queda como limitación conocida, coherente con el criterio del repo de tratar el
  resultado como evidencia fuerte, no verdad absoluta.
- [Descubierto durante la implementación: en la instancia DESARROLLO, `TABLA_PRECOMPILADORES` tenía
  `PRJ_PARAGUAY` y `PRJ_CHILE` activos junto con `PRJ_ARGENTINA`, y `PROC_EXISTE_PRECOMPILADOR` no
  filtra por empresa/sesión - el `if/else if` de `cargarDomicilioExistente` (Causa 1) y de
  `FDOMICILIO_armardireccion` (Causa 2) chequeaba esos precompiladores antes que la rama
  Argentina/Arevalo, así que siempre ganaban, dejando ambas causas inalcanzables por UI] →
  Mitigación: el desarrollador quitó `PRJ_PARAGUAY` y `PRJ_CHILE` de `TABLA_PRECOMPILADORES` en
  DESARROLLO (solo queda `PRJ_ARGENTINA`), lo que desbloqueó ambas causas - verificadas por
  Playwright sin necesidad de guardar ningún dato (Causa 2 es puramente de pantalla: confirmado
  leyendo `grabarDomicilioExistente` que `FDomicilio_txtdireccion` nunca viaja al webservice). La
  Causa 3 (backend) no depende de ningún precompilador y se validó directamente a nivel SP con 3
  casos reales. Efecto colateral de esta mitigación: ya no queda ningún precompilador de país
  distinto de Argentina activo en la instancia, así que verificar regresión en las demás ramas
  (Colombia/México/Ecuador/Chile/Paraguay, task 7.1) requiere reactivar el que corresponda puntualmente
  - ver `tasks.md` sección 7.

## Migration Plan

No aplica migración de datos como parte de este change (ver Decisión 5). El script SQL de los SPs se
escribe en `db-scripts/frame_domicilios/pendientes/` y se aplica solo con confirmación explícita del
desarrollador, según el protocolo del repo - sin rollback especial más allá de restaurar la versión
anterior del SP si hiciera falta.
