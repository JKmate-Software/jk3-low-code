---
name: jkmate-client-report
description: >-
  Genera informes de lo realizado para un cliente JKmate en un período (semana, quincena, mes), en dos
  niveles: uno gerencial (breve, formal, no técnico, que refleja el esfuerzo) y uno por área para los
  responsables que trabajaron con nosotros (contabilidad, IT, etc.), más detallado para que puedan
  responder si gerencia les pregunta. Releva changes de OpenSpec, scripts aplicados y exploraciones del
  período, arma una base común de ítems con numeración compartida y deja cada informe como .md
  versionado en docs/informes-cliente/ (la conversión a PDF u otro medio queda a criterio del
  desarrollador). También consolida informes de varios períodos (mensual) y aprende de las
  correcciones del desarrollador, proponiendo mejoras al skill con su confirmación. Usar ante "armá el
  informe para el cliente de lo que hicimos", "informe semanal para gerencia", "reporte de avance para
  la contadora / para IT", "informe mensual", aunque no se nombre este skill.
---

Un mismo relevamiento produce varios informes. Todos comparten la numeración de ítems: si gerencia
pregunta por el punto 2.3, el responsable de área lo encuentra con el mismo número en su informe.

El skill mejora con el uso: lo que el desarrollador corrige, agrega o pide distinto se convierte en
propuestas de mejora (paso 6), que se aplican **solo con su confirmación**.

## 0. Antes de empezar: qué aprendimos del período anterior

Si existe un período anterior en `docs/informes-cliente/<cliente>/`:

1. **Correcciones del desarrollador**: compará cada informe de `.generado/` (lo que generó el skill)
   contra el `.md` vigente del período anterior (lo que quedó después de su revisión):
   `git diff --no-index <periodo>/.generado/<informe>.md <periodo>/<informe>.md`. Clasificá cada
   diferencia según la tabla de disparadores del paso 6 y guardala como **propuesta pendiente**, para
   presentarla al final (paso 6). Si no hay diferencias, no hay nada que proponer.
2. **Continuidad**: leé su `README.md`.
   - Los ítems "En curso" son candidatos a cerrarse en este período. Buscá su change: si se archivó,
     pasa a "Terminado" o "En producción".
   - Los pendientes del cliente que siguen abiertos se arrastran con su período de origen. Si un
     pendiente lleva **2 o más informes** abierto, destacalo en el gerencial (sección Pendientes), con
     la fecha desde la que está abierto.
   - Leé las "Preguntas recibidas" (paso 5). Si gerencia o un área preguntó algo, el informe nuevo
     tiene que dejar esa respuesta clara.
3. Leé `docs/informes-cliente/<cliente>/preferencias.md` si existe. Lo que dice ahí **prevalece** sobre
   las plantillas generales para este cliente.

## 1. Parámetros

Confirmá (preguntá solo lo que falte):

- **Cliente** y **período** (fechas desde/hasta, inclusive).
- **Tipo**: `periodo` (por defecto) o `consolidado` (ver "Informe consolidado" al final).
- **Autor del trabajo** (filtro de relevamiento): por defecto el `git config user.name` del
  desarrollador; puede ser "todo el equipo".
- **Firma del informe** (`<autor>` en las plantillas y en el README del período): la variable
  `DEV_FIRMA_INFORMES` del `.env` en la raíz del repo, tal cual (tratamiento, nombre y apellido con
  tildes, ej. "Lic. Andrés Peláez"). Si falta, preguntásela al desarrollador y sugerile agregarla al
  `.env` (ver `.env.example`); no uses el usuario de git como firma.
- **Destinatarios**: leé `docs/informes-cliente/<cliente>/destinatarios.md`. Si no existe, pedí nombre,
  tratamiento (Contador, Lic., Ing.), cargo y área de cada uno, y crealo con el formato de
  `references/destinatarios-ejemplo.md`. Uno de ellos es el destinatario **gerencial**; el resto son
  **de área** (un informe por área).
  - **Área nueva**: si el desarrollador pide un informe para un área que no está en
    `references/areas.md`, armale una fila propuesta (qué ítems recibe, foco y nivel técnico
    permitido), mostrásela y, con su ok, agregala antes de redactar. Si no la confirma, redactá con la
    fila propuesta solo para este informe.
