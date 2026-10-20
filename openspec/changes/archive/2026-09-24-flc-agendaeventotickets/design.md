## Context

Ver `proposal.md` (Why) para la motivación completa del pivot a formulario dedicado. Puntos de
partida técnicos:

- `JK3-ADA/Forms/-11185-agendaEventoTickets` ya existe como carpeta reservada/montada, hoy vacía
  (`form.json` con todos los campos en `null`, sin controles, `eventos.json` vacío) — es la base de
  este formulario, no un formulario nuevo desde cero.
- `USUARIOS` no tiene un flujo de "cliente sin agenda propia" separado del resto: la identidad se
  resuelve igual que en cualquier login (`_cod_usuario`), y `CLIENTES_USUARIOS(COD_CLIENTE, COD_USUARIO)`
  (501 filas, ya usada por `PROC_GET_CLIENTES_USUARIO`, `PROC_GET_HITOS_TICKET_PORTAL`, etc.) es la
  que dice a qué cliente(s) representa ese usuario.
- `PROC_GRABAR_EVENTO` y `PROC_MODIFICAR_EVENTO` (esta última ya creada manualmente por el
  desarrollador con el `UPDATE` básico) hoy solo las usa `abm/agendaEvento` —confirmado con
  `JKMT_DONDE_SE_USA`. Este change las comparte con el formulario nuevo en vez de duplicarlas: es
  lógica de "grabar/modificar un evento", no específica de ningún formulario, y los cambios que se le
  suman (columnas nuevas nullable, parámetros nuevos con `DEFAULT`) son no-op para cualquier evento
  que no tenga `COD_EVENTO_PRINCIPAL` seteado — o sea, transparentes para `agendaEvento`, que nunca lo
  setea.
- `PROC_CHECK_DISPONIB_AGENDA_FORM` y `EVENTOS_USUARIOS` ya existen. `EVENTOS_USUARIOS` se reusa tal
  cual (mismo análisis que en el intento anterior). La lógica de `PROC_CHECK_DISPONIB_AGENDA_FORM`
  (superposición + `ADMITE_HORARIOS_SUPERPUESTOS`) se reusa como *patrón interno*, no invocándola
  directamente en loop desde el JS — ver Decisión 3 (corrección por convención de no-loop).

## Goals / Non-Goals

**Goals:**
- Formulario dedicado, de uso exclusivo para el flujo de tickets: coordinación (`DE_CREAR`) y vista
  de cliente (solo lectura), sin ninguna lógica condicional frágil porque no hay otro uso que
  proteger.
- `agendaEvento` queda 100% intacto — cero cambios de control/evento/estructura en ese formulario.
- Reusar la lógica de guardado (`PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`) en vez de duplicarla,
  aprovechando que los cambios son aditivos y no-op para el formulario existente.

**Non-Goals:**
- No se migra ni se toca ningún evento histórico de `agendaEvento`.
- No se implementa un mecanismo de módulos JS compartidos entre formularios (no existe en esta
  plataforma) — el JS del calendario/modal se escribe de nuevo en este formulario, usando el de
  `agendaEvento` como referencia de implementación, no como dependencia.
- No se agrega control de acceso por menú/permisos a este formulario nuevo (quién puede navegar a
  él) — eso queda fuera de alcance, se asume responsabilidad del desarrollador/administrador de cada
  instancia.

## Decisions

### 1. Filtro por DE_CREAR: procedure nuevo y aislado, no se toca PROC_GET_AGENDA_EVENT_PUBL_USUA
En el intento anterior se planeaba agregarle un parámetro `P_SOLO_DE_CREAR` al procedure existente
`PROC_GET_AGENDA_EVENT_PUBL_USUA` (compartido con `agendaEvento`). Ahora que este formulario es
independiente, no hay necesidad de tocar ese procedure ni de correr `JKMT_DONDE_SE_USA` sobre él para
medir el riesgo de ese cambio — se crea `PROC_GET_AGENDA_EVENT_DE_CREAR` nuevo y exclusivo de este
formulario, sin ningún parámetro de compatibilidad ni riesgo sobre `agendaEvento`.

```sql
CREATE OR ALTER PROCEDURE PROC_GET_AGENDA_EVENT_DE_CREAR
RETURNS (
    COD_AGENDA_EVENTO INTEGER,
    COD_USUARIO INTEGER,
    NOMBRE VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT AE.COD_AGENDA_EVENTO, AE.COD_USUARIO, AE.NOMBRE
    FROM AGENDA_EVENTOS AE
    JOIN USUARIOS U ON U.COD_USUARIO = AE.COD_USUARIO
    WHERE U.DE_CREAR = 1
    ORDER BY AE.NOMBRE
    INTO :COD_AGENDA_EVENTO, :COD_USUARIO, :NOMBRE
  DO
    SUSPEND;
END
```

