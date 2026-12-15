---
name: jkmate-dep-checkout
description: >-
  Tomar, enviar y liberar métodos de webservice y browsers del VCS de JK3 (jk3-<Instancia>, ADA ≥
  1.11.0), con ok por operación. Usar ante "tomá / enviá / subí / liberá el webservice (o browser) X",
  "checkout / checkin del método X", aunque no se nombre. A diferencia de los formularios
  (jkmate-form-checkout), no hay solicitud de autorización: se toman directo.
---

Operaciones que afectan a otros: tomar baja la versión de la central (pisa la local) y bloquea el
objeto para los demás, enviar publica en la central y libera, y liberar descarta lo no enviado. El
criterio de ok es el de la sección 6 de `_shared/vcs-formularios.md` (vale igual para métodos y
browsers): leelo antes de la primera operación.

| Método de webservice | Browser | Qué hace |
|---|---|---|
| `buscar_metodos_webservice_disponibles_vcs(filtro)` | `buscar_browsers_disponibles_vcs(filtro)` | Busca en local y central; da el código. Solo lectura |
| `tomar_metodo_webservice_vcs(codMetodoWebservice)` | `tomar_browser_vcs(codFormularioBrowser)` | Copia la central sobre la local y lo marca tomado |
| `enviar_metodo_webservice_vcs(codMetodoWebservice)` | `enviar_browser_vcs(codFormularioBrowser)` | Sube cabecera y parámetros y **libera** |
| `liberar_metodo_webservice_vcs(codMetodoWebservice)` | `liberar_browser_vcs(codFormularioBrowser)` | Libera **sin** subir |
| `listar_metodos_webservice_tomados_vcs(filtro?)` | `listar_browsers_tomados_vcs(filtro?)` | Lo tomado por el desarrollador en esta instancia. Solo lectura |

Los códigos son enteros (`COD_METODO_WEBSERVICE`, `COD_FORMULARIO_BROWSER`), los mismos de
`consultar_webservice_por_codigo`, `modificar_webservice` y `modificar_browser`.

## 0. Siempre

1. **¿Están las tools? (ADA ≥ 1.11.0).** Antes de la primera operación de la sesión, ToolSearch
   `select:mcp__jk3-<Instancia>__tomar_metodo_webservice_vcs,mcp__jk3-<Instancia>__enviar_metodo_webservice_vcs,...`
   con las que vas a usar. Si falta alguna:

   > El server `jk3-<Instancia>` no trae las tools de VCS de webservices y browsers (`<faltantes>`).
   > Actualizá ADA a ≥ 1.11.0: instalá el release y reiniciá la sesión. Versión actual: `Get-Content
   > "C:\jakemate\ADA_VFS\ada-release.json"`.

   Y terminá. Nunca otra vía (`ADA-JK3-CLI.exe`, el server `vcs`, SQL, la interfaz de ADA por tu
   cuenta). Dentro de `jkmate-apply`/`jkmate-archive` alcanza con una línea y el flujo sigue.
2. **Identificar el objeto** con `buscar_*_disponibles_vcs` (sin pedir permiso), con el nombre o una
   parte. Si ya tenés el código, filtrá por el nombre y quedate con esa fila.
   - **Sin resultados:** decilo y pedí otro filtro.
   - **Más de uno:** mostrá la tabla (código, nombre, `EXISTE_LOCAL`, `EXISTE_VCS`) y pedí elegir. No
     elijas por parecido.
   - **`EXISTE_VCS` en false:** existe solo en la local (p. ej. lo creó un change con `crear_browser` /
     `crear_webservice_desde_procedure`, que lo dejan tomado por el desarrollador en la local); no hay
     nada que tomar en la central. Informalo y no llames `tomar_*`. Llega a la central al enviar el
     formulario al que está linkeado o con `enviar_*_vcs` (sección 2).
3. **La búsqueda no decide la toma.** Su `COD_DESARROLLADOR`/`FECHA_HORA_CHECKOUT` refleja la base
   local, no la central: puede venir vacío aunque lo tenga otro. No lo uses para ofrecer o negar
   nada; el chequeo real es la propia `tomar_*` (sección 1). Para saber si es tuyo antes de enviar o
   liberar, usá `listar_*_tomados_vcs`.

Contexto para explicar el efecto: el change de OpenSpec activo en la conversación (y su
`proposal.md`), o la tarea o el ticket que mencione el desarrollador.

## 1. Tomar

1. Si ya figura en `listar_*_tomados_vcs`, es tuyo: decilo y no lo vuelvas a tomar (retomarlo vuelve
   a bajar la central y pisa lo que cambiaste).
2. **Cambios locales sin tomar:** si en la sesión (p. ej. una task anterior del change) ya se modificó
   ese objeto sin tomarlo, la confirmación avisa que esos cambios se pierden y que conviene anotarlos
   antes (o rehacerlos después). Si no podés saberlo, preguntá.
3. Confirmación:

   ```
   Tomar — jk3-<Instancia>
   <Método de webservice | Browser>: <cod> <nombre>
   Efecto: reemplaza en la base local la cabecera y los parámetros (y columnas) por la versión de la
   central, y lo marca tomado por vos: nadie más lo puede tomar hasta que lo envíes o lo liberes.
   [Aviso: los cambios locales hechos sin tomarlo (<cuáles>) se pierden.]
   ¿Lo tomo?
   ```

