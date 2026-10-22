## Context

Ver `proposal.md` - Why. Resumen técnico de lo ya relevado en el código del formulario
`100385005-ser_sala`:

- Al reabrir un servicio coordinado, `FORM_ONLOAD.js` termina llamando a `cargarGrid()`
  (`FORM_SCRIPTS.js`), que ejecuta `Get_Detalle_Ser_Sep` y, en su callback de éxito, pinta
  `localidadsala` con `COD_LOCALIDAD_SALA_SEP`/`LOCALIDAD_SALA_SEP` (líneas 141-142) — el valor
  correcto, específico de ese servicio (`SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`, resuelto contra
  `LOCALIDADES` dentro de `PROC_GET_DETALLE_SERV_SEPELIO`).
- Inmediatamente después, dentro del mismo callback (líneas 167-185), si `COD_SALA` no es null, se
  llama de nuevo a `Get_Datos_Sala` y, en SU callback, se repinta `ddlSal` con
  `JKSelectInstances["ddlSal"].selectItem(COD_SALA, NOMBRE)` (línea 177) — el propósito es solo
  mostrar el nombre de la sala ya elegida, nada relacionado a localidad.
- El control `ddlSal` tiene registrado el evento `ONSELECTITEM`
  (`eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js`), que también llama a `Get_Datos_Sala` y, si
  la respuesta trae `COD_LOCALIDAD_SALA`/`LOCALIDAD` (líneas 19-24), pisa `localidadsala` con ese
  valor y lo deshabilita. Ese `COD_LOCALIDAD_SALA`/`LOCALIDAD` **no es la localidad del servicio**:
  sale de `DOMICILIO_COMPLETO_TODOS_PARAM(COD_DOMICILIO)` sobre el domicilio propio de la sala
  (`Get_Datos_Sala.md`), un dato genérico de la sala como recurso físico.
- Ambos webservices (`Get_Detalle_Ser_Sep` y `Get_Datos_Sala`) ya están declarados en
  `dependencias/dependencias.json` — no hace falta linkear nada nuevo.

**Hipótesis de causa raíz** (de las dos planteadas en la tarea, esta es la que el código soporta con
evidencia concreta): el repintado de `ddlSal` en `cargarGrid()` (línea 177) dispara, como efecto
colateral, el evento `ONSELECTITEM` ya registrado para ese control — y ESE evento, al resolver su
propia llamada a `Get_Datos_Sala`, sobrescribe `localidadsala` con la localidad genérica de la sala en
vez de dejar la localidad del servicio que `cargarGrid()` ya había pintado correctamente unas líneas
antes.

**Punto no confirmado por lectura de código** (la librería `cJKSelect`/SelectAJAX que implementa
`JKSelectInstances[...].selectItem()` no es un archivo de evento editable, vive en el framework JK3):
si `.selectItem()` invocado programáticamente dispara efectivamente el handler `ONSELECTITEM`
registrado para ese control, o si el bug tiene otro disparador. `skills/api/api-selectores.md` no lo
aclara. Por eso la Tarea 1 de `tasks.md` es confirmar esto en el navegador antes de tocar el `.js`.

## Goals / Non-Goals

**Goals:**
- Que `localidadsala` conserve la localidad del servicio (`COD_LOCALIDAD_SALA_SEP`) al reabrir un
  servicio coordinado, sin importar qué otros eventos se disparen durante la carga.
- Mantener sin cambios el comportamiento actual para el caso de un servicio nuevo/sin localidad
  propia, donde `Get_Datos_Sala` sigue siendo la fuente legítima para precargar `localidadsala` al
  elegir manualmente una sala.

**Non-Goals:**
- No se toca la lógica de `Get_Datos_Sala` ni `Get_Detalle_Ser_Sep` (los SP ya devuelven los campos
  correctos) — el problema es de orden/condición en el JS cliente, no de datos.
- No se reemplaza ni se refactoriza el componente `cJKSelect`/SelectAJAX en sí.

## Decisions

