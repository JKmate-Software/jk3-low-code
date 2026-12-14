---
name: jkmate-form-checkout
description: >-
  Solicitar autorización, tomar, enviar y liberar formularios del VCS de JK3 (jk3-<Instancia>, ADA ≥
  1.9.0), con ok por operación. Usar ante "tomá / solicitá / enviá / subí / liberá el formulario X" o
  "checkout / checkin de X", aunque no se nombre. Buscar, inspeccionar o crear: jkmate-form-catalogo.
---

Operaciones que afectan a otros: solicitar le llega a un aprobador, tomar bloquea el formulario,
enviar publica en la central (con las dependencias que tenés tomadas) y libera todo, y liberar
descarta lo no enviado. Las reglas comunes (tools disponibles,
buscar antes, tabla de `ESTADO`, carpetas, criterio de ok) están en `_shared/vcs-formularios.md`:
leelo antes de la primera operación.

## 0. Siempre

1. Verificá que estén las tools (`_shared/vcs-formularios.md`, sección 1). Si faltan, avisá que hace
   falta ADA ≥ 1.9.0 y terminá. Si están pero la versión es 1.8.x, seguí con el aviso de esa sección.
2. Identificá el formulario con `buscar_formulario_vcs` (sección 2): si hay más de uno, pedí elegir;
   si no hay ninguno, pedí otro filtro.
3. Seguí con la operación pedida. Ante `BLOQUEADO` por otro, en cualquier operación: informá
   `TOMADO_POR` y `FECHA_CHECKOUT`, ofrecé inspeccionarlo (`tomar_formulario_inspeccion`, ver
   `jkmate-form-catalogo`) y no llames ninguna tool de checkout.

Contexto para el `motivo` y la `descripcion`: el change de OpenSpec activo en la conversación (y su
`proposal.md`: **Tarea JKmate** / **Ticket**), o la tarea o el ticket que mencione el desarrollador.
Si no hay ninguno, preguntá qué se va a hacer (o qué se hizo) en una línea.

## 1. Solicitar

Cuando el `ESTADO` es `LIBRE` o `SOLICITUD RECHAZADA` (por pedido directo o porque se pidió tomar).

1. Armá el `motivo`: qué se va a hacer en el formulario y por qué, citando el change, la tarea
   (`T#<n>`) o el ticket (`#<n>`) si los hay. Una o dos oraciones, en el lenguaje del negocio. Ej.:
   `Change ap-reasignar-por-lote (tarea #6459): agregar la reasignación por lote de artículos.` Con
   `SOLICITUD RECHAZADA`, mostrá el motivo del rechazo si la búsqueda lo trae y armá uno nuevo.
2. Confirmación (sección 6 del compartido):

   ```
   Solicitar autorización para tomar — jk3-<Instancia>
   Formulario: <cod> <PROCESO> (<NOMBRE>) — estado actual: <ESTADO>
   Motivo: <motivo>
   Efecto: crea una solicitud en la central que un aprobador acepta o rechaza. No toma el formulario.
   ¿Solicito?
   ```

3. Con el ok: `solicitar_formulario_vcs(formId, motivo)`. Si falla por `VcsWsApiKey`/`VcsWsApiSecret`,
   sección 4 del compartido. Otro error: mostralo textual y pará.
4. Según la respuesta (o una búsqueda nueva si no es clara):
   - **Pendiente:** "Quedó pendiente. Avisale a los aprobadores por la mensajería interna (ADA no los
     notifica) y, cuando la aprueben, pedime tomar `<cod>`." No tomes ni consultes la aprobación.
   - **Aprobada** (solicitante admin): ofrecé tomar con su propia confirmación (paso 2.3).

## 2. Tomar

1. Leé el `ESTADO` de la búsqueda (tabla de la sección 3 del compartido):
   - `LIBRE` / `SOLICITUD RECHAZADA`: explicá que hace falta autorización y ofrecé solicitar (paso 1).
     No llames `tomar_formulario_vcs`.
   - `SOLICITUD PENDIENTE`: informá que espera aprobación. No solicites ni tomes.
   - `BLOQUEADO` propio: ya es tuyo; indicá `JK3-ADA/Forms/<cod>-<nombre>/`. No lo vuelvas a tomar.
   - `SOLICITUD APROBADA`: seguí.
   - Otro valor: mostralo tal cual y pará.
