# Tasks

## 1. Reglas comunes (`_shared/vcs-formularios.md`)

- [x] 1.1 Tabla de tools: `enviar_formulario_vcs` = "sube dependencias tomadas, checkin y libera todo"; `liberar_formulario_vcs` = "descarta una toma sin enviar o reintenta una liberación incompleta del envío". Verificar con `grep -n "no libera" .claude/skills/_shared/vcs-formularios.md` (sin resultados)
- [x] 1.2 Sección 1: mínimo ADA ≥ 1.9.0 (release, `ada-release.json`); con 1.8.x avisar una vez que enviar no sube dependencias ni libera, y seguir con el comportamiento anterior (D2). Verificar releyendo la sección
- [x] 1.3 Sección 3, fila "`LIBRE` con la carpeta en `JK3-ADA/Forms/`": quitar "desde la corrección el primer envío lo deja `BLOQUEADO` propio" y dejar el caso como formulario histórico o liberación incompleta. Verificar releyendo la fila
- [x] 1.4 Sección 4: generalizar a "Error de configuración al solicitar o enviar" (enviar con dependencias tomadas también requiere `VcsWsApiKey`/`VcsWsApiSecret`; remitir a ConfiguradorADAVFS, "Configurar VCS de formularios"). Verificar releyendo
- [x] 1.5 Sección 5: sumar enviar a las operaciones tras las que ADA refresca `Forms/`. Sección 6: reemplazar "Enviar y liberar son dos confirmaciones separadas" por "enviar ya libera; liberar después solo ante liberación incompleta, con su propio ok". Verificar releyendo

## 2. `jkmate-form-checkout/SKILL.md`

- [x] 2.1 Frontmatter y paso 0.1: ADA ≥ 1.9.0; párrafo inicial: "enviar publica en la central y libera". Verificar con `grep -n "1\.8" .claude/skills/jkmate-form-checkout/SKILL.md` (sin resultados)
- [x] 2.2 Sección 3, paso 1: el primer envío de un formulario creado lo da de alta y lo libera (sin "BLOQUEADO por vos"). Paso 4: confirmación con el efecto nuevo (dependencias linkeadas tomadas, libera todo, volver a tomar para seguir; conviene enviar al terminar) según D3/D4
- [x] 2.3 Sección 3, pasos 5-6: tras éxito, listar dependencias de la respuesta (o "solo el formulario"), verificar con un listado nuevo que la carpeta ya no esté en `JK3-ADA/Forms/` y no ofrecer liberar; con 1.8.x, ofrecer liberar como antes. Agregar la tabla de fallas (D5) con qué decir y qué ofrecer en cada caso
- [x] 2.4 Sección 4, paso 1: sumar el caso "el envío informó que alguna base no lo liberó". Guardrail "Solo formularios": aclarar que enviar sube las dependencias tomadas linkeadas y que las tools individuales siguen en `ADA-JK3-CLI`. Verificar leyendo el skill completo contra `specs/flujo-agente/checkout-formularios/spec.md` del change

## 3. `jkmate-form-catalogo`, `jkmate-archive`, `jkmate-apply`

- [x] 3.1 `jkmate-form-catalogo/SKILL.md`: versión (≥ 1.9.0) y paso 6 del alta ("el primer envío lo da de alta en la central y lo libera; para seguir editándolo hay que volver a tomarlo, conviene enviarlo terminado"). Verificar con `grep -n -E "BLOQUEADO por el desarrollador|1\.8" .claude/skills/jkmate-form-catalogo/SKILL.md` (sin resultados)
- [x] 3.2 `jkmate-archive/SKILL.md` §8.1: ofrecer solo enviar (ya libera); liberar solo ante liberación incompleta. Verificar releyendo §8.1
- [x] 3.3 `jkmate-apply/SKILL.md`: revisar la referencia "ADA < 1.8.0" (sigue siendo el umbral de "faltan las tools"; dejarla si es correcta). Verificar releyendo la línea

## 4. `CLAUDE.md` y `tools/setup-entorno.ps1`

- [x] 4.1 `CLAUDE.md` (y `README.md`, misma mención de versión): "ADA ≥ 1.8.1" → "ADA ≥ 1.9.0" en la sección de skills y en MCP servers; "`jkmate-archive` para enviar y liberar los que siguen tomados" → "para enviar los que siguen tomados (el envío libera)". Verificar con `grep -n "1\.8\.1" CLAUDE.md` (sin resultados)
- [x] 4.2 `tools/setup-entorno.ps1`: umbral del `Ok`/`Aviso` de versión a 1.9.0, texto del aviso y comentario (enviar sube dependencias y libera); actualizar el `.SYNOPSIS`/`.DESCRIPTION` si menciona 1.8.1. Verificar con `powershell -NoProfile -File tools\setup-entorno.ps1 -SoloVerificar` (con ADA 1.9.0.13 instalado: sin aviso de versión de VCS)

## 5. Verificación integrada

- [x] 5.1 `grep -rn -i -E "no libera|1\.8\.1|BLOQUEADO por (vos|el desarrollador)" .claude/skills CLAUDE.md tools/setup-entorno.ps1` sin resultados que contradigan el comportamiento de 1.9.0
- [x] 5.2 `openspec validate ap-skills-vcs-enviar-libera --strict` sin errores
- [x] 5.3 Prueba en vivo con `jk3-DESARROLLO` (solo con ok explícito del desarrollador sobre cada operación y un formulario de prueba que tenga tomado): seguir `jkmate-form-checkout` para enviar, confirmar que la confirmación muestra el efecto nuevo, que se informan las dependencias y que la carpeta desaparece de `JK3-ADA/Forms/` sin ofrecer liberar. Si el desarrollador no tiene un formulario de prueba, dejar constancia y no enviar ninguno real

Testing automatizado (Playwright): no aplica, el change no toca formularios.

## Workflow follow-up

- Archivar con `jkmate-archive` (sincroniza `flujo-agente/checkout-formularios` y `flujo-agente/catalogo-formularios`).