- **Horas**: si se incluyen o no (por defecto no). Si se incluyen, salen de las tareas del MCP de
  tickets; si el MCP no responde, preguntá antes de seguir sin horas.

## 2. Relevar

Todo con lectura; este skill no escribe en ninguna base ni en tickets.

1. **Commits del período**: `GIT_OPTIONAL_LOCKS=0 git -C "<repo real>" log --since=<desde> --until=<hasta+1>
   --author=<autor> --pretty="%ad | %s" --date=short`. De los mensajes salen los changes propuestos,
   aplicados y archivados.
2. **Changes**: por cada uno, el `proposal.md` (en `openspec/changes/` o en `archive/<fecha>-<nombre>/`).
   De ahí salen la tarea/ticket (encabezado), el "Why" (problema y caso real) y el "What Changes".
   Cuando haga falta, completá con `design.md` (decisiones) y `tasks.md` (estado: un change activo con
   tasks abiertas va a "En curso").
3. **Trabajo sin commitear**: `git status --short`. Changes nuevos, scripts en `aplicados/` del período
   y exploraciones también cuentan.
4. **Scripts aplicados en producción** del período: `db-scripts/*/aplicados/AAAAMMDD-*.sql` y
   `openspec/changes/**/sql-prod/` (su encabezado dice base, fecha y verificación). Alimentan el informe
   de IT y el "Impacto en datos".
5. **Exploraciones** (`docs/explorations/`): cifras de cruces y corridas, y consultas al cliente
   (`*-pregunta-*`). Una consulta con respuesta registrada es una **decisión tomada**; sin respuesta, es
   un **pendiente del cliente**.

**Filtrar**: dejá afuera el trabajo interno según `references/filtros.md` y los changes de otros
clientes. Si un ítem no encaja claramente en ninguna regla, preguntá; la respuesta es un disparador
del paso 6.

**Verificar el cliente**: el `proposal.md` o el ticket nombran al cliente. No asumas que todo lo del
repo es del mismo cliente.

## 3. Base de ítems

Agrupá los changes en **ítems de negocio**: varios changes de la misma tarea o del mismo resultado
(propuesta + corrección + ajuste) son un solo ítem. Agrupá los ítems por **área de negocio** según
`references/areas.md`. Si un ítem no encaja en ningún área, proponé ampliar la tabla (paso 6).
Numerá `<área>.<ítem>` (1.1, 1.2, 2.1...), ordenando áreas e ítems por importancia para el cliente,
no por fecha.

Mantené la base en la conversación con la estructura de `references/items-ejemplo.json`. Al cerrar,
la tabla de ítems queda en el `README.md` del período (paso 5). Por cada ítem: número, título de
negocio, área(s) de destino, estado (`terminado` / `en_produccion` / `en_curso`), referencias (tarea,
ticket, changes), resumen gerencial, detalle para el área, impacto en datos, objetos aplicados en
producción, cifras de esfuerzo y pendientes.

Antes de redactar, **mostrale al desarrollador la lista de ítems** (número, título, áreas, estado) y
esperá su ok: es el momento de corregir agrupaciones, sacar o sumar ítems y ajustar prioridades.
Anotá cada corrección que haga como disparador del paso 6.

## 4. Redactar

Cada informe es un **archivo markdown en el repo**, para que quede versionado. Van en
`docs/informes-cliente/<cliente>/<desde>_<hasta>/`:

- **Gerencial**: `gerencial.md`, según `references/plantilla-gerencial.md`. Es uno solo.
- **De área**: `area-<area>.md` (por ejemplo, `area-contabilidad.md` y `area-it.md`), según
  `references/plantilla-area.md`. Hay uno por destinatario de área y lleva solo los ítems de su área.
  Un ítem puede ir a varias áreas con distinto foco: ver `references/areas.md`.

Al terminar de escribirlos, copiá cada uno sin cambios a `<periodo>/.generado/`. Esa copia es lo que
generó el skill; el `.md` de la carpeta es lo que el desarrollador revisa y edita. El paso 0 del
próximo informe los compara.