2. Si la carpeta `JK3-ADA/Forms/<cod>-*` ya existe en este checkout, avisá en la confirmación que el
   checkout completo pisa la versión local con la de la central.
3. Confirmación:

   ```
   Tomar — jk3-<Instancia>
   Formulario: <cod> <PROCESO> (<NOMBRE>) — estado: SOLICITUD APROBADA
   Efecto: checkout completo; queda tomado en la central y en la base local, y nadie más lo puede
   tomar hasta liberarlo.
   ¿Lo tomo?
   ```

4. Con el ok: `tomar_formulario_vcs(formId)`. Si rechaza, mostrá el mensaje textual (dice qué falta) y
   pará.
5. Verificá con un listado nuevo que exista `JK3-ADA/Forms/<cod>-<nombre>/` (sección 5 del compartido)
   antes de decir que quedó tomado. Recordá leer su `AGENTS.md` antes de tocar nada adentro.

## 3. Enviar

1. El `ESTADO` tiene que ser `BLOQUEADO` propio (con la carpeta en `JK3-ADA/Forms/`), o un
   formulario creado acá que la central todavía no conoce (búsqueda vacía y carpeta en `Forms/`): el
   primer envío lo da de alta en la central y lo libera, como cualquier envío (paso 6 del alta en
   `jkmate-form-catalogo`). Si no, explicá que solo se envía un formulario tomado en esta instancia y
   pará.
2. **Compilación:** si en la sesión hubo cambios estructurales o de eventos sobre ese formulario y el
   último `compilar_y_previsualizar` no fue posterior con `exitoso: true`, ofrecé compilar primero (regla
   de compilación de `CLAUDE.md`). Si compila con error, pará: no se envía un formulario que no compila
   sin que el desarrollador lo pida explícitamente.
3. Armá la `descripcion`: qué cambió en el formulario y por qué, citando el change, la tarea o el
   ticket si los hay. Ej.: `Change ap-asientos-fecha-corte (tarea #6459): filtro por fecha de corte en
   la grilla de asientos.` Si no sabés qué se hizo (no hubo cambios en la sesión), preguntalo.
4. Confirmación:

   ```
   Enviar a la central — jk3-<Instancia>
   Formulario: <cod> <PROCESO> (<NOMBRE>)
   Descripción: <descripcion>
   Efecto: sube primero los webservices, browsers y reportes linkeados al formulario que tengas
   tomados, después el formulario (quedan para todos los desarrolladores), y LIBERA el formulario y
   esas dependencias en la central y en la local. Deja de aparecer en JK3-ADA/Forms/; para seguir
   editándolo hay que volver a tomarlo. Conviene enviar cuando terminaste con el formulario.
   ¿Lo envío?
   ```

   No listes dependencias candidatas: solo se suben las que tenés tomadas, y eso lo resuelve ADA. Con
   ADA 1.8.x el efecto es el anterior: sube solo el formulario y no lo libera.
5. Con el ok: `enviar_formulario_vcs(formId, descripcion)`. Si falla, tabla de abajo.
6. **Éxito:** informá el envío y listá cada dependencia de la respuesta (`datos.dependencias`: tipo,
   código, nombre, resultado); si no trae ninguna, decí que se subió solo el formulario. En el primer
   envío de un formulario creado acá, aclará que quedó dado de alta en la central. Verificá con un
   listado nuevo que `JK3-ADA/Forms/<cod>-<nombre>/` ya no esté (sección 5 del compartido) y recordá
   que para volver a modificarlo hay que tomarlo (paso 2; la aprobación suele seguir vigente). **No
   ofrezcas liberar.** Con ADA 1.8.x (no libera): ofrecé liberar solo como opción, en una pregunta
   aparte (paso 4).

**Fallas al enviar** (mostrá siempre el mensaje textual; no reintentes ni envíes las dependencias por
otra vía):