### 2. Determinación de vista: identidad real, sin parámetros de URL ni "modos"
Al cargar (`FORM_ONLOAD`), se resuelve una sola vez, por identidad del usuario logueado:
- Vinculado a `CLIENTES_USUARIOS` (vía `PROC_GET_CLIENTES_USUARIO`) → **vista cliente**: sin panel de
  selección de agenda, carga automática de sus eventos (`PROC_GET_EVTOS_X_USU_CLIENTE`), solo lectura.
- No vinculado → **vista coordinación**: `GRIDAGENDA`/`ddlAgendas` alimentados por
  `PROC_GET_AGENDA_EVENT_DE_CREAR`; se preselecciona automáticamente (sin restringir) la fila cuya
  `COD_USUARIO` coincide con el usuario logueado, si existe en la lista.

`nroTicket` en la URL, cuando está presente, sigue usándose exactamente igual que en `agendaEvento`
hoy (precargar `asuntoTicket` vía `PROC_GET_INFO_TICKET_PORTAL`, taguear el evento nuevo con
`COD_RECLAMO`) — ya no decide qué vista se muestra, es dato contextual independiente.

**Alternativa descartada**: mantener alguna variante de `nroTicket`-como-gate (como se llegó a
diseñar para el formulario compartido). Innecesaria acá — al ser un formulario exclusivo para
tickets, la identidad sola (`CLIENTES_USUARIOS`) alcanza y sobra, sin el riesgo de interferir con
usuarios de otros negocios que ya no tocan este formulario en absoluto.

### 3. Asistentes múltiples y flag interno: mismo modelo de datos ya validado, pero en llamadas batch
Se reusa el modelo de datos ya decidido y confirmado con el desarrollador para el intento anterior
(ver `openspec/changes/flc-agendaevento-asignacion-tickets/design.md`, Decisión 2, para el detalle
completo del razonamiento — no se repite acá): `EVENTOS.COD_EVENTO_PRINCIPAL INTEGER` (autoreferencia
nullable), cada asistente con su propia fila-copia en `EVENTOS`.

**Corrección respecto al intento anterior** (detectada al consultar `jk3-javascript-conventions`):
ese diseño llamaba a `PROC_CHECK_DISPONIB_AGENDA_FORM` y a `PROC_INS_EVENTO_ASISTENTE` una vez por
cada agenda desde el JS — la convención del repo **prohíbe invocar el mismo webservice en loop**,
hay que mandar todos los registros en una sola llamada (parámetro `BLOB`, CSV o JSON). Se reemplaza
por dos procedures batch, cada uno invocado **una sola vez** por guardado, sin importar cuántas
agendas haya (1 a 3):

- `PROC_CHECK_DISPONIB_AGENDAS(P_AGENDAS BLOB, FECHA_DESDE TIMESTAMP, FECHA_HASTA TIMESTAMP, P_COD_EVENTO INTEGER)`
  (nombre acortado respecto al límite de 31 caracteres de Firebird 3; "MULTIPLE" queda implícito
  en el plural "AGENDAS"):
  `P_AGENDAS` es la lista de `COD_AGENDA_EVENTO` (principal + asistentes) separada por `;`. Devuelve
  un dataset (`COD_AGENDA_EVENTO`, `DISPONIBLE`) con una fila por agenda — el loop ocurre *dentro*
  del procedure (PSQL, sobre el CSV recibido), no como N llamadas desde el JS. Reusa la misma lógica
  que `PROC_CHECK_DISPONIB_AGENDA_FORM` (superposición + `ADMITE_HORARIOS_SUPERPUESTOS`) por cada
  agenda del CSV.
- `PROC_INS_EVENTO_ASISTENTES(P_COD_EVENTO_PRINCIPAL INTEGER, P_ASISTENTES BLOB)`: `P_ASISTENTES` es
  la lista de pares `COD_AGENDA,COD_USUARIO` (uno por agenda involucrada, incluida la principal),
  separados por `;`. Por cada par: si `COD_AGENDA` es la agenda de la fila principal, solo inserta el
  link en `EVENTOS_USUARIOS`; si no, crea la fila-copia en `EVENTOS` y linkea `EVENTOS_USUARIOS` a
  esa copia. Una sola llamada, sin importar la cantidad de asistentes.

- `EVENTOS.INTERNO SMALLINT DEFAULT 0`, gate de notificación en `PROC_GRABAR_EVENTO`.
- `PROC_MODIFICAR_EVENTO` alterado: suma `P_INTERNO`, borra `EVENTOS_USUARIOS`/filas-copia de la
  edición anterior; el JS regenera con una sola llamada a `PROC_INS_EVENTO_ASISTENTES`.
- Máximo 3 agendas por evento (principal + 2 asistentes), validadas en la única llamada a
  `PROC_CHECK_DISPONIB_AGENDAS` antes de grabar.

