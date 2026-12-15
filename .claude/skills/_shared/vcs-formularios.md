# VCS de formularios desde el agente

Reglas comunes de `jkmate-form-checkout` y `jkmate-form-catalogo`, y de la integración que ofrecen
`jkmate-apply` (al arrancar) y `jkmate-archive` (antes del commit). Todas las tools son del server
`jk3-<Instancia>` (p. ej. `jk3-DESARROLLO`): no hay otro server de VCS.

| Tool | Qué hace | Riesgo |
|---|---|---|
| `buscar_formulario_vcs(filtro)` | Busca en la central por nombre o proceso (parcial) | Solo lectura, sin pregunta |
| `solicitar_formulario_vcs(formId, motivo)` | Pide autorización para tomar; no toma | Le llega a un aprobador |
| `tomar_formulario_vcs(formId)` | Checkout completo: tomado en central y local | Bloquea a otros |
| `enviar_formulario_vcs(formId, descripcion)` | Sube las dependencias linkeadas que tenés tomadas, hace el checkin y **libera todo** (como el IDE) | Publica para todos |
| `liberar_formulario_vcs(formId)` | Suelta el formulario sin enviar, o reintenta una liberación que el envío dejó incompleta | Descarta lo no enviado |

`formId` es el `COD_PROCESO_SISTEMA` como texto. Todos los parámetros son obligatorios.

Métodos de webservice y browsers (tomar, enviar solos, liberar; ADA ≥ 1.11.0): `jkmate-dep-checkout`.

## 1. ¿Están las tools? (ADA ≥ 1.9.0)

Antes de la primera operación de la sesión, verificá con ToolSearch
(`select:mcp__jk3-<Instancia>__buscar_formulario_vcs,mcp__jk3-<Instancia>__solicitar_formulario_vcs,...`)
que existan las tools que vas a usar. Si falta alguna `*_formulario_vcs`:

> El server `jk3-<Instancia>` no trae las tools de VCS de formularios (`<faltantes>`). Actualizá ADA
> a ≥ 1.9.0: instalá el release y reiniciá la sesión. Versión actual: `Get-Content
> "C:\jakemate\ADA_VFS\ada-release.json"`.

Las tools existen desde 1.8.0, pero los skills asumen el comportamiento de 1.9.0 (versión del
release en `ada-release.json`): listado de `Forms/` tras crear, liberar con resultado por base, y
enviar que sube las dependencias tomadas y libera todo. Si están las tools y la versión es 1.8.x, decí
una vez que conviene actualizar a ≥ 1.9.0 (con esa versión enviar no sube las dependencias ni libera)
y seguí; en ese caso, después de un envío exitoso se ofrece liberar como pregunta aparte, como antes.

No intentes otra vía (`ADA-JK3-CLI.exe`, SQL sobre `PROCESOS_SISTEMAS`, la interfaz de ADA por tu
cuenta). Dentro de `jkmate-apply`/`jkmate-archive` alcanza con una línea y el flujo sigue.

## 2. Buscar siempre antes de actuar

Antes de solicitar, tomar, enviar o liberar, llamá `buscar_formulario_vcs` (sin pedir permiso),
aunque ya tengas el código: el estado cambia por fuera de la sesión (aprobaciones, otro desarrollador
que toma o libera). Nunca reutilices el estado de una búsqueda anterior de la sesión.

- **Filtro:** el nombre del formulario sin `abm/` (`reasignar_articulos`) o una parte. Si tenés el
  código, filtrá por el nombre y quedate con la fila de ese `COD_PROCESO_SISTEMA`.
- **Sin resultados:** decilo y pedí otro filtro. Un formulario recién creado con `crear_formulario`
  existe solo en la base local y no aparece en la central (ver `jkmate-form-catalogo`).
- **Más de uno:** mostrá la tabla (código, proceso, nombre, estado, tomado por) y pedí elegir antes de
  seguir. No elijas por parecido.

Campos de cada fila:

- `COD_PROCESO_SISTEMA`: el `formId` de las demás tools.
- `PROCESO` (`abm/<nombre>`) y `NOMBRE` (visible).
- `ESTADO`: lo calcula la central **para el desarrollador configurado en ADA** (ver tabla de abajo).
- `TOMADO_POR`: dueño del checkout, si está `BLOQUEADO`. Comparalo con el desarrollador de la
  instancia: si `ESTADO` es `BLOQUEADO` y la carpeta `JK3-ADA/Forms/<cod>-*` existe en este checkout,
  es tuyo; si no existe la carpeta, tratalo como ajeno y mostrá `TOMADO_POR` tal cual (si dudás,
  preguntá). Vale aunque `TOMADO_POR` sea el mismo desarrollador desde otra instancia: es otra base,
  con otro usuario, y hay que esperar a que esa instancia lo envíe o lo libere.
- `FECHA_CHECKOUT`: desde cuándo está tomado; mostralo siempre junto a `TOMADO_POR`.

## 3. Qué ofrecer según `ESTADO`