| Mensaje | Qué quedó | Qué ofrecer |
|---|---|---|
| `No se envió el formulario: falló el <tipo> <nombre> (<código>): …` | Las dependencias que el mensaje da como subidas quedaron en la central y liberadas; la que falló y las siguientes no; el formulario **no** se subió y sigue tomado | Corregir lo que dice el error y volver a enviar (con confirmación nueva). Las ya liberadas no se vuelven a subir: si hay que tocarlas de nuevo, retomarlas con `jkmate-dep-checkout` (webservices y browsers) o desde el IDE (reportes) |
| `No se envió nada: el formulario tiene N dependencia(s) tomada(s) por vos (…) y para subirlas falta configurar el webservice VCS con token …` | Nada; sigue todo tomado | Sección 4 del compartido (al enviar) |
| `No se envió nada: no se pudo averiguar qué dependencias del formulario tenés tomadas (…)` | Nada; sigue todo tomado | Reintentar una vez más tarde (con ok); si sigue, avisar con el error. No enviar el formulario solo |
| `… Formulario enviado a la central, pero no quedó liberado del todo: …` | El contenido ya está en la central; alguna base lo sigue teniendo tomado (el mensaje dice cuál) | Ofrecer reintentar la liberación (paso 4, con su confirmación) |
| Otro error | Lo que diga el mensaje | Mostralo y pará |

## 4. Liberar

1. El `ESTADO` tiene que ser `BLOQUEADO` propio, o uno de estos casos con la carpeta en
   `JK3-ADA/Forms/` (indicalo en la confirmación):
   - `LIBRE`: formulario dado de alta en la central antes de su corrección (quedaba libre en la central
     y tomado en la local); liberar deja las dos bases consistentes.
   - Búsqueda vacía: formulario creado acá y nunca enviado; existe solo en la local.
   - El envío recién informó que el formulario se subió pero alguna base no lo liberó: liberar
     termina de soltarlo. No hay cambios sin enviar (el paso 2 no aplica).

   Si no, informá el estado y pará.
2. **Cambios sin enviar:** si en la sesión hubo cambios sobre el formulario posteriores al último
   envío (o nunca se envió), advertí que liberar los deja fuera de la central y ofrecé enviar primero
   (paso 3). Si no podés saberlo (cambios de otra sesión), preguntá.
3. Confirmación:

   ```
   Liberar — jk3-<Instancia>
   Formulario: <cod> <PROCESO> (<NOMBRE>)
   Efecto: suelta el formulario en la central y en la local SIN enviar; lo que no se envió no llega a
   la central. Deja de aparecer en JK3-ADA/Forms/.
   ¿Lo libero?
   ```

4. Con el ok: `liberar_formulario_vcs(formId)`. Es exitoso solo si libera en la central y en la local;
   si falla en una, el mensaje dice cuál quedó liberada y `Datos` trae `liberaCentral`/`liberaLocal`.
   Siempre verificá con un listado nuevo de `JK3-ADA/Forms/` (ADA lo refresca también ante un fallo
   parcial):
   - **Las dos liberadas:** la carpeta ya no está.
   - **Nunca enviado** (búsqueda vacía en el paso 1) y `liberaLocal` OK con la central fallida: es
     esperable, la central no lo tiene. Informalo como liberado, aclarando el motivo.
   - **Cualquier otro resultado parcial:** no digas "liberado". Mostrá el mensaje tal cual, decí qué
     base sigue teniéndolo tomado y sugerí revisarlo en la central con `buscar_formulario_vcs`.

## Guardrails

- Ninguna de las cuatro operaciones corre sin `buscar_formulario_vcs` inmediatamente antes y sin el ok
  de la sección 6 del compartido.
- `tomar_formulario_vcs` solo con `SOLICITUD APROBADA`. Nunca solicitar y tomar en un solo paso.
- Sin polling de aprobaciones, y sin aprobar ni rechazar solicitudes desde el agente.
- Nunca otra vía (CLI, SQL, interfaz de ADA) si faltan las tools o una tool falla.
- Solo formularios: enviar sube además los webservices, browsers y reportes linkeados que el
  desarrollador tiene tomados. Tomar, enviar solos o liberar métodos de webservice y browsers va por
  `jkmate-dep-checkout` (ADA ≥ 1.11.0); reportes y funciones externas siguen fuera del agente (IDE de
  JK3 o `ADA-JK3-CLI`).
