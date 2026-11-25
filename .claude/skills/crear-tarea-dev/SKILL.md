---
name: crear-tarea-dev
description: "Arma y envía tareas (asignaciones) del equipo usando el MCP de tickets JakeMate (tickets-jkmate-mcp), con crear_tarea. Usar SIEMPRE que el usuario pida crear, armar, redactar o cargar una 'tarea' o 'asignación' para alguien del equipo: desarrollo ('necesito que Fulano implemente X'), especificación para el analista ('tarea para redactar la spec de...'), análisis de datos para detectar y resolver un error, corregir datos ya cargados o ajustar configuración ('tarea para investigar por qué da mal el saldo', 'pasar estas facturas al mes de octubre'), verificación de comportamiento ('fijate si el form X valida Y'), asistencia recurrente (tarea contenedora de la semana/mes para pedidos de un cliente o área, y anotar pedidos en ella), administrativa (reunión con el cliente, reunión de trabajo, capacitación), o de herramienta interna (MCP, skill, script u otro repo propio fuera de JK3). También al convertir un ticket en trabajo interno. Importante: una TAREA no es un TICKET — la tarea es el trabajo interno del equipo, el ticket es el reclamo/pedido del cliente. Si el usuario dice 'tarea' o 'asignación' en este contexto, usar esta skill incluso si no menciona explícitamente el MCP."
---

# Crear tarea (JakeMate)

Arma una tarea interna — el análogo a un ticket pero dirigido a alguien del equipo — y la envía con `crear_tarea` del MCP `tickets-jkmate-mcp`.

**Una tarea no es un ticket.** El ticket es el reclamo/pedido tal como llega del cliente; la tarea es el trabajo real que alguien del equipo va a ejecutar, con el contexto que necesita para no tener que ir a buscarlo a otro lado. Una tarea puede o no estar asociada a un ticket (`NRO_TICKET`).

**No todas las tareas son de desarrollo.** El formato de la descripción depende del tipo de tarea: una tarea para que el analista escriba una especificación, una investigación de datos o una reunión necesitan secciones distintas a las de una tarea de implementación. Por eso hay una plantilla por tipo en `references/`.

Crear una tarea es una acción visible para otra persona (le aparece asignada a alguien real) — no es local ni reversible con un simple undo. Por eso el flujo siempre termina con una confirmación del usuario antes de invocar `crear_tarea`.

## Flujo

1. Reunir contexto (desde un ticket, desde un pedido libre, o ambos)
2. Clasificar la tarea y leer la plantilla que corresponde
3. Verificar contra JK3 los objetos concretos que se mencionen (si la plantilla lo pide)
4. Redactar el documento completo en Markdown con esa plantilla — va tal cual al campo `DESCRIPCION`
5. Completar los campos del MCP, preguntando lo que falte
6. Mostrar todo al usuario y confirmar
7. Llamar `crear_tarea` e informar el resultado

### 1. Reunir contexto

- **Si el usuario da un número de ticket**: llamar `detalle_ticket` y, si hace falta más contexto (para entender el pedido real, ver el último intercambio o si ya hay respuestas del cliente), `historial_ticket`. Usar esa info como base, y luego pasar `NRO_TICKET` en `crear_tarea` para dejar la tarea asociada.
- **Buscar análisis previos del ticket** en `docs/explorations/<ticket>-*` (p. ej. el de `jkmate-ticket-validate`) y en `openspec/changes/`: si existen, usarlos como fuente y citarlos en Referencias.
- **Si el usuario describe el trabajo directamente**: trabajar con eso. No hace falta forzar un ticket si no existe.
- **Si faltan datos clave para escribir el resultado esperado o los criterios con sentido**, preguntar al usuario en lugar de inventar. Es preferible una pregunta corta a una tarea vaga que nadie pueda ejecutar.

### 2. Clasificar la tarea

Elegir el tipo según el trabajo que va a hacer quien recibe la tarea (no según el pedido del cliente: un ticket que termina en desarrollo puede generar primero una tarea de especificación o de análisis de datos).

