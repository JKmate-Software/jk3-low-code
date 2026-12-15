---
name: jkmate-document-form-ayuda
description: Mantiene dos artículos de HelpDesk por formulario Low-Code de JK3 (codProceso-nombre) igual que `jkmate-document-form`, pero partiendo como fuente principal de la ayuda asistida ya cargada en la tabla AYUDAS_ASISTIDAS_JK3 para ese proceso, en vez de un change de OpenSpec o una reconstrucción desde el estado actual. Guía de usuario/cliente (P_AUDIENCIA=0, ocho secciones fijas) y guía técnica/dev (P_AUDIENCIA=1, solo reglas de negocio y variantes de precompiladores). Publica ambas vía `importar_articulo_helpdesk` del MCP de documentación conectado, siempre en Borrador y con confirmación explícita antes de escribir. Usar cuando el desarrollador quiere documentar en el HelpDesk un lote de formularios apoyándose en las ayudas asistidas ya existentes en la base ("documentá estos formularios a partir de la ayuda asistida", "recorré esta lista de formularios y armá la guía de cada uno usando lo que ya está en AYUDAS_ASISTIDAS_JK3"), no cuando la fuente es un change de OpenSpec recién archivado (para eso, `jkmate-document-form`).
---

Esta skill es una variante de `jkmate-document-form` (ver `workspace/skill.md` como referencia de diseño
original) que cambia únicamente la **fuente de contenido**: en vez de un change de OpenSpec archivado o
una reconstrucción del estado actual del formulario, la fuente principal es el texto que ya existe en
`AYUDAS_ASISTIDAS_JK3` para ese proceso -- la ayuda asistida que el propio JK3 muestra dentro del
formulario. Todo lo demás (los dos documentos, sus formatos fijos, el mecanismo de publicación, las
confirmaciones explícitas) se mantiene igual a propósito, para que ambas skills produzcan artículos
consistentes entre sí.

## 1. Entrada: un formulario o una lista de formularios

El desarrollador da uno o más formularios por nombre de carpeta (`<codProceso>-<nombre>`) o por nombre
suelto. Si viene una lista, procesalos **uno por uno, secuencialmente** -- nunca en paralelo -- porque
cada documento de cada formulario tiene su propio checkpoint de confirmación (paso 7) antes de escribir.
Terminá de confirmar (o descartar) ambos documentos de un formulario antes de pasar al siguiente; no
acumules confirmaciones para pedirlas todas juntas al final.

## 2. Resolver el código de proceso

Cada carpeta en `JK3-ADA/Forms/<código>-<nombre>/` está prefijada por su `COD_PROCESO_SISTEMA_INICIO`.
Si el desarrollador ya te lo dio como parte del nombre de carpeta, usalo directo. Si solo dio un nombre
suelto, buscá la carpeta correspondiente bajo `JK3-ADA/Forms/` para extraer el código (no lo inventes ni
lo adivines por similitud de nombre).

## 3. Traer la ayuda asistida de ese proceso: cabecera + detalle paso a paso

`AYUDAS_ASISTIDAS_JK3` (la cabecera) y `DET_AYUDAS_ASISTIDAS_JK3` (el detalle) están **versionadas**:
`COD_AYUDA_ASISTIDA_JK3` (cabecera) y `COD_DET_AYUDA_ASISTIDA_JK3` (detalle) son el código **estable de
linaje** (constante entre ediciones), mientras que `COD_AYUDA_ASISTIDA_JK3_COD` /
`COD_DET_AYUDA_ASISTIDA_JK3_COD` son el código **físico por versión** (cambia en cada edición, junto con
`COD_MODIFICACION`). Consultar la tabla cruda sin resolver esto trae versiones viejas/duplicadas
mezcladas con la vigente (visto en vivo: un proceso con 3 ediciones de su cabecera, una de ellas con
texto corrupto "???????" que ya había sido corregido en la versión siguiente) -- por eso el paso 3 nunca
arma esa resolución de versión a mano, siempre usa el procedure que ya la resuelve:

Todas las consultas de este paso y del paso 7 van por `firebird-desarrollo` según
`.claude/skills/_shared/firebird-mcp.md`.

1. **Descubrir qué linaje(s) de ayuda asistida existen para el proceso** (`firebird-desarrollo`,
   trae únicamente el código de linaje, sin contenido -- el contenido correcto se trae en el paso
   siguiente):

   ```sql
   SELECT DISTINCT COD_AYUDA_ASISTIDA_JK3
   FROM AYUDAS_ASISTIDAS_JK3
   WHERE COD_PROCESO_SISTEMA_INICIO = <código>
   ```

   - Si no hay ninguna fila: decíselo explícito al desarrollador antes de seguir con ese formulario -- no
     reconstruyas el contenido desde otra fuente por tu cuenta ni lo saltees en silencio. Preguntale si
     preferís pasar a modo `jkmate-document-form` (estado actual) para ese formulario puntual, o
     directamente omitirlo de este lote.
   - Si aparece más de un `COD_AYUDA_ASISTIDA_JK3` distinto para el mismo proceso (dos linajes
     independientes, no dos versiones del mismo), mostráselos al desarrollador y confirmá cuál -- o si
     son todos -- usar como fuente.

2. **Traer cabecera + detalle ya resueltos a su última versión activa**, con el procedure seleccionable
   `PROC_GET_AYUDA_ASISTIDA`, uno por cada `COD_AYUDA_ASISTIDA_JK3` encontrado arriba -- **esta es la
   fuente rica y principal**, no un complemento opcional:

   ```sql
   SELECT * FROM PROC_GET_AYUDA_ASISTIDA(<COD_AYUDA_ASISTIDA_JK3>)
   ```

   La primera fila (`ORDEN=0`, `ID=''`) es la cabecera ya resuelta a su última versión (`TITULO`=nombre,
   `HTML`=resumen general) -- fuente de la sección "¿Para qué sirve este formulario?". El resto de las
   filas (`ORDEN` 1, 2, 3...) es el detalle paso a paso, también cada uno resuelto a su última versión
   activa, con: `TITULO` (nombre del paso/campo), `HTML` (la explicación real ya redactada -- suele ser
   mucho más específica que la cabecera: qué hace un botón, qué pasa al activar un filtro/checkbox, qué
   significa cada columna de una grilla, si un campo es obligatorio u opcional, links a formularios
   relacionados, hasta tutoriales en video), `ID` (el ID real del control en el formulario, para cruzar
   contra `obtener_estado_formulario` del paso 2 si hace falta), `COD_PROCESO_SISTEMA_CONTROL`, y
   `EVENTO`/`NOMBRE_FUNCION` (cuando el paso tiene un evento requerido asociado -- útil como pista extra
   para la guía técnica, aunque sin leer el cuerpo del JS).
   - Si el procedure solo devuelve la fila de cabecera (`ORDEN=0`) y nada más, no hay detalle cargado
     para esa ayuda -- seguí solo con la cabecera, sin inventar pasos.
   - No usar `PROC_GET_DET_AYUDAS_ASIS` ni `PROC_GET_DET_AYUDAS_ASIS_COD` directamente para este paso --
     quedan subsumidos por `PROC_GET_AYUDA_ASISTIDA`, que ya trae cabecera + detalle en una sola llamada
     y con la misma resolución de versión correcta.

Con cabecera + detalle en mano, mapeá qué sección de la guía de usuario (paso 6) alimenta cada paso del
detalle -- normalmente: el paso que describe un botón o filtro va a "Flujo general del proceso", el que
describe una grilla/columnas o un campo va a "Campos y secciones del formulario". No los descartes ni
los resumas de más: son contenido real ya redactado, hay que aprovecharlo tal cual (traducido a
Markdown), no reescribirlo desde cero.