Convertirlos a PDF, a un Claude Doc u otro medio queda a criterio del desarrollador según el
destinatario. Por eso, usá solo markdown estándar, que se convierta bien a cualquier formato:
- títulos, párrafos, listas, tablas y negritas;
- nada de HTML ni de sintaxis propia de un visor;
- las series numéricas, en tabla.

Si el desarrollador pide **una sección que la plantilla no tiene**, agregala en este informe y anotala
como disparador del paso 6.

Reglas de redacción comunes:

- Castellano formal, en primera persona del plural ("implementamos", "corregimos").
- El cliente conoce sus pantallas y sus procesos, no nuestro código. El nivel técnico permitido es el
  de la plantilla de cada informe y de la fila del área en `references/areas.md`.
- Traducí los términos técnicos con `references/glosario.md` (y el glosario del cliente en
  `preferencias.md`). Un término técnico que no esté en el glosario y que tengas que traducir es un
  disparador del paso 6.
- Cada ítem dice **para qué le sirve** al cliente: menos trabajo manual, información correcta para una
  declaración, menos riesgo, un control que antes no existía.
- **El esfuerzo se muestra con hechos, no con adjetivos**: cantidades revisadas o corregidas,
  corridas de verificación, casos analizados, decisiones validadas con el área. Nada de "arduo
  trabajo" ni "gran esfuerzo". Elegí los indicadores del resumen de `references/indicadores.md`.
- Los números siempre en el formato del cliente, según `destinatarios.md` (México: `14,585` y
  `$4,713.88`; Argentina/Chile: `14.585` y `$4.713,88`).
- Nombres de personas del cliente solo los de `destinatarios.md` o los que el desarrollador indique.
  Nada de datos de clientes finales (nombres, contratos puntuales) en el gerencial. En los de área sí
  se pueden citar comprobantes o contratos testigo, que ya conocen.
- No inventes estados ni fechas: lo que no está en el repo, se pregunta.
- Al destinatario no se lo tutea: se habla del área ("el criterio que definió el área"), o de usted
  si el cliente es de un país donde corresponde.
- **Verificá cada afirmación** con `references/verificaciones.md` antes de escribirla. El
  `proposal.md` describe la situación al proponer, no la final.
- Las cifras que se repiten entre informes (cantidad de mejoras, registros corregidos) tienen que ser
  las mismas en todos.

## 5. Cerrar

1. Pasá los links de los archivos y pedile al desarrollador que los revise y los edite directamente.
   Si los quiere en otro medio (Claude Doc, Word), convertilos solo a pedido; el `.md` del repo sigue
   siendo la fuente. Para PDF, ver "PDF con gráficos".
2. Registrá el `README.md` del período con el formato de `references/readme-periodo-ejemplo.md`:
   - fecha de emisión;
   - destinatarios y su archivo;
   - tabla de ítems (número, título, referencia y estado);
   - pendientes del cliente, con el período en que se abrieron;
   - lo excluido por interno;
   - una sección "Preguntas recibidas", vacía, para que el desarrollador anote lo que pregunten el
     cliente o las áreas sobre el informe.
3. Pasá al paso 6.
4. No hagas commit ni push salvo que te lo pida.

## 6. Mejorar el skill

Juntá todas las propuestas de la sesión (las del paso 0 y las anotadas durante los pasos 1 a 4) y
presentalas **juntas, al final**, nunca en medio de la redacción. Si no hay ninguna, no digas nada.

| Disparador | Propuesta | Archivo |
|---|---|---|
| Informe para un área que no estaba | Fila nueva: temas, foco, nivel técnico | `references/areas.md` |
| Ítem que no encaja en ninguna área de negocio | Ampliar los temas de un área, o un área nueva | `references/areas.md` |
| Sección pedida que la plantilla no tiene | Sección nueva, con qué contiene y en qué orden va | `references/plantilla-*.md` |
| El desarrollador cambia un término técnico por otro de negocio | Entrada nueva | `references/glosario.md` |
| El desarrollador saca un ítem por interno, o vuelve a meter uno excluido | Regla nueva o corregida | `references/filtros.md` |
| Un dato resultó desactualizado o incorrecto | Verificación nueva: qué afirmación y dónde confirmarla | `references/verificaciones.md` |
| El desarrollador aprueba, cambia o descarta una cifra del resumen | Alta, ajuste o baja | `references/indicadores.md` |
| Diferencia repetida entre `.generado/` y el `.md` revisado (tono, largo, orden, una frase que siempre cambia) | Regla de redacción | `SKILL.md` o la plantilla |
| Pregunta recibida repetida (en dos o más README) | Cubrirla en la plantilla | `references/plantilla-*.md` |
| Preferencia de un solo cliente (tono, formato, términos propios, sección extra) | Preferencia del cliente | `docs/informes-cliente/<cliente>/preferencias.md` |