### Decisión 1: Guardar con un flag "autoconsumible", no con una ventana de tiempo
Para evitar la carrera asincrónica (el `Get_Datos_Sala` disparado por `ONSELECTITEM` puede resolver
en cualquier momento después de que `cargarGrid()` ya terminó su propia función), la protección no se
implementa como "flag activo durante X ms", sino como un flag global simple que:
1. Se pone en `true` justo antes de `JKSelectInstances["ddlSal"].selectItem(...)` en `cargarGrid()`
   (`FORM_SCRIPTS.js`, línea 177).
2. Se lee y se apaga (`= false`) dentro del propio callback de `Get_Datos_Sala` en
   `DDLSAL_ONSELECTITEM.js`, exactamente en el punto donde hoy se sobrescribe `localidadsala`
   (líneas 19-24) — si está en `true`, se omite el `selectItem`/`disabled()` de `localidadsala` (pero
   se deja intacto el resto del handler: `$("#lblCodAge")`/`$("#lblCodArt")`/`txtDir`) y se apaga el
   flag; si está en `false` (selección manual real del usuario), el comportamiento no cambia.

Como el flag se consume exactamente en el punto de uso (no por tiempo transcurrido), es indiferente
cuánto tarde la llamada asíncrona encadenada — no hay ventana que se pueda vencer antes de tiempo.

**Alternativas consideradas:**
- *Setear `$("#localidadsala_JKSEARCH")`/el input oculto directo con jQuery en vez de pasar por
  `.selectItem()` en `cargarGrid()` línea 177*: se descartó por tocar el estado interno de un
  componente cJKSelect (ver memoria de proyecto sobre `cJKSelect` reemplazando el `<select>` nativo
  por `input hidden` + texto) sin pasar por su API pública, con riesgo de dejarlo en un estado
  inconsistente para futuras interacciones del usuario.
- *Remover el llamado a `Get_Datos_Sala` dentro de `cargarGrid()` (líneas 167-185) y resolver el
  nombre de la sala de otra forma*: se descartó porque ese llamado también alimenta
  `$("#lblCodAge")` y `ddlSuc`, usados en otras partes del formulario — quitarlo tiene un radio de
  impacto mayor al de este bug puntual.

### Decisión 2: Nombre del flag
`window.SER_SALA_OMITIR_AUTOCOMPLETAR_LOCALIDAD` — prefijado por formulario (no genérico) para evitar
colisión con otros formularios que puedan compartir `FORM_SCRIPTS.js`/convenciones de nombres
globales del IDE JK3.

## Risks / Trade-offs

- **[Riesgo] La hipótesis de causa raíz no se confirma en el navegador** (el `ONSELECTITEM` de
  `ddlSal` no se dispara realmente desde `.selectItem()`, o el bug tiene otro origen no identificado
  en esta exploración) → Mitigación: Tarea 1 de `tasks.md` es reproducir el bug con la consola del
  navegador abierta y loggear la entrada a `DDLSAL_ONSELECTITEM.js` antes de tocar ningún `.js`; si no
  se confirma, no aplicar el fix de la Decisión 1 y volver a este design.md con lo observado.
- **[Riesgo] Un flag global (`window.*`) puede quedar en `true` si `cargarGrid()` lanza un error antes
  de que el `ONSELECTITEM` encadenado llegue a consumirlo** (por ejemplo, si el usuario interactúa con
  `ddlSal` manualmente en una ventana muy breve entre ambos eventos) → Mitigación: el flag solo
  bloquea una única sobrescritura y no tiene timeout; en el peor caso (colisión de milisegundos) el
  síntoma sería "no se autocompleta la localidad genérica de la sala en una selección manual", un
  caso de borde de impacto bajo y muy acotado en el tiempo, no la pérdida silenciosa de datos actual.

## Migration Plan

No aplica migración de datos (sin cambios de esquema). Despliegue: editar directamente
`eventos/100385005-FORM_SCRIPTS.js` y `eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js` (eventos ya
existentes, no requieren tools MCP de estructura) y correr `compilar_y_previsualizar` antes de dar el
cambio por probado. Rollback: revertir el commit de esos dos archivos — no hay dato persistido a
revertir.