## 4. Cuándo el detalle también aporta a la guía técnica

Algunos pasos del detalle no son "cómo se usa este campo" sino que describen comportamiento o lógica de
negocio real (ejemplo real: un paso "Funcionalidad" que aclara que cierta acción "no altera ni modifica
el estado del servicio" y "sirve como herramienta de seguimiento"). Ese tipo de paso **sí** es fuente
legítima para "Reglas de negocio" de la guía técnica (`P_AUDIENCIA=1`), aunque esté redactado en el
detalle de la ayuda asistida -- no lo descartes solo porque la tabla es "de cliente". El criterio es el
contenido, no la tabla de origen: si describe una regla/comportamiento del sistema, va a la guía técnica
(reformulado si hace falta); si describe cómo completar/usar un campo, se queda en la guía de usuario.

Fuera de eso, la ayuda asistida casi nunca cubre variantes de precompiladores ni el resto de reglas de
negocio internas que no se ven desde la UI. Para completar la guía técnica, complementá con lo mismo que
usa el modo B de `jkmate-document-form`: `AGENTS.md` del formulario si existe, y si hace falta más detalle
`obtener_estado_formulario` / `listar_webservices_del_formulario` / `listar_browsers_del_formulario` /
`listar_reportes_del_formulario` / `dependencias/dependencias.json`. Si ni la ayuda asistida (cabecera +
detalle) ni estas fuentes traen reglas de negocio o variantes reales para ese formulario, decilo
explícito en vez de inventar contenido -- puede ser perfectamente que la guía técnica quede fuera de
alcance para ese formulario en este lote.

## 5. Antes de redactar: chequear si ya existe artículo publicado

Igual que `jkmate-document-form`: para cada formulario y cada audiencia, usá `detalle_articulo_helpdesk`
(y `listar_versiones_articulo_helpdesk` si hace falta ver el historial) sobre el slug esperado para
confirmar si ya existe. Si existe, el trabajo es un **diff sobre esa versión** -- mostrá qué agregarías o
cambiarías respecto de la última versión, nunca reescribas de cero. Si no existe, confirmá el slug con
el desarrollador antes de usarlo (nunca lo inventes ni lo derives solo). Los dos documentos de un mismo
formulario usan slugs **distintos**, uno por audiencia.

## 6. Formato fijo de cada documento

Igual que `jkmate-document-form` -- no reordenar, no agregar secciones nuevas, y no completar una
sección inventando contenido que no surge de la fuente (pasos 3/4); si algo no aplica o no hay
información, decilo explícito en el artículo en vez de dejarlo vacío o forzarlo.

`P_CONTENIDO` **nunca** empieza con un título `# ...` -- el portal ya renderiza `P_TITULO` como
encabezado del artículo, así que un `#` al inicio del Markdown duplica el título visualmente. El
contenido arranca directo en la primera sección (`## ¿Para qué sirve este formulario?` o
`## Reglas de negocio`, según audiencia).

### Guía de usuario/cliente (`P_AUDIENCIA=0`)

Lenguaje llano, sin tecnicismos de JK3. Exactamente estas ocho secciones, en este orden:

1. ¿Para qué sirve este formulario?
2. ¿Cuándo usarlo?
3. Configuraciones necesarias previas
4. Flujo general del proceso
5. Campos y secciones del formulario
6. Resultado esperado
7. Errores comunes y validaciones
8. Recomendaciones / buenas prácticas

Cuando una de estas secciones no tiene información en la fuente, decilo con una frase neutra
orientada al cliente (ej. "No hay información disponible.") -- **nunca** nombrando "la ayuda
asistida" ni ninguna otra tabla/mecanismo interno de JK3, porque el cliente que lee este documento
no sabe qué es eso. Esa referencia interna sí es válida en la guía técnica (audiencia Devs), donde
"la ayuda asistida no describe..." es una nota de fuente legítima para otro desarrollador.

### Guía técnica/dev (`P_AUDIENCIA=1`)

Solo estas dos secciones, nada más:

- Reglas de negocio
- Variantes (precompiladores)

## 7. Categoría del artículo (`P_SLUG_CATEGORIA`)

La tool falla (`RESULTADO=0`) si la categoría no existe -- no la crea sola. Consultá las categorías
existentes (por ejemplo, un `SELECT` sobre `CAT_ARTICULOS_HELPDESK` con `firebird-desarrollo`) y elegí entre las que ya
existen. Si ninguna encaja con claridad, preguntale al desarrollador cuál usar -- nunca asumas ni pidas
crear una categoría nueva vos mismo.

## 8. Confirmar y publicar

Por cada documento (usuario y técnico son decisiones independientes):

- Mostrale al desarrollador el contenido Markdown completo del borrador -- no un resumen -- antes de
  llamar a nada.
- Con la confirmación en mano, llamá a `importar_articulo_helpdesk` con: `P_SLUG`, `P_TITULO`,
  `P_AUDIENCIA` (0=cliente, 1=técnico), `P_CONTENIDO` (Markdown puro), `P_SLUG_CATEGORIA` (paso 7),
  `P_COD_PROCESO_SISTEMA` (el código de proceso del formulario, paso 2), `P_NOTAS_VERSION` (qué cambió,
  máx. 500 caracteres) y `P_ORIGEN_VERSION='Manual'` (no `'OpenSpec'` -- acá no hay change de por
  medio, la fuente es la ayuda asistida + estado actual).
- El resultado siempre queda en **Borrador** -- para que sea visible en el portal hace falta correr
  `HD_PUBLICAR_VERSION` a mano, fuera del alcance de esta skill. Decilo explícito en el resumen final.
- Si el MCP no está conectado o pide autorización en esta sesión, decíselo al desarrollador y seguí sin
  bloquear el resto del lote -- queda como pendiente manual para ese formulario.

## 9. Resultado final (por formulario)

- Qué documento(s) se confirmaron y cuáles no.
- Si la fuente de la guía de usuario fue la ayuda asistida (y de qué `COD_AYUDA_ASISTIDA_JK3`), si además
  se usó el detalle paso a paso (`PROC_GET_DET_AYUDAS_ASIS`, cuántos pasos) o solo la cabecera, o si no
  había ayuda asistida y se omitió/usó otra fuente por decisión del desarrollador.
- Si la guía técnica tuvo contenido real o quedó fuera de alcance por falta de fuente.
- El slug usado en cada uno (nuevo o reusado) y si fue versión nueva o primera versión.
- Recordatorio de que ambos quedaron en Borrador y que publicarlos requiere `HD_PUBLICAR_VERSION` manual.

Al terminar todo el lote, un resumen general: cuántos formularios se documentaron completo, cuántos
parcial, cuántos se omitieron y por qué.

**Guardrails**
- Nunca llames a `importar_articulo_helpdesk` sin haber mostrado antes el contenido Markdown completo
  de ese documento puntual y recibido confirmación explícita.
- Nunca reescribas un artículo entero si ya existe una versión previa sin mostrar antes qué cambia.
- Nunca inventes un `P_SLUG_CATEGORIA` que no exista, ni pidas crear una categoría nueva por tu cuenta.
- Nunca inventes contenido para una sección (de cualquiera de los dos documentos) que no surja de la
  ayuda asistida o de la fuente complementaria del paso 4 -- decilo explícito si falta.
- Nunca empieces `P_CONTENIDO` con un título `# ...` -- el portal ya renderiza `P_TITULO`, duplicarlo
  en el contenido lo muestra dos veces.
- No proceses formularios en paralelo: cada uno completa su propio ciclo de confirmación antes de pasar
  al siguiente.
- No asumas el nombre ni los parámetros de las tools del MCP de documentación de memoria si en algún
  momento cambian -- revisá su firma real antes de llamarlas.