| `ESTADO` | Qué hacer |
|---|---|
| `LIBRE` | Hace falta autorización: ofrecé **solicitar** (con motivo). Nunca `tomar_formulario_vcs`. |
| `SOLICITUD PENDIENTE` | Informá que espera aprobación de un admin (mensajería interna). No solicites de nuevo ni tomes. |
| `SOLICITUD APROBADA` | Ofrecé **tomar** (con su confirmación). La aprobación sigue vigente aunque se libere. |
| `SOLICITUD RECHAZADA` | Mostrá el motivo del rechazo si viene y ofrecé **volver a solicitar** con un motivo nuevo. |
| `BLOQUEADO` propio | Ya es tuyo: indicá la carpeta `JK3-ADA/Forms/<cod>-<nombre>/`. No lo vuelvas a tomar. |
| `LIBRE` con la carpeta en `JK3-ADA/Forms/` | Libre en la central y tomado en la local: un envío cuya liberación local falló, o un formulario dado de alta en la central antes de la corrección de `PROC_CHECKIN_FORM`. Ofrecé **liberar** (deja las dos bases consistentes); para seguir editándolo, después solicitar y tomar. |
| `BLOQUEADO` ajeno | Informá `TOMADO_POR` y `FECHA_CHECKOUT`, ofrecé **inspeccionar** (`tomar_formulario_inspeccion`). No solicites ni tomes. |
| Otro valor | Mostralo tal cual y no hagas nada. |

Sin polling: ni el agente ni ADA consultan si una solicitud se aprobó. El desarrollador avisa a los
aprobadores por la mensajería interna y vuelve a pedir tomar cuando le respondan.

## 4. Error de configuración al solicitar o enviar

`solicitar_formulario_vcs`, y `enviar_formulario_vcs` cuando el formulario tiene dependencias tomadas,
necesitan `VcsWsApiKey`/`VcsWsApiSecret` en la configuración de ADA (los provee JakeMate; se cargan
con ConfiguradorADAVFS, opción "Configurar VCS de formularios"). Si falla por eso (el error lo menciona
o remite al Configurador), mostrá el error textual y decí:

- **Al solicitar:**
  > Falta configurar `VcsWsApiKey`/`VcsWsApiSecret` en el Configurador de ADA. Mientras tanto, pedí la
  > autorización desde el IDE de JK3 (botón "Solicitar"); una vez aprobada, la toma se puede hacer
  > desde acá.
- **Al enviar:** no se subió nada (ni dependencias ni formulario) y el formulario sigue tomado. Hay que
  cargar las claves en ConfiguradorADAVFS y volver a enviar, o enviar desde el IDE de JK3. No sugieras
  enviar el formulario solo: sus dependencias tomadas quedarían sin subir.

No reintentes ni pruebes otra vía.

## 5. Carpetas montadas

- **Tomados:** `JK3-ADA/Forms/<cod>-<nombre>/`. **Inspección:** `JK3-ADA/Inspect/<cod>-<nombre>/`.
- **Cómo listarlas:** el Glob no devuelve carpetas (`JK3-ADA/Forms/*` da vacío aunque haya
  formularios montados), y recorrer archivos del VFS es lento. Listá las carpetas con una sola
  llamada de shell, p. ej. en PowerShell
  `Get-ChildItem JK3-ADA\Forms, JK3-ADA\Inspect -Directory -Name` (o `-Filter "<cod>-*"` para uno
  puntual). Estos skills se usan desde la unidad virtual de ADA (`<MountPoint>\<Instancia>`, p. ej.
  `Z:\DESARROLLO`): ahí está `JK3-ADA\`. No asumas letras de unidad (ADA puede montar en `Z:`, `Y:`
  u otra, y el repo real puede estar en `C:`, `D:`, `H:`...): fijate si existe `JK3-ADA\` en el
  directorio de trabajo. Si no existe, la sesión corre en la carpeta real del repo: avisá una vez que
  el skill se usa desde la unidad virtual y listá `<MountPoint>\<Instancia>\JK3-ADA\`, con
  `MountPoint` de `C:\jakemate\ADA_VFS\appsettings.json` y la instancia del server
  `jk3-<Instancia>`. Sin `MountPoint` o sin esa carpeta, preguntale al desarrollador; no recorras
  unidades ni las demás instancias.
- Después de tomar, enviar o liberar (aunque fallen en parte) o `crear_formulario`, ADA refresca
  el listado en la siguiente lectura: verificá con un listado nuevo, sin reiniciar el servicio.
- La inspección es de solo lectura y **se vacía al reiniciar el servicio ADAJK3FS**: decilo al
  inspeccionar y no la uses como copia de trabajo.
- Si una ruta no aparece enseguida, releé una vez; si sigue sin aparecer, reportalo (no reintentes en
  loop).

## 6. Confirmación explícita

Este criterio vale también para `jkmate-dep-checkout` (tomar, enviar y liberar métodos de webservice
y browsers), con el código y nombre del objeto en lugar del `COD_PROCESO_SISTEMA`.

Solicitar, tomar, enviar, liberar y crear se ejecutan solo con un ok explícito sobre una confirmación
que muestre:

- instancia (`jk3-<Instancia>`), `COD_PROCESO_SISTEMA` y nombre;
- la operación y su efecto (a quién afecta: aprobador, otros desarrolladores, la central);
- el texto que se manda (`motivo` al solicitar, `descripcion` al enviar, parámetros al crear).

Vale un ok que nombre la operación o responda a esa confirmación puntual ("sí, tomalo", "enviá el
1234", "dale, liberalo"). **No valen**: la aprobación del change, un "seguí" o "seguí con el change",
un ok dado antes de ver la confirmación, ni un ok sobre una confirmación cuyo texto cambió después
(si el desarrollador corrige el motivo o la descripción, se vuelve a mostrar y se pide ok de nuevo).
Ante un ok genérico, repetí la pregunta y no llames la tool.

Un ok autoriza una operación sobre un formulario. Enviar ya libera (ADA ≥ 1.9.0): después de un envío
exitoso no se pide liberar. Solo si el envío informa que alguna base no lo liberó (o con ADA 1.8.x) se
ofrece `liberar_formulario_vcs`, con su propia confirmación.