| Tipo | Señales | Plantilla |
|---|---|---|
| Desarrollo | implementar, agregar campo/columna/control, modificar SP o evento, corregir un formulario | [references/plantilla-desarrollo.md](references/plantilla-desarrollo.md) |
| Especificación | especificar, redactar la spec, armar el change/propuesta, definir alcance, validar con el cliente, cotizar | [references/plantilla-especificacion.md](references/plantilla-especificacion.md) |
| Análisis de datos | investigar, detectar por qué, revisar datos, diferencias de saldos/importes, "el dato da mal", encontrar registros afectados; también corregir datos ya cargados (cambiar fecha/importe/estado, "pasar al mes X", reimputar) o ajustar configuración | [references/plantilla-analisis-datos.md](references/plantilla-analisis-datos.md) |
| Verificación de comportamiento | "¿valida...?", "¿controla...?", "¿qué pasa si...?", "fijate si...", consultas de compañeros o soporte sobre cómo funciona algo, sin error con datos concretos | [references/plantilla-verificacion.md](references/plantilla-verificacion.md) |
| Asistencia recurrente | "registrar pedidos de asistencia", bolsa de horas, soporte de la semana/del mes, "dura toda la semana", pedidos chicos y frecuentes de un cliente o área (arreglos de datos, consultas); también anotar un pedido en esa tarea | [references/plantilla-asistencia-recurrente.md](references/plantilla-asistencia-recurrente.md) |
| Administrativa | reunión con el cliente, reunión de trabajo, llamada, capacitación, presentación, relevamiento | [references/plantilla-administrativa.md](references/plantilla-administrativa.md) |
| Herramienta interna | cualquier repo propio fuera de `JK3-ADA/` (en `D:\Desarrollo\_Repos\`, `D:\Desarrollo\Delphi` u otra ruta), servidor MCP, skill, hook, script, plugin o tooling del equipo | [references/plantilla-herramienta-interna.md](references/plantilla-herramienta-interna.md) |

Leer **solo** la plantilla del tipo elegido: trae la estructura de la descripción, si hace falta verificar objetos JK3 y el tipo de asignación sugerido.

Si las señales son ambiguas (p. ej. "revisá el formulario X" puede ser análisis o desarrollo), preguntar al usuario. En la confirmación (paso 6) mostrar siempre "Tipo detectado: X" para que pueda corregirlo.

**Si ningún tipo encaja**, usar la plantilla más cercana y avisarlo en la confirmación ("No encaja exactamente en ningún tipo; usé la plantilla de X"). Si ninguna se acerca, usar esta estructura mínima:

```markdown
## Resumen
[Qué hay que hacer, en 2-3 líneas]

## Contexto
[Por qué hace falta]

## Resultado esperado
- [Qué tiene que existir o estar resuelto al terminar]

## Referencias
- Ticket asociado: #[nro] (si aplica)
```

### 3. Verificar objetos JK3 mencionados

Solo si la plantilla del tipo lo indica. Cuando el pedido nombra formularios, browsers, reportes, webservices o procedures, no confiar en el nombre tal cual lo dice el usuario (puede estar mal escrito, desactualizado, o ser una descripción aproximada). Usar el MCP `jk3-*` de este checkout (el único que declara el `.mcp.json`, p. ej. `jk3-DESARROLLO`) para confirmarlo antes de escribirlo en la tarea (si hace falta un `SELECT` puntual, va por `firebird-desarrollo` según `.claude/skills/_shared/firebird-mcp.md`):

- `search_objects` para ubicar el objeto por nombre aproximado.
- `consultar_browser_por_nombre` / `consultar_reporte_por_nombre` / `consultar_webservice_por_nombre` para confirmar que existe y traer su nombre/código exacto.
- `get_dependencies` si es relevante mostrar qué otras cosas tocan ese objeto.
- La carpeta del formulario en `JK3-ADA/Forms/<codProceso>-<nombre>/` da el código de proceso exacto.

Esto evita que la tarea quede con nombres inventados. Si el objeto no se encuentra, decirlo — no seguir como si existiera.

### 4. Documento completo (va directo a `DESCRIPCION`)

Redactar el documento completo en Markdown con la estructura de la plantilla, sin límite de caracteres — es el mismo texto que se le muestra al usuario para revisar y el que se manda tal cual en `DESCRIPCION` (no hay que comprimirlo ni resumirlo).

No todas las secciones de una plantilla son obligatorias siempre: cada plantilla marca cuáles son el mínimo. Las demás se omiten si no aportan.

El título va en `NOMBRE` (máx. 200 caracteres) — no lo repitas dentro de `DESCRIPCION`.

**Charset ISO-8859-1: aplica a TODO el documento y al `NOMBRE`.** La base de datos donde queda cargada la tarea usa charset ISO-8859-1 — cualquier carácter fuera de ese rango se guarda corrupto o como `?`, en cualquier sección. Ya pasó: flechas `→` sueltas en prosa normal ("X → Y") se guardaron como "X ? Y". Evitar en todo el texto:

- Flechas Unicode (`→ ⇒ ▶`) — usar `->` en su lugar.
- Emojis y caracteres de dibujo de caja (`┌┐└┘─│✓★`).
- Comillas tipográficas curvas (`" " ' '`) y guion largo/em dash (`—`) — ninguno de los dos está en ISO-8859-1 pese a parecer "texto normal" — usar comillas rectas (`"`) y guion simple (`-`) en su lugar.

Tildes y ñ normales (á, é, í, ó, ú, ñ, ¿, ¡) sí están en ISO-8859-1 y no hay problema en usarlas.

### 5. Completar los campos del MCP

Campos de `crear_tarea` y cómo resolverlos:

- `NOMBRE` (obligatorio): título corto y específico, que deje claro el tipo de trabajo ("Especificar consulta de saldos de pasivos a fecha de corte", "Analizar diferencia de saldos en pagaré E-1023-00001613", "Reunión con Plenitud por conciliación de pasivos", no "Ticket 74486").
- `COD_DESARROLLADOR` (obligatorio): si el usuario nombró a la persona pero no el código, llamar `listar_desarrolladores` y confirmar cuál es. Si la tarea es para él mismo ("a mí", "asignámela"), usar `JKMATE_COD_DESARROLLADOR` de `.env`, nunca `user_info` (la cuenta de Claude puede ser compartida; ver "Quién es yo" en `.claude/skills/_shared/tickets-y-tareas.md`); si la variable falta, preguntar. Si no dijo a quién asignarla, preguntar — no asumir.
- `NRO_TICKET`: solo si hay ticket asociado (paso 1).
- `COD_TIPO_ASIGNACION_JK3`: proponer el sugerido por la plantilla y confirmarlo con el usuario. Si no está claro, llamar `listar_tipos_asignacion` y ofrecer las opciones.
- `FECHA_COMPROMISO`: obligatorio de hecho en las administrativas (es la fecha de la reunión); en el resto, solo si el usuario la da.
- `PRIORIDAD`, `HORAS_ESTIMADAS`, `COD_EMPRESA`, `COD_DESARROLLADOR_RESP`: preguntar al usuario los que no haya dado y sean relevantes para este caso, en vez de completarlos con un valor por defecto inventado. No hace falta preguntar por todos si el usuario ya fue específico (ej. "es urgente, 3 días de laburo" ya cubre prioridad y horas).
- `COD_DESARROLLADOR_CREA`: no completar este campo salvo que el usuario lo pida explícitamente — es un valor interno en estado transitorio (ver descripción del parámetro), no representa realmente a quién está usando el MCP ahora.
- `ES_DESCANSO`: no aplica a este flujo (es para tiempo no laborable), dejar sin usar.

### 6. Confirmar antes de crear

Mostrarle al usuario:

- **Tipo detectado** (y si se usó una plantilla aproximada o la estructura mínima).
- El documento completo (paso 4), tal cual va a ir en `DESCRIPCION`.
- `NOMBRE` y el resto de los campos resueltos (asignado, tipo de asignación, prioridad, horas, ticket asociado, etc.)

Pedir confirmación explícita antes de llamar `crear_tarea`. Si el usuario pide cambios, ajustar y volver a mostrar antes de enviar.

### 7. Crear y confirmar resultado

Llamar `crear_tarea` con los campos confirmados. Informar al usuario el resultado (código de tarea creado si el MCP lo devuelve, a quién quedó asignada, ticket asociado si corresponde).
