# Tasks

## 1. Pregunta abierta y prerequisito

- [x] 1.1 Verificar que el release de ADA instalado sea ≥ 1.11.0 (`Get-Content "C:\jakemate\ADA_VFS\ada-release.json"`) y que `jk3-<Instancia>` exponga las 10 tools (ToolSearch `select:mcp__jk3-<Instancia>__tomar_browser_vcs,...`). Si no, frenar: el change requiere el release publicado
- [x] 1.2 Resolver la pregunta abierta del design (D4): en `jk3-DESARROLLO`, con ok del desarrollador, crear un browser de prueba `NO_USAR_PRUEBA_DEP` con `crear_browser` y mirar si aparece en `listar_browsers_tomados_vcs`. Anotar en el design cómo llega a la central un objeto creado por el change (tomado en local o no) y ajustar D4 y el requirement de `jkmate-apply` si hace falta

## 2. Skill `jkmate-dep-checkout`

- [x] 2.1 Crear `.claude/skills/jkmate-dep-checkout/SKILL.md` con frontmatter (name, description con los triggers "tomá / enviá / subí / liberá el webservice o browser X" y la diferencia con `jkmate-form-checkout`) y la sección 0 "Siempre": ToolSearch de las tools (ADA ≥ 1.11.0, sin otra vía), buscar para obtener el código (elegir si hay varios), y que la búsqueda no decide la toma (D2)
- [x] 2.2 Secciones Tomar, Enviar y Liberar con sus confirmaciones (D3, D7) y qué hacer con cada respuesta: tomado por otro, no existe, no lo tenés tomado, liberación parcial, falta el token (remitir a ConfiguradorADAVFS o al IDE). Reutilizar el criterio de ok de `_shared/vcs-formularios.md` §6 con un puntero, sin copiarlo
- [x] 2.3 Guardrails: un ok por operación, sin solicitar (no existe), nunca otra vía, reportes y funciones externas fuera del agente. Verificar leyendo el skill completo contra `specs/flujo-agente/checkout-dependencias/spec.md`

## 3. Skills existentes

- [x] 3.1 `_shared/vcs-formularios.md`: en la §6, que el criterio de ok vale también para `jkmate-dep-checkout`; debajo de la tabla de tools, una línea que remita al skill nuevo para webservices y browsers. Verificar releyendo
- [x] 3.2 `jkmate-form-checkout/SKILL.md`: guardrail "Solo formularios" → tomar, enviar solos o liberar webservices y browsers va por `jkmate-dep-checkout`; reportes y funciones externas siguen fuera del agente. Verificar con `grep -n "ADA-JK3-CLI" .claude/skills/jkmate-form-checkout/SKILL.md` (solo para reportes y funciones externas, si queda)
- [x] 3.3 `jkmate-apply/SKILL.md`: antes de la primera task que modifica un webservice o browser existente, ofrecer tomarlo (D4); no para los creados por el change; si declina, seguir y mencionarlo al cerrar. Verificar releyendo junto a la sección de formularios no montados
- [x] 3.4 `jkmate-archive/SKILL.md`: paso 8.2 después de 8.1 (D5), con la línea para cuando faltan las tools. Verificar releyendo §8.1 y §8.2

## 4. `CLAUDE.md`, `README.md` y `tools/setup-entorno.ps1`

- [x] 4.1 `CLAUDE.md`: `jkmate-dep-checkout` en la lista de skills; en "MCP servers", las tools de dependencias "desde ADA 1.11"; `README.md` si menciona las versiones de ADA para el VCS. Verificar con `grep -n "jkmate-dep-checkout" CLAUDE.md`
- [x] 4.2 `tools/setup-entorno.ps1`: `Aviso` si ADA < 1.11.0 (separado del de 1.9.0, que se mantiene) y sumar a `$permisosVcs` las 4 tools de solo lectura (`buscar_*_disponibles_vcs`, `listar_*_tomados_vcs`). Verificar con `powershell -NoProfile -File tools\setup-entorno.ps1 -SoloVerificar`

## 5. Verificación integrada

- [x] 5.1 `openspec validate ap-skills-vcs-browsers-webservices --strict` sin errores
- [x] 5.2 Prueba en vivo con `jk3-DESARROLLO` (o la instancia que indique el desarrollador), con ok explícito sobre cada operación y objetos de prueba (métodos `NO_USAR_*`, el browser de la 1.2): seguir `jkmate-dep-checkout` para tomar, modificar (`modificar_webservice` / `modificar_browser`), enviar y verificar que la confirmación muestra el efecto y que no ofrece liberar después; tomar uno que tenga otro desarrollador y ver que informa quién sin reintentar
- [x] 5.3 Ensayo de `jkmate-apply`/`jkmate-archive` sobre un change de prueba que modifique un `NO_USAR_*`: que apply ofrezca tomarlo antes y archive ofrezca enviarlo si sigue tomado. Si no hay un change de prueba, dejar constancia y revisarlo solo leyendo los skills
  - 2026-12-14: 5.2 en vivo sobre jk3-DESARROLLO: tomar/modificar/enviar 111121072 OK (enviado y liberado), enviar 11174124 (creado en 1.2) lo dio de alta en la central, tomar browser 1 rechazado por 100911 sin tocar la local. 5.3: sin change de prueba; revisado leyendo jkmate-apply (webservices y browsers existentes) y jkmate-archive §8.2.

Testing automatizado (Playwright): no aplica, el change no toca formularios.

## Workflow follow-up

- Archivar con `jkmate-archive` (crea `openspec/specs/flujo-agente/checkout-dependencias/spec.md`).
