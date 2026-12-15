## MODIFIED Requirements

### Requirement: Encabezado y selector de desarrollador
El formulario `abm/dashboardDetallexDesarrollador` SHALL mostrar un breadcrumb y el título
"Dashboard Detalle Por Desarrollador" siguiendo el mismo patrón visual que el resto de los ABM. El
formulario SHALL incluir un combo `COMBO_DESARROLLADOR_JKSEARCH` pegado a la derecha, a la altura
del título, que SOLO SHALL renderizarse (sin ocupar espacio en el layout) cuando
`_usuario.ES_ADMIN = 1`. Cuando el combo se renderiza, SHALL poblarse con el listado real de
desarrolladores y SHALL quedar preseleccionado por defecto el desarrollador correspondiente al
usuario actual de la sesión.

#### Scenario: Usuario admin ve el combo de desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN = 1` abre el formulario
- **THEN** el combo `COMBO_DESARROLLADOR_JKSEARCH` se muestra pegado a la derecha, a la altura del
  título, poblado con el listado de desarrolladores, y con el desarrollador del usuario actual
  preseleccionado

#### Scenario: Usuario no admin no ve el combo
- **WHEN** un usuario con `_usuario.ES_ADMIN = 0` abre el formulario
- **THEN** el combo `COMBO_DESARROLLADOR_JKSEARCH` no se renderiza y no ocupa espacio en el layout

#### Scenario: Cambio de selección en el combo actualiza las stat cards
- **WHEN** un usuario admin selecciona otro desarrollador en `COMBO_DESARROLLADOR_JKSEARCH`
- **THEN** se dispara una llamada a `WebserviceJKMT.Ejecutar()` con el `cod_desarrollador`/
  `cod_usuario` elegido y las stat cards de `HTMLBOX_STAT_CARDS_RESUMEN` se repintan con los datos
  devueltos para ese desarrollador

### Requirement: Stat cards de resumen
El formulario SHALL mostrar 5 stat cards con el estilo estándar del sistema —"Tickets atendidos"
(esta semana), "Tareas del backlog cerradas" (esta semana), "Tiempo de ciclo", "Reaperturas (30
días)" y "Horas cargadas" (horas trabajadas / horas esperadas)— con los valores reales del
desarrollador seleccionado, obtenidos invocando el webservice del stored procedure cuyo nombre
termina en `DASH_X_DES` (recibe `cod_desarrollador`/`cod_usuario` como parámetro). Las horas
mostradas (de tickets y de tareas) SHALL calcularse únicamente en base a los registros de agenda
del desarrollador, nunca de otro campo de horas. Cada stat card SHALL mostrarse con un color propio
según lo que representa (no todas con el mismo color).

#### Scenario: Carga inicial del formulario
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `*_DASH_X_DES` con el
  `cod_desarrollador`/`cod_usuario` preseleccionado, y las 5 stat cards se pintan con los valores
  reales devueltos, cada una con su color distintivo

#### Scenario: Horas cargadas calculadas desde la agenda
- **WHEN** el stored procedure `*_DASH_X_DES` calcula la stat card "Horas cargadas" para un
  desarrollador
- **THEN** el cálculo usa únicamente los registros de agenda de tickets y de tareas de ese
  desarrollador, sin leer ningún otro campo de horas

### Requirement: Sin conexión a datos reales en este alcance
Ningún control del formulario SHALL invocar `WebserviceJKMT.Ejecutar()`, `WebapiJKMT.llamada()`, ni
ningún procedure o webservice nuevo para poblar los gráficos o paneles "Horas por semana", "En que
se fue el tiempo", "Tickets donde es responsable", "Sus tareas del backlog" y "Cumplimiento". Toda
la información mostrada en esos paneles SHALL seguir proviniendo de datos hardcodeados en el
JavaScript/HTML del formulario. Esta restricción NO SHALL aplicar a las stat cards de resumen de
`HTMLBOX_STAT_CARDS_RESUMEN`, que sí consultan datos reales (ver Requirement "Stat cards de
resumen").

#### Scenario: Ningún panel llama a un webservice
- **WHEN** se inspecciona el código de los eventos de los paneles "Horas por semana", "En que se
  fue el tiempo", "Tickets donde es responsable", "Sus tareas del backlog" y "Cumplimiento"
- **THEN** no existe ninguna llamada a `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()`
  asociada a esos paneles