Para cada propuesta:

1. Mostrá el **texto exacto** que agregarías o cambiarías y en qué archivo.
2. Preguntá si es **general** (va al skill) o **solo de este cliente** (va a `preferencias.md`, con el
   formato de `references/preferencias-ejemplo.md`).
3. Ofrecé las opciones aplicar, descartar o editar, en una sola pregunta para todas las propuestas.
   Lo descartado no se vuelve a proponer en la misma sesión.
4. Aplicá solo lo confirmado, y registralo en `CHANGELOG.md` del skill (fecha, cambio, motivo, cliente
   de origen).

## PDF con gráficos (a pedido)

Cuando el desarrollador pide los informes en PDF, usá `scripts/informe_pdf.py`. El script arma un HTML
con estilo formal a partir de cada `.md` del período y lo imprime con Edge o Chrome en modo headless.
Los `.md` no se modifican.

1. **Proponé los gráficos.** Revisá las tablas y series de cada informe y armá
   `<periodo>/graficos.json` con el formato de `references/graficos-ejemplo.json`:
   - `kpis`: una tabla de indicadores de 2 columnas pasa a recuadros destacados.
   - `columnas`: una serie ordenada (corridas, meses) pasa a columnas verticales, leídas de la tabla
     (`reemplaza_tabla`, `etiqueta`, `valor`). Admite una `nota` vertical y un `texto_despues` para
     explicar las caídas o subidas.
   - `barras`: una comparación entre categorías (ítems por área, registros por corrección), con
     `datos` en el JSON o leída de una tabla. Se ubica `despues_de` un título.
   - `reemplazos`: textos a ajustar solo en el PDF, por ejemplo "La tabla del anexo" → "El gráfico
     del anexo".

   Las tablas de texto (causas, decisiones, objetos, pendientes) quedan como tablas. Cada número de un
   gráfico tiene que coincidir con el `.md`. Mostrale la lista de gráficos al desarrollador antes de
   generar.
2. **Generá**: `python -I .claude/skills/jkmate-client-report/scripts/informe_pdf.py <periodo> workspace`.
   La salida va a `workspace/` (gitignorado), salvo que el desarrollador indique otra carpeta. El
   nombre de cada PDF sale de `pdf` en `graficos.json`.
3. **Revisá**: hacé una captura del HTML con el navegador headless (`--screenshot`) para ver que los
   gráficos no se corten ni se superpongan. Si un PDF está abierto, el sistema no deja sobrescribirlo:
   pedí que lo cierren o generá en otra carpeta.

`graficos.json` queda versionado junto a los `.md` del período, para poder regenerar los PDF.

## Informe consolidado (mensual o de varios períodos)

Con tipo `consolidado`, no se vuelve a relevar el repo: la fuente son los `README.md` y los `.md` de
los períodos incluidos.

1. Listá los períodos de `docs/informes-cliente/<cliente>/` que caen en el rango.
2. Uní los ítems de todos. Si un ítem aparece en varios períodos (por ejemplo, "En curso" y después
   "En producción"), queda una sola vez con su estado final y renumerado.
3. Sumá los indicadores de todos los períodos, sin contar dos veces los registros de un mismo ítem.
4. Redactá con las mismas plantillas, en `docs/informes-cliente/<cliente>/<desde>_<hasta>-consolidado/`.
   El gerencial abre con la evolución del mes: qué se terminó, qué sigue en curso y qué pendientes
   del cliente siguen abiertos.
5. Cerrá igual que un período (pasos 5 y 6).