4. Con el ok: `tomar_*_vcs(cod)`. Según la respuesta:

| Respuesta | Qué hacer |
|---|---|
| `exitoso: true` | Informá que quedó tomado; ya se puede modificar con `modificar_webservice` / `modificar_browser` y sus tools de parámetros y columnas |
| Lo tiene tomado otro desarrollador (el mensaje dice quién) | Mostrá el desarrollador tal cual, decí que la base local no cambió y que hay que pedirle que lo envíe o lo libere. **No reintentes** |
| No existe en la central | Mostralo tal cual; si existe solo en la local, no hay nada que tomar |
| No se pudo consultar la central | Mostralo tal cual; no tomó nada. Reintentar más tarde, con un ok nuevo |
| Falta `VcsWsApiKey`/`VcsWsApiSecret` | Sección 4 |
| Otro error | Mostralo textual y pará |

## 2. Enviar

1. Confirmá con `listar_*_tomados_vcs` que lo tenés tomado. Si no figura: informá que no lo tenés
   tomado en esta instancia y ofrecé tomarlo antes (sección 1, avisando que eso pisa la versión
   local con la de la central). No llames `enviar_*`.
2. Si el objeto está linkeado a un formulario que también tenés tomado y vas a enviar,
   `enviar_formulario_vcs` ya lo sube y libera: mencionalo, y enviá aparte solo si el desarrollador
   lo quiere así.
3. **Método de webservice:** leé `consultar_parametros_webservice`. Si algún parámetro tiene
   `CAMPO_TOKEN_ACCESO` cargado, sumá el aviso a la confirmación (bug del IDE que ADA replica). Si
   ninguno lo tiene, no lo menciones.
4. Confirmación:

   ```
   Enviar a la central — jk3-<Instancia>
   <Método de webservice | Browser>: <cod> <nombre>
   Efecto: sube la cabecera y los parámetros (y columnas) locales a la central, quedan para todos los
   desarrolladores, y LO LIBERA en la central y en la local. Para volver a modificarlo hay que tomarlo
   de nuevo.
   [Aviso: el CAMPO_TOKEN_ACCESO de <parámetros> no llega a la central (bug del IDE de JK3); revisalo
   después en el IDE.]
   ¿Lo envío?
   ```

5. Con el ok: `enviar_*_vcs(cod)`.
   - **Éxito:** informá "enviado a la central y liberado". **No ofrezcas liberar.**
   - **No lo tenés tomado:** igual que el paso 1.
   - **Falla a mitad de camino:** mostrá el mensaje textual (dice qué falló y si sigue tomado por vos o
     ya no figura tomado). Si sigue tomado, corregir y volver a enviar con un ok nuevo.
   - **Falta `VcsWsApiKey`/`VcsWsApiSecret`:** sección 4.

## 3. Liberar

1. Confirmá con `listar_*_tomados_vcs` que lo tenés tomado. Si no figura, informalo y pará: la tool
   tampoco libera nada (así no se suelta algo que tiene otro).
2. **Cambios sin enviar:** si en la sesión hubo cambios sobre el objeto, advertí que liberar los deja
   fuera de la central y ofrecé enviar primero (sección 2). Si no podés saberlo, preguntá.
3. Confirmación:

   ```
   Liberar — jk3-<Instancia>
   <Método de webservice | Browser>: <cod> <nombre>
   Efecto: lo suelta en la central y en la local SIN enviar; la central conserva su versión y lo que
   cambiaste en local no llega a la central.
   ¿Lo libero?
   ```

4. Con el ok: `liberar_*_vcs(cod)`. Con éxito, informá que quedó liberado y que la central conserva su
   versión. Si la respuesta dice que alguna base quedó sin liberar, mostrá el mensaje tal cual, decí
   qué base sigue teniéndolo tomado y **no digas "liberado"**.

## 4. Error de configuración (token)

Todas las tools de esta skill usan el webservice con token de la central. Si responden que falta
`VcsWsApiKey`/`VcsWsApiSecret`, mostrá el error textual y decí:

> Falta configurar `VcsWsApiKey`/`VcsWsApiSecret` en ConfiguradorADAVFS (opción "Configurar VCS de
> formularios"; las claves las provee JakeMate). Mientras tanto se puede tomar y enviar desde el IDE
> de JK3.

No reintentes ni pruebes otra vía.

## Guardrails

- Un ok explícito por operación y por objeto (sección 6 de `_shared/vcs-formularios.md`): no valen la
  aprobación del change, un "seguí", un ok anterior a ver la confirmación ni el ok del archive. Ante un
  ok genérico, repetí la pregunta y no llames la tool.
- No hay solicitud de autorización para métodos ni browsers (no existe la tool ni la pide el IDE): no
  la inventes ni la pidas por mensajería.
- La búsqueda no decide la toma; ante un rechazo de `tomar_*` por otro desarrollador, se informa quién
  y no se reintenta.
- Enviar ya libera: después de un envío exitoso no se ofrece liberar.
- Nunca otra vía (`ADA-JK3-CLI`, el server `vcs`, SQL, interfaz de ADA) si faltan las tools o una tool
  falla.
- Solo métodos de webservice y browsers. Formularios: `jkmate-form-checkout`. Reportes web y funciones
  externas no tienen tools en `jk3-<Instancia>`: siguen fuera del agente (IDE de JK3 o `ADA-JK3-CLI`
  a mano por el desarrollador).
