---
name: informar-issue-github
description: "Arma y sube un issue a GitHub a partir de un mensaje libre de un operador: infiere un título corto y específico, estructura el cuerpo en Contexto/Pedido/Alcance/Fuera de alcance, se lo muestra al operador para confirmar o corregir, y recién ahí lo crea con `gh issue create`. Usar siempre que el usuario pida 'reportar un issue', 'cargar esto como issue en GitHub', 'abrí un issue por esto', 'informá este problema en GitHub', o pegue la descripción de un problema/pedido y diga que lo suba como issue. No confundir con una tarea de desarrollador JKmate (skill crear-tarea-dev) ni con un ticket de soporte JKmate (mcp-tickets-jakemate) — este skill es específicamente para el issue tracker de GitHub de este repositorio."
---

# Informar issue en GitHub

Toma el mensaje libre de un operador y lo convierte en un issue de GitHub bien formado — título corto + cuerpo estructurado — subiéndolo con `gh issue create`.

Crear un issue es una acción visible para todo el equipo (queda en el repo, puede disparar notificaciones) y no es algo que tenga sentido deshacer con un simple undo. Por eso el flujo siempre termina con una confirmación explícita del operador, mostrando el título y el cuerpo EXACTOS que se van a subir, antes de ejecutar `gh issue create`.

## Flujo

1. Tomar el mensaje del operador
2. Inferir el título
3. Estructurar el cuerpo
4. Mostrar y confirmar
5. Crear el issue
6. Informar el resultado

### 1. Mensaje del operador

Se recibe como texto libre, con cualquier nivel de detalle. Si es tan vago que no alcanza para escribir ni Contexto ni Pedido con sentido (ej. una sola palabra, o algo ambiguo sobre a qué formulario/proceso se refiere), preguntar antes de inventar — un issue vacío de contenido no le sirve a nadie que lo lea después.

### 2. Inferir el título

- Corto (apuntar a ~70 caracteres, nunca forzar si se pierde información clave).
- Específico y accionable, no genérico: "Falla el filtro de fecha en el browser de comprobantes", no "Problema con comprobantes".
- Sin prefijos redundantes tipo "Issue:" o "Bug:" (eso ya lo dice el tracker).
- Si el mensaje mezcla varios problemas distintos sin relación entre sí, decírselo al operador y preguntar si conviene un issue por cada uno en vez de forzarlos en uno solo.

### 3. Estructurar el cuerpo

Reorganizar el mensaje (no pegarlo tal cual) en esta plantilla:

```markdown
## Contexto
[Qué está pasando / qué motiva el pedido — el "por qué" detrás del issue]

## Pedido
[Qué se necesita concretamente: arreglar tal comportamiento, agregar tal cosa, investigar tal síntoma]

## Alcance
- [Qué sí cubre este issue]

## Fuera de alcance
- [Qué explícitamente no cubre, si hay algo que valga la pena aclarar para evitar scope creep]
```

Contexto y Pedido son las únicas secciones obligatorias — son las que hacen que el issue sea accionable para quien lo lea después sin tener que volver a preguntarle al operador. Alcance y Fuera de alcance se omiten si no hay nada que valga la pena precisar (por ejemplo, un bug puntual y acotado no siempre necesita esa distinción).

No agregar información que el operador no dio (pasos para reproducir inventados, causa raíz supuesta, etc.) — reorganizar y clarificar la redacción, no completar huecos con suposiciones.

### 4. Mostrar y confirmar

Mostrarle al operador, tal cual van a quedar:
- El título.
- El cuerpo completo (el markdown de la plantilla ya completado).

Pedir confirmación explícita antes de subir. Si pide cambios, ajustar y volver a mostrar — no crear el issue hasta que el operador esté conforme con el contenido final.

### 5. Crear el issue

Con el título y el cuerpo ya confirmados, crear el issue en el repo actual (no hace falta `--repo`, `gh` lo infiere del remote del working directory salvo que el operador pida explícitamente otro repo):

```bash
gh issue create --title "TÍTULO CONFIRMADO" --body "$(cat <<'EOF'
## Contexto
...

## Pedido
...
EOF
)"
```

Usar el heredoc (`$(cat <<'EOF' ... EOF)`) para pasar el cuerpo — evita que el shell interprete backticks, `$`, comillas u otros caracteres especiales que pueda tener el texto del operador.

No pasar `--label`, `--assignee` ni `--milestone` salvo que el operador los pida explícitamente — el alcance de este skill es título + cuerpo.

### 6. Informar el resultado

`gh issue create` devuelve la URL del issue creado en stdout — pasársela al operador como confirmación de que se subió correctamente.
