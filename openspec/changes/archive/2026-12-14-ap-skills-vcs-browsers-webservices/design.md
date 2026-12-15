## Context

Ver proposal.md (Why). El comportamiento de las tools está documentado en ada-vfs:
`openspec/changes/archive/2026-12-12-mcp-vcs-browsers-webservices/` (spec
`openspec/specs/vcs-browsers-webservices-mcp/spec.md`) y en la skill que ADA sirve dentro de cada
formulario montado, `skills/vcs_browsers_webservices.md`. Resumen de lo que importa para los skills:

| Tool | Hace | Rechaza (`exitoso: false`, sin tocar nada) si… |
|---|---|---|
| `buscar_*_disponibles_vcs(filtro)` | Busca en local y central; da el código | — (solo lectura) |
| `tomar_*_vcs(cod)` | Copia la central sobre la local y marca tomado | Lo tiene otro en la central (dice quién), no existe, o la central no responde |
| `enviar_*_vcs(cod)` | Sube cabecera y parámetros y libera | No lo tenés tomado en la instancia |
| `liberar_*_vcs(cod)` | Libera sin subir | No lo tenés tomado en la instancia |
| `listar_*_tomados_vcs(filtro?)` | Lo tomado por el desarrollador en la instancia | — (solo lectura) |

Parámetros: `codMetodoWebservice` / `codFormularioBrowser` (enteros). Sin `VcsWsApiKey`/`VcsWsApiSecret`
todas responden un error que remite a ConfiguradorADAVFS. La versión que leen los skills y
`setup-entorno.ps1` es la del release (`ada-release.json`), 1.11.0.

## Goals / Non-Goals

**Goals:**
- Que el agente tome un webservice o browser existente antes de modificarlo y lo suba al terminar, sin
  salir de `jk3-<Instancia>`.
- Que ninguna de estas operaciones corra sin un ok explícito, como las de formularios.

**Non-Goals:**
- Reportes web y funciones externas: ADA no los expone en `jk3-<Instancia>`.
- Impedir `modificar_webservice`/`modificar_browser` sin toma: es un pendiente de ADA (roadmap); acá el
  skill lo ofrece, no lo impone.
- Cambiar el flujo de formularios (`jkmate-form-checkout`, `jkmate-form-catalogo`).

## Decisions

- **D1. Skill nuevo en vez de extender `jkmate-form-checkout`.** Formularios tienen solicitud,
  aprobación, `ESTADO` calculado por la central y carpetas en `Forms/`; nada de eso aplica acá. Meterlo
  en el mismo skill alarga un archivo que ya es el más largo del flujo y mezcla dos tablas de estados.
  `jkmate-dep-checkout` reutiliza el criterio de ok de `_shared/vcs-formularios.md` (sección 6) en vez de
  copiarlo. Alternativa descartada: un `_shared/vcs-dependencias.md` aparte; con un solo skill que lo
  usa no se justifica.
- **D2. La verificación previa es la propia tool.** En formularios se busca siempre antes porque
  `ESTADO` decide qué ofrecer. Acá `buscar_*_disponibles_vcs` informa la toma según la base local (no
  la central), así que no sirve para decidir; `tomar_*` consulta la central y rechaza sin tocar nada.
  El skill busca solo para obtener el código (o elegir entre varios), y antes de enviar o liberar
  confirma con `listar_*_tomados_vcs` que sea propio (las tools también lo comprueban; el listado sirve
  para mostrarlo en la confirmación).
- **D3. Confirmación de tomar con el riesgo de pisar.** Tomar reemplaza en la base local la cabecera y
  los parámetros por los de la central. La confirmación lo dice siempre; si el desarrollador ya cambió
  ese objeto en local (p. ej. una task anterior del change lo modificó sin tomarlo), se avisa que esos
  cambios se pierden y que conviene anotarlos antes.
- **D4. `jkmate-apply` ofrece tomar solo los existentes.** Antes de la primera task que modifica un
  webservice o browser que ya existía, se ofrece tomarlo. Los creados por el change
  (`crear_webservice_desde_procedure`, `crear_browser`) no se toman: no existen en la central. Cómo
  llegan a la central queda como pregunta abierta (ver abajo) y se verifica en vivo antes de escribir el
  skill.
- **D5. `jkmate-archive` 8.2 después de 8.1.** Enviar un formulario ya sube y libera sus dependencias
  linkeadas tomadas: 8.2 lista lo que **sigue** tomado después de 8.1 (`listar_*_tomados_vcs`) y ofrece
  enviar solo lo que el change modificó (nombrado en `tasks.md`). Lo demás tomado por el desarrollador
  se menciona en una línea, sin ofrecer nada: puede ser de otro trabajo.
- **D6. Versión mínima separada.** Formularios siguen en 1.9.0; dependencias piden 1.11.0. Con ADA
  1.9.x/1.10.x los skills de formularios funcionan igual y `jkmate-dep-checkout` dice en una línea que
  falta actualizar. Nunca otra vía (CLI, SQL) si faltan las tools.
- **D7. Aviso del `CAMPO_TOKEN_ACCESO`.** Antes de enviar un método, el skill lee
  `consultar_parametros_webservice`; si algún parámetro tiene `CAMPO_TOKEN_ACCESO`, la confirmación
  avisa que ese valor no llega a la central (bug del IDE replicado por ADA) y que hay que revisarlo
  después en el IDE. Sin ese campo, no se menciona.

## Risks / Trade-offs

- **[El desarrollador modifica sin tomar]** `jkmate-apply` lo ofrece pero no lo impone, y ADA no lo
  bloquea. → Se acepta: el cambio queda en local, y `jkmate-archive` 8.2 no lo encuentra como tomado;
  el skill lo menciona al cerrar si el change modificó un existente que nunca se tomó.
- **[Buscar muestra libre algo ajeno]** → D2: no se decide con buscar; el rechazo de tomar dice quién lo
  tiene.

## Open Questions

- ~~**Objetos creados por el change**~~ — **Resuelta (task 1.2, 2026-12-14)**: `crear_browser`
  (`NO_USAR_PRUEBA_DEP`, código 11174124, linkeado a 1000010240) lo deja **tomado por el desarrollador
  en la base local** (`listar_browsers_tomados_vcs` lo devuelve, `COD_DESARROLLADOR` 111746) y
  `buscar_browsers_disponibles_vcs` lo muestra con `EXISTE_LOCAL: true`, `EXISTE_VCS: false`. D4 se
  mantiene: no se ofrece tomarlo (ya está tomado y no existe en la central). Llega a la central como
  dependencia tomada de `enviar_formulario_vcs` del formulario linkeado, o con `enviar_*_vcs`; que
  `enviar_browser_vcs` da de alta un objeto que la central no tiene (verificado en la 5.2: el envío de
11174124 lo dejó con `EXISTE_VCS: true` y libre). En
  `jkmate-archive` 8.2 aparece como tomado y nombrado en `tasks.md`, así que se ofrece enviar, salvo
  que ya se haya subido con su formulario en 8.1. Se asume lo mismo para
  `crear_webservice_desde_procedure` (no probado).