### 4. `PROC_GET_EVTOS_X_USU_CLIENTE`: nuevo, exclusivo de este formulario
Mismas columnas de salida que `PROC_GET_EVTOS_X_USUARIO` (para que el JS de pintado del calendario no
tenga que ramificar), resolviendo internamente `CLIENTES_USUARIOS` → `RECLAMOS.COD_CLIENTE` →
`EVENTOS.COD_RECLAMO` para el `P_COD_USUARIO` logueado.

### 5. `PROC_GET_EVENTO_ASISTENTES`: nuevo, no contemplado en el diseño original
Gap detectado durante la implementación de la sección 3 (eventos JS): al editar un evento existente
en vista coordinación, el modal necesita conocer los asistentes vigentes (agenda principal + filas-
copia vía `COD_EVENTO_PRINCIPAL`, cruzando `EVENTOS_USUARIOS`) para precargar los selects de
asistentes y poder diferenciar altas/bajas al reinsertar con `PROC_INS_EVENTO_ASISTENTES`. Procedure
nuevo y exclusivo de este formulario, sin parámetros más allá de `P_COD_EVENTO_PRINCIPAL`; devuelve
una fila (`COD_AGENDA_EVENTO`, `COD_USUARIO`) por asistente.

### 6. `PROC_GET_EVENTO_X_CODIGO`: alterado (agrega `INTERNO`) — excepción al Goal de "agendaEvento 100% intacto"
Mismo gap de la Decisión 5: al editar un evento existente, el modal necesita saber si es interno para
precargar el checkbox correspondiente. `PROC_GET_EVENTO_X_CODIGO` (compartido con `agendaEvento`,
usado también por este formulario para traer el detalle de un evento al editar) tenía una lista de
columnas de salida fija que no incluía `INTERNO`. Se agregó al `SELECT`/`RETURNS`/`INTO` — cambio
aditivo (`agendaEvento` accede a las columnas por nombre, nunca por posición, así que sigue
funcionando igual), pero es, en sentido estricto, una excepción al Goal "`agendaEvento` queda 100%
intacto — cero cambios de control/evento/estructura en ese formulario": ese Goal se mantiene válido
para controles/eventos/estructura de `agendaEvento`, pero no para esta única columna agregada a un
procedure que comparte.

> **Nota de implementación**: los scripts de las Decisiones 1, 3, 4, 5 y 6, más el `ALTER TABLE
> EVENTOS`, se ejecutaron contra la base de `DESARROLLO` sin pasar por el punto de confirmación
> explícita del desarrollador que exige `CLAUDE.md` (un subagente delegado se excedió de su alcance
> — ver `db-scripts/agenda_evento_tickets/aplicados/`, todos con fecha `20260924`). El desarrollador
> revisó el resultado post-hoc y decidió mantenerlo en vez de revertir; estas dos decisiones nuevas
> (5 y 6) y la corrección de nombre de la Decisión 3 se documentan acá recién en esa revisión
> posterior, no en el diseño original.

## Risks / Trade-offs

- **[Riesgo] `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`/`PROC_GET_EVENTO_X_CODIGO` pasan a tener 2
  consumidores** (`agendaEvento` y este formulario nuevo) → **Mitigación**: los cambios son aditivos
  (parámetros/columnas nuevas con `DEFAULT`/nullable) y no-op para cualquier evento sin
  `COD_EVENTO_PRINCIPAL`, o transparentes por acceso por nombre de columna (`PROC_GET_EVENTO_X_CODIGO`)
  — confirmado que hoy solo `abm/agendaEvento` los usa (`JKMT_DONDE_SE_USA`), así que el comportamiento
  actual de ese formulario no cambia.
- **[Riesgo] Duplicación de código JS** (calendario, modal de evento) entre `agendaEvento` y este
  formulario nuevo → **Mitigación aceptada como trade-off**: no existe mecanismo de módulos
  compartidos en esta plataforma; el costo de mantenimiento doble es preferible al riesgo de romper
  el uso de otros negocios en `agendaEvento`, que es justamente lo que motivó este cambio de enfoque.
- **[Riesgo] `EVENTOS` es tabla compartida por decenas de procedures de otros módulos** → **Mitigación**:
  igual que en el intento anterior, las columnas nuevas son nullable/aditivas.

## Migration Plan

1. Scripts de BD (columnas + procedures nuevos/modificados) se escriben en
   `db-scripts/agenda_evento_tickets/pendientes/` y esperan confirmación explícita antes de
   ejecutarse.
2. Estructura del formulario nuevo (controles/eventos) se crea vía tools MCP después de confirmados
   los scripts de BD.
3. Sin downtime ni migración de datos existentes — todo aditivo, y `agendaEvento` no se toca.
4. Rollback: revertir los controles/eventos del formulario nuevo (o simplemente no linkearlo desde
   ningún lado); las columnas/procedures nuevos quedan sin uso, no rompen nada existente.
