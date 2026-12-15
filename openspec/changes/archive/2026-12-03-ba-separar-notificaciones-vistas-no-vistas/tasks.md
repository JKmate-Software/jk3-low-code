## 1. Separar grupos vistos/no vistos (BD + JS)

> Revisión post-feedback del desarrollador (sesión de apply 2026-12-03): la corrección original
> (contar solo `VISTA = 0` dentro de un único grupo mezclado) no alcanza -- el grupo en sí debe
> separarse en dos filas (nuevos/vistos), y el conteo lo calcula el SP, no JS con `.filter()`. Ver
> proposal.md (Why/What Changes/Impact) y specs/notificaciones/grilla-notificaciones-agrupadas/spec.md
> actualizados en la misma sesión.

- [x] 1.1 Escribir en `db-scripts/notificaciones-mensaje-ticket/pendientes/agregar_cant_grupo_notif.sql`
      el `CREATE OR ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET` agregando una columna de salida
      `CANT_GRUPO INTEGER`, calculada con `COUNT(*) OVER (PARTITION BY N.COD_RECLAMO, N.TIPO_NOTIF, N.VISTA)`,
      en AMBAS ramas del `IF (:P_INCLUIR_VISTAS = 1)` (la que incluye vistas y la que no) -- sin tocar
      el resto del contrato (parámetros, demás columnas, orden). Mostrar el script completo al
      desarrollador y esperar su confirmación explícita antes de ejecutarlo (ningún DDL se corre sin
      esa confirmación, sin importar que el change en general ya esté aprobado).
- [x] 1.2 Con la confirmación explícita en mano: ejecutar el script (si hay forma de hacerlo, ej.
      `query_database`) o pedirle al desarrollador que lo corra manualmente. Recién cuando esté
      aplicado (por el agente o confirmado por el desarrollador), mover el archivo a
      `db-scripts/notificaciones-mensaje-ticket/aplicados/` con prefijo `AAAAMMDD-`.
      El desarrollador confirmó haberlo corrido manualmente -- movido a
      `aplicados/20261203-agregar_cant_grupo_notif.sql`.
- [x] 1.3 En `eventos/170771189-FORM_SCRIPTS.js`, cambiar la clave de agrupamiento de
      `notifAgruparPorTicketYTipo` para que, cuando `TIPO_NOTIF` sea 1, 5 o 6, incluya `VISTA` en la
      clave (`COD_RECLAMO + "|" + TIPO_NOTIF + "|" + VISTA`), separando en dos grupos un ticket con
      novedades mezcladas vistas/no vistas. El resto de los `TIPO_NOTIF` (2, genéricos) sigue
      agrupando solo por `COD_RECLAMO + "|" + TIPO_NOTIF`.
      **Revisión post-feedback 2026-12-03 (2da vuelta)**: el desarrollador reportó que tipo 5/6
      ("asignación"/"agenda") seguía agrupando sin separar por VISTA tras la 1ra vuelta de este fix
      -- confirmó extender el mismo criterio de separación a esos dos tipos (sin contador nuevo para
      ellos, solo separar en dos filas con el texto ya existente). proposal.md/specs actualizados en
      la misma sesión. El SP no necesitó un segundo script: `CANT_GRUPO` ya se calculaba para todas
      las filas sin condicionar por tipo.
- [x] 1.4 En `notifTextoGrupo` (caso `tipoNotif === 1`, rama agrupada), reemplazar el conteo
      client-side (`grupo.notifs.length` o cualquier `.filter()`/`.length` sobre `grupo.notifs`) por
      el campo `CANT_GRUPO` que ya trae cada notificación del grupo (son todas del mismo grupo tras
      1.3, así que `grupo.notifs[0].CANT_GRUPO` alcanza). Bifurcar el texto según el `VISTA` del
      grupo: `VISTA = 0` → "Tenés `<b>`CANT_GRUPO`</b>` mensajes nuevos en el ticket" (formato ya
      existente); `VISTA = 1` → "Tenés `<b>`CANT_GRUPO`</b>` mensajes vistos en el ticket" (formato
      nuevo). El criterio de "es grupo" (rama agrupada vs. individual, usado también para la
      flechita/detalle expandible en `notifArmarFilaGrilla`) sigue basado en
      `grupo.notifs.length > 1` del grupo YA separado por `VISTA`, sin tocar ese criterio en sí.
