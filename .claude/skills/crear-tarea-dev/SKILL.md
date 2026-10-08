---
name: crear-tarea-dev
description: "Arma y envía tareas (asignaciones) para desarrolladores usando el MCP de tickets JakeMate (tickets-jkmate-mcp), con crear_tarea. Usar SIEMPRE que el usuario pida crear, armar, redactar o cargar una 'tarea' para un desarrollador, asignar trabajo a alguien del equipo dev, convertir un ticket en trabajo interno de desarrollo, o pedir algo como 'necesito que Fulano implemente X' o 'carguemos esto como tarea'. Importante: una TAREA no es un TICKET — la tarea es el equivalente interno para desarrolladores (con resumen, análisis, criterios de aceptación, goals/no-goals y specs técnicas como nombres de formularios/browsers/procedures de JK3), mientras que el ticket es el reclamo/pedido del cliente. Si el usuario dice 'tarea' o 'asignación' en este contexto, usar esta skill incluso si no menciona explícitamente el MCP."
---

# Crear tarea para desarrollador (JakeMate)

Arma una tarea interna de desarrollo — el análogo a un ticket pero dirigido a un desarrollador — y la envía con `crear_tarea` del MCP `mcp-tickets-jakemate` (o `tickets-jkmate-mcp`, según cuál esté conectado).

**Una tarea no es un ticket.** El ticket es el reclamo/pedido tal como llega del cliente; la tarea es el trabajo real que un desarrollador va a ejecutar, con el análisis y las especificaciones que necesita para no tener que ir a buscar contexto a otro lado. Una tarea puede o no estar asociada a un ticket (`NRO_TICKET`).

Crear una tarea es una acción visible para otra persona (le aparece asignada a un desarrollador real) — no es local ni reversible con un simple undo. Por eso el flujo siempre termina con una confirmación del usuario antes de invocar `crear_tarea`.

## Flujo

1. Reunir contexto (desde un ticket, desde un pedido libre, o ambos)
2. Verificar contra JK3 los objetos concretos que se mencionen (formularios, browsers, reportes, procedures)
3. Redactar el documento completo en Markdown, sin límite de extensión — va tal cual al campo `DESCRIPCION`
4. Completar los campos del MCP, preguntando lo que falte
5. Mostrar todo al usuario y confirmar
6. Llamar `crear_tarea` e informar el resultado

### 1. Reunir contexto

- **Si el usuario da un número de ticket**: llamar `detalle_ticket` y, si hace falta más contexto (para entender el pedido real o ver si ya hay intercambios relevantes), `historial_ticket`. Usar esa info como base del análisis, y luego pasar `NRO_TICKET` en `crear_tarea` para dejar la tarea asociada.
- **Si el usuario describe el trabajo directamente** ("necesito que se agregue tal columna al browser X"): trabajar con eso. No hace falta forzar un ticket si no existe.
- **Si faltan datos clave para escribir criterios de aceptación con sentido** (qué se espera que pase, qué NO debe romperse, qué formulario/proceso puntual), preguntar al usuario en lugar de inventar. Es preferible una pregunta corta a una tarea vaga que el desarrollador no pueda ejecutar.

### 2. Verificar objetos JK3 mencionados

Cuando el pedido nombra formularios, browsers, reportes, webservices o procedures, no confiar en el nombre tal cual lo dice el usuario (puede estar mal escrito, desactualizado, o ser una descripción aproximada). Usar el MCP `jk3-*` de este checkout (el único que declara el `.mcp.json`, p. ej. `jk3-DESARROLLO`) para confirmarlo antes de escribirlo en la tarea (si hace falta un `SELECT` puntual, va por `firebird-lectura` según `.claude/skills/_shared/firebird-mcp.md`):

- `search_objects` para ubicar el objeto por nombre aproximado.
- `consultar_browser_por_nombre` / `consultar_reporte_por_nombre` / `consultar_webservice_por_nombre` para confirmar que existe y traer su nombre/código exacto.
- `get_dependencies` si es relevante mostrarle al desarrollador qué otras cosas tocan ese objeto.

Esto evita que la tarea quede con nombres inventados y le da al desarrollador referencias exactas y accionables. Si el objeto no se encuentra, decirlo — no seguir como si existiera.

### 3. Documento completo (va directo a `DESCRIPCION`)

Redactar el documento completo en Markdown, sin límite de caracteres — es el mismo texto que se le muestra al usuario para revisar y el que se manda tal cual en `DESCRIPCION` (no hay que comprimirlo ni resumirlo). Usar esta estructura:

```markdown
## Resumen
[Qué hay que hacer, en 2-3 líneas]

## Análisis
[Contexto: por qué hace falta, qué comportamiento actual hay, qué lo dispara]

## Objetivos
- [Qué tiene que lograr la tarea]

## Fuera de alcance
- [Qué explícitamente NO incluye esta tarea, para evitar scope creep]

## Mockup del layout
[Solo si la tarea implica un cambio visual — un control nuevo, una fila movida, un layout
reordenado. Dibujar ÚNICAMENTE la parte afectada del formulario, no la pantalla completa.]

## Criterios de aceptación
- [Condición verificable 1]
- [Condición verificable 2]

## Especificaciones técnicas
- Formulario/Browser/Reporte: [nombre exacto verificado]
- Procedure(s) involucrados: [nombre]
- [Cualquier otro detalle concreto: tabla, columna, evento, parámetro]

## Referencias
- Ticket asociado: #[nro] (si aplica)
```

No todas las secciones son obligatorias siempre — si no hay nada fuera de alcance que valga la pena aclarar, o no hay ticket, se omite esa sección. Lo que sí importa es que Resumen y Criterios de aceptación estén siempre, porque son lo mínimo con lo que un desarrollador puede arrancar a trabajar.

**Mockup del layout — solo cuando hay cambio visual.** Si la tarea agrega/mueve/reordena algún  
control visible en un formulario, incluir esta sección con un mockup de esa parte puntual del  
formulario (la fila o el panel afectado, no la pantalla entera). Si la tarea es puramente de  
backend (webservice, procedure, lógica sin impacto visual), omitir la sección directamente.

El mockup va **siempre en ASCII art puro** (`+ - | > <` y similares, solo caracteres del rango  
ASCII básico) — nunca caracteres de dibujo de caja Unicode (`┌┐└┘─│`), emojis, ni flechas Unicode  
(`→ ▼ ✓`).

**Charset ISO-8859-1: aplica a TODO el documento, no solo al mockup.** La base de datos donde  
queda cargada la tarea usa charset ISO-8859-1 — cualquier carácter fuera de ese rango se guarda  
corrupto o como `?`, en cualquier sección (Resumen, Análisis, Objetivos, etc.), no solo en el  
mockup. Ya pasó: flechas `→` sueltas en prosa normal ("X → Y") se guardaron como "X ? Y". Evitar en  
todo el texto:

- Flechas Unicode (`→ ⇒ ▶`) — usar `->` en su lugar.
- Emojis y caracteres de dibujo de caja (`┌┐└┘─│✓★`).
- Comillas tipográficas curvas (`" " ' '`) y guion largo/em dash (`—`) — ninguno de los dos está en  
ISO-8859-1 pese a parecer "texto normal" — usar comillas rectas (`"`) y guion simple (`-`) en su  
lugar.

Tildes y ñ normales (á, é, í, ó, ú, ñ, ¿, ¡) sí están en ISO-8859-1 y no hay problema en usarlas.

El título va en `NOMBRE` (máx. 200 caracteres) — no lo repitas dentro de `DESCRIPCION`.

### 4. Completar los campos del MCP

Campos de `crear_tarea` y cómo resolverlos:

- `NOMBRE` (obligatorio): título corto y específico, no genérico ("Agregar validación de CUIT en formulario de Clientes", no "Arreglo formulario").
- `COD_DESARROLLADOR` (obligatorio): si el usuario nombró a la persona pero no el código, llamar `listar_desarrolladores` y confirmar cuál es. Si no dijo a quién asignarla, preguntar — no asumir un desarrollador.
- `NRO_TICKET`: solo si hay ticket asociado (paso 1).
- `PRIORIDAD`, `HORAS_ESTIMADAS`, `COD_TIPO_ASIGNACION_JK3`, `COD_EMPRESA`, `COD_DESARROLLADOR_RESP`: preguntar al usuario los que no haya dado y sean relevantes para este caso, en vez de completarlos con un valor por defecto inventado. Para `COD_TIPO_ASIGNACION_JK3`, si no está claro cuál corresponde, llamar `listar_tipos_asignacion` y ofrecer las opciones. No hace falta preguntar por todos los campos si el usuario ya fue específico (ej. si dijo "es urgente, 3 días de laburo", ya cubrió prioridad y horas).
- `COD_DESARROLLADOR_CREA`: no completar este campo salvo que el usuario lo pida explícitamente — es un valor interno en estado transitorio (ver descripción del parámetro), no representa realmente a quién está usando el MCP ahora.
- `ES_DESCANSO`: no aplica a este flujo (es para tiempo no laborable), dejar sin usar.

### 5. Confirmar antes de crear

Mostrarle al usuario:

- El documento completo (paso 3), tal cual va a ir en `DESCRIPCION`, para que valide que el análisis está bien.
- `NOMBRE` y el resto de los campos resueltos (desarrollador, prioridad, ticket asociado, etc.)

Pedir confirmación explícita antes de llamar `crear_tarea`. Si el usuario pide cambios, ajustar y volver a mostrar antes de enviar.

### 6. Crear y confirmar resultado

Llamar `crear_tarea` con los campos confirmados. Informar al usuario el resultado (código de tarea creado si el MCP lo devuelve, desarrollador asignado, ticket asociado si corresponde).
