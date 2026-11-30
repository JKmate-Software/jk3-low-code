## Context

Ver proposal.md (Why). El comportamiento nuevo está documentado en ada-vfs:
`openspec/changes/archive/2026-11-26-enviar-formulario-con-dependencias/` y
`ADA-JK3-FS/Resources/skills/vcs_enviar.md` (mensajes y forma de la respuesta: `datos.dependencias`,
`checkin`, `liberacion`). La versión que leen los skills y `setup-entorno.ps1` es la del release
(`C:\jakemate\ADA_VFS\ada-release.json`, hoy `1.9.0.13`), no la del exe `ADA-JK3-FS` (1.8.0).

## Goals / Non-Goals

**Goals:**
- Que la confirmación de enviar muestre el efecto real (sube dependencias tomadas, libera todo).
- Que el agente no ofrezca liberar algo ya liberado y sepa leer cada falla del envío.

**Non-Goals:**
- Previsualizar qué dependencias están tomadas antes de enviar: no hay tool que liste lo tomado por el
  desarrollador, y consultarlo por SQL sería otra vía fuera del VCS. Se informa lo que devuelve el envío.
- Cambiar las tools de envío individuales de dependencias (siguen en `ADA-JK3-CLI`).
- Cambiar el criterio de ok (un ok por operación).

## Decisions

- **D1. Versión por release, no por exe.** Los skills ya usan `ada-release.json` (1.8.1 = release
  anterior). El mínimo pasa a 1.9.0. Alternativa descartada: detectar el comportamiento por la
  descripción de la tool; es frágil y no está a mano del agente.
- **D2. Fallback con 1.8.x en lugar de bloquear.** Con 1.8.x las tools existen y funcionan con el
  comportamiento viejo: se avisa una vez y, después de enviar, se ofrece liberar como antes. Bloquear
  enviar obligaría a actualizar en medio de un archive. El fallback es un renglón en el skill, no una
  rama completa.
- **D3. La confirmación describe el efecto en genérico.** No lista dependencias candidatas (ni siquiera
  de `dependencias/dependencias.json`), porque solo se suben las tomadas y eso el agente no lo sabe;
  listar linkeadas no tomadas confundiría. El detalle real llega en la respuesta y se informa.
- **D4. Recomendar enviar al terminar.** Como enviar libera, enviar a mitad del trabajo obliga a
  volver a tomar (la aprobación sigue vigente, pero es otra operación con ok). La confirmación lo dice
  en una línea; `jkmate-apply` no cambia (ya ofrece tomar los formularios no montados al arrancar).
- **D5. Tabla de fallas en el skill.** Los cuatro mensajes de ADA (`No se envió el formulario: falló…`,
  `No se envió nada: … webservice VCS con token`, `No se envió nada: no se pudo averiguar…`,
  `… no quedó liberado del todo`) van como tabla en la sección Enviar de `jkmate-form-checkout`, con
  qué decir y qué ofrecer. Liberar solo se ofrece en el último.
- **D6. Spec por ADDED + REMOVED** para los requisitos cuyo nombre afirma lo contrario ("Enviar no
  libera…", "El primer envío deja el formulario creado tomado"), en vez de MODIFIED con nombre
  desactualizado.

## Risks / Trade-offs

- [El desarrollador envía a mitad del change y pierde la carpeta en `Forms/`] → la confirmación lo
  advierte; volver a tomar con la aprobación vigente.
- [Instancias con 1.8.x conviven un tiempo] → D2; `setup-entorno.ps1` avisa.
- [La falla de dependencia y el browser como dependencia quedaron sin verificar en vivo en ada-vfs] →
  la verificación de este change prueba un envío real solo con ok explícito del desarrollador, sobre un
  formulario de prueba.