- [x] 1.5 Verificar manualmente contra el caso de ejemplo de la tarea: un ticket con 13
      notificaciones de tipo "mensaje nuevo" vistas + 1 no vista debe mostrar DOS filas: "Tenés 1
      mensajes nuevos en el ticket" y "Tenés 13 mensajes vistos en el ticket" -- nunca una sola fila
      con "Tenés 14 mensajes nuevos" (confirmación del desarrollador, con captura antes/después).
      Confirmado por el desarrollador en la instancia real.

## 2. Selector de vista "Todas"/"No leídas"

- [x] 2.1 Con `crear_control`, agregar debajo del título de `abm/notificaciones` un control HTML
      (`ID` sugerido `SELECTOR_VISTA_NOTIF`) con el mismo markup/clases
      `.selector-mostrar-grupo`/`.selector-mostrar-btn` que usa `misTicketsInterno` (ver
      `selector-mostrar-abiertos-cerrados`/`selector-solapas-vista` de `170421179-misTicketsInterno`
      como referencia de estructura), con dos botones: uno con `data-mostrar="todas"` y clase
      `active` por defecto, otro con `data-mostrar="no-leidas"`.
- [x] 2.2 Con `crear_evento_control`, dar de alta el evento de click del selector (handler delegado
      por clase, mismo patrón que `btn-toggle-dropdown-notif` ya usado en este formulario) que
      alterna la clase `active` entre ambos botones y guarda el estado vigente en una variable de
      módulo nueva (ej. `soloNoVistasNotif`, booleano).
      **Desviación de implementación** (ver nota de la sesión de apply): los botones viven como HTML
      crudo dentro de `TEXTO` del control HTMLBOX, no como controles clickeables propios -- no hay
      ningún `controlId` de botón al que atar `crear_evento_control`. Se implementó como handler
      delegado directo en `FORM_SCRIPTS.js` (`$(document).on('click.notifSelectorVista', ...)`),
      exactamente el mismo patrón que `btn-toggle-dropdown-notif` ya usa en este mismo archivo (que
      tampoco usa `crear_evento_control`) -- cumple el comportamiento pedido por la task.
- [x] 2.3 En `notifArmarParametrosDestino`, cambiar `P_INCLUIR_VISTAS` de fijo `1` a
      `soloNoVistasNotif ? 0 : 1`, preservando el resto de los parámetros de filtro ya vigentes
      (`P_TIPOS_NOTIF`, `P_COD_RECLAMO`, rango de fechas).
- [x] 2.4 El handler del click del selector SHALL invocar `notifCargarGrilla()` después de actualizar
      `soloNoVistasNotif`, para recargar la grilla vía `WebserviceJKMT.Ejecutar` con el nuevo valor
      de `P_INCLUIR_VISTAS` -- nunca un filtro client-side sobre las filas ya pintadas.
- [x] 2.5 Compilar con `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío (releer
      `form.json`/`form.html` buscando el `ID` del nuevo control) que el selector quedó persistido.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/notificaciones.spec.js`, agregar un caso que mockee
      `PROC_LIST_NOTIF_MSJ_TICKET` con un ticket de tipo "mensaje nuevo" con notificaciones mixtas
      (vistas + no vistas, incluyendo `CANT_GRUPO` ya calculado en el mock) y valide que la grilla
      muestra DOS filas separadas: una "Tenés N mensajes nuevos en el ticket" (con las no vistas) y
      otra "Tenés M mensajes vistos en el ticket" (con las vistas) -- nunca una sola fila con el
      total mezclado. Agregar también un caso equivalente para tipo 5/6 (asignación/agenda): ticket
      con una asignación vieja vista y una reasignación nueva no vista -- la grilla debe mostrar DOS
      filas (una por VISTA), no una sola con el texto de la más reciente tapando la otra.
- [x] 3.2 Agregar un caso que verifique el selector "Todas"/"No leídas": arranca en "Todas", al hacer
      click en "No leídas" la grilla se recarga mostrando solo filas con notificaciones no vistas, y
      al volver a "Todas" reaparecen también las vistas.
      Las 22 pruebas de `notificaciones.spec.js` corrieron y pasaron (1 falló por timeout de
      login/navegación -- flaky, no relacionado a este change -- y pasó al reintentarse sola).

## 4. Verificación manual

- [x] 4.1 Validar visualmente (captura) que el selector respeta el estilo de
      `.selector-mostrar-grupo`/`.selector-mostrar-btn` de `misTicketsInterno` (fondo gris, botón
      activo con `box-shadow`), sin romper el layout del encabezado de `abm/notificaciones`
      (confirmación del desarrollador).
      Confirmado por el desarrollador en la instancia real.
