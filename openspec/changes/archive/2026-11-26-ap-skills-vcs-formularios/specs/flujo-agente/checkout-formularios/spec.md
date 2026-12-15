## ADDED Requirements

### Requirement: Versión mínima de ADA para el checkout desde el agente

`tools/setup-entorno.ps1` SHALL emitir un `Aviso` (nunca `Falla`) si `ada-release.json` indica un ADA
anterior a 1.8.1, explicando que hace falta para el checkout desde el agente.
También SHALL agregar `mcp__jk3-<Instancia>__buscar_formulario_vcs` a `permissions.allow` de
`.claude/settings.local.json`. Los skills SHALL detectar que faltan las tools `*_formulario_vcs` en
`jk3-<Instancia>` y pedir que se actualice ADA, sin intentar otra vía.

#### Scenario: Setup con ADA viejo

- **WHEN** el desarrollador corre `tools\setup-entorno.ps1 -SoloVerificar` con ADA 1.7.0 instalado
- **THEN** el script muestra un `Aviso` que pide instalar ADA ≥ 1.8.1 para solicitar, tomar, enviar y liberar desde el agente, y sigue con el resto del setup

#### Scenario: Skill sin las tools

- **WHEN** se pide "tomá reasignar_articulos" y `jk3-DESARROLLO` no expone `solicitar_formulario_vcs` o `tomar_formulario_vcs`
- **THEN** el skill informa que hace falta ADA ≥ 1.8.1 y no intenta tomar por otro medio

### Requirement: Antes de cada operación se verifica el estado en la central

`jkmate-form-checkout` SHALL llamar `buscar_formulario_vcs` de `jk3-<Instancia>` antes de solicitar,
tomar, enviar o liberar, para confirmar el `COD_PROCESO_SISTEMA`, `ESTADO` y `TOMADO_POR`.

#### Scenario: Tomar un formulario tomado por otro desarrollador

- **WHEN** se pide "tomá reasignar_articulos" y `buscar_formulario_vcs` devuelve `100385023` con `ESTADO` `BLOQUEADO` y `TOMADO_POR` de otro desarrollador
- **THEN** el skill informa quién lo tiene y desde cuándo (`FECHA_CHECKOUT`), ofrece inspeccionarlo con `tomar_formulario_inspeccion` y no llama `solicitar_formulario_vcs` ni `tomar_formulario_vcs`

#### Scenario: Nombre ambiguo

- **WHEN** `buscar_formulario_vcs` con el filtro pedido devuelve más de un formulario
- **THEN** el skill muestra la lista (código, proceso, nombre, estado, tomado por) y pide elegir uno antes de seguir

### Requirement: Tomar según el estado de autorización

Ante un pedido de tomar, `jkmate-form-checkout` SHALL decidir por el `ESTADO`: con `LIBRE` o
`SOLICITUD RECHAZADA` SHALL ofrecer solicitar; con `SOLICITUD PENDIENTE` SHALL informar que falta la
aprobación; con `SOLICITUD APROBADA` SHALL ofrecer tomar; con `BLOQUEADO` propio SHALL informar que ya
es suyo. Solo con `SOLICITUD APROBADA` SHALL llamar `tomar_formulario_vcs`.

#### Scenario: Formulario libre

- **WHEN** se pide "tomá reasignar_articulos" y `100385023` está `LIBRE`
- **THEN** el skill explica que hace falta autorización, ofrece solicitarla y no llama `tomar_formulario_vcs`

#### Scenario: Solicitud pendiente

- **WHEN** se pide tomar `100385023` y su `ESTADO` es `SOLICITUD PENDIENTE`
- **THEN** el skill informa que la solicitud espera la aprobación y no llama `solicitar_formulario_vcs` ni `tomar_formulario_vcs`

#### Scenario: Solicitud rechazada

- **WHEN** se pide tomar `100385023` y su `ESTADO` es `SOLICITUD RECHAZADA`
- **THEN** el skill muestra el motivo del rechazo si viene y ofrece volver a solicitar con un motivo nuevo

#### Scenario: Ya tomado por el desarrollador

- **WHEN** se pide tomar `100385023` y está `BLOQUEADO` por el mismo desarrollador
- **THEN** el skill informa que ya es suyo e indica su carpeta en `JK3-ADA/Forms/`, sin volver a tomarlo

### Requirement: Solicitar autorización con motivo

Antes de `solicitar_formulario_vcs`, el skill SHALL armar el `motivo` (obligatorio) con lo que se va a
hacer en el formulario, citando el change, la tarea o el ticket si los hay, y mostrarlo en la
confirmación. Después SHALL informar el resultado: si quedó pendiente, recordar avisar a los
aprobadores por la mensajería interna y volver a pedir tomar cuando respondan; si quedó aprobada,
ofrecer tomar.

#### Scenario: Solicitud pendiente de aprobación

- **WHEN** el desarrollador confirma solicitar `100385023` para el change `ap-reasignar-por-lote` y la respuesta indica que quedó pendiente
- **THEN** el skill informa que hay que avisar a los aprobadores por la mensajería interna, no toma el formulario y no consulta la aprobación por su cuenta

#### Scenario: Aprobación automática

- **WHEN** la respuesta de `solicitar_formulario_vcs` indica que la solicitud ya quedó aprobada
- **THEN** el skill ofrece tomar `100385023`, con su propia confirmación

#### Scenario: Falta configuración para solicitar

- **WHEN** `solicitar_formulario_vcs` falla porque faltan `VcsWsApiKey`/`VcsWsApiSecret`
- **THEN** el skill muestra el error, remite al Configurador de ADA y sugiere solicitar desde el IDE de JK3

### Requirement: Solicitar, tomar, enviar y liberar requieren confirmación explícita

`jkmate-form-checkout` SHALL mostrar, antes de `solicitar_formulario_vcs`, `tomar_formulario_vcs`,
`enviar_formulario_vcs` o `liberar_formulario_vcs`, la instancia, el `COD_PROCESO_SISTEMA`, el nombre y
el efecto de la operación, y SHALL ejecutarla solo con un ok que nombre esa operación. La aprobación de
un change o un "seguí" genérico SHALL NOT contar como ok. Ni `.claude/settings.json` ni lo que escribe
`setup-entorno.ps1` SHALL permitir sin pregunta esas cuatro tools.

#### Scenario: Tomar con ok

- **WHEN** el formulario `100385023` está en `SOLICITUD APROBADA` y el desarrollador responde "sí, tomalo" a la confirmación
- **THEN** el skill llama `tomar_formulario_vcs` con `100385023` y verifica que aparezca `JK3-ADA/Forms/100385023-reasignar_articulos/` antes de informar que quedó tomado

#### Scenario: Ok genérico

- **WHEN** después de mostrar la confirmación de enviar el desarrollador responde "seguí con el change"
- **THEN** el skill vuelve a pedir el ok explícito para enviar y no llama `enviar_formulario_vcs`

### Requirement: Enviar con la descripción de lo que se hizo

Antes de `enviar_formulario_vcs`, el skill SHALL armar la `descripcion` (obligatoria) con lo que se hizo
en el formulario, citando el change de OpenSpec, la tarea o el ticket si los hay, y SHALL mostrarla en
la confirmación para que el desarrollador la apruebe o la corrija.

#### Scenario: Enviar dentro de un change

- **WHEN** se pide enviar `1002011628` al cerrar el change `ap-asientos-fecha-corte` de la tarea 6459
- **THEN** la confirmación muestra una `descripcion` que resume el cambio y menciona `ap-asientos-fecha-corte` y la tarea 6459, y el skill la manda a `enviar_formulario_vcs` solo después del ok

### Requirement: Enviar no libera y liberar avisa sobre cambios sin enviar

Después de `enviar_formulario_vcs` exitoso, el skill SHALL ofrecer liberar como pregunta aparte. Antes
de `liberar_formulario_vcs`, SHALL advertir que los cambios locales no enviados quedan fuera de la
central y ofrecer enviar primero. Antes de enviar, si la última tanda de cambios estructurales no pasó
por `compilar_y_previsualizar` con `exitoso: true`, SHALL ofrecer compilar primero.

#### Scenario: Enviar y luego liberar

- **WHEN** `enviar_formulario_vcs` de `1002011628` devuelve éxito
- **THEN** el skill informa el envío y pregunta si libera `1002011628-ingreso_asientos`, sin liberarlo por su cuenta

#### Scenario: Liberar con cambios sin enviar

- **WHEN** se pide "liberá ingreso_asientos" y en la sesión hubo cambios sobre `1002011628` que no se enviaron
- **THEN** el skill advierte que esos cambios no llegan a la central y ofrece enviar antes de liberar

#### Scenario: Primer envío de un formulario creado

- **WHEN** se envía por primera vez `111741730`, creado en esta instancia con `crear_formulario`, y `enviar_formulario_vcs` devuelve éxito
- **THEN** el skill informa que quedó dado de alta en la central y tomado por el desarrollador en las dos bases, aclara que no hace falta liberarlo para seguir editándolo y ofrece liberar solo como opción

### Requirement: Liberar informa el resultado de cada base

Después de `liberar_formulario_vcs`, el skill SHALL informar qué base quedó liberada y cuál no según
la respuesta, y confirmarlo con un listado nuevo de `JK3-ADA/Forms/`. Si la central falló porque no
tiene el formulario (creado acá y nunca enviado) y la local quedó liberada, SHALL informarlo como
liberado, aclarando el motivo. Cualquier otro resultado parcial SHALL NOT informarse como liberado.

#### Scenario: Liberar un formulario creado y nunca enviado

- **WHEN** se libera `111741727`, creado acá y nunca enviado, y la respuesta dice que se liberó en la base local pero la central falló
- **THEN** el skill informa que quedó liberado en la local, que la central no lo tenía porque nunca se envió, y verifica que la carpeta ya no esté en `JK3-ADA/Forms/`

#### Scenario: Falla parcial inesperada

- **WHEN** se libera `1002011628`, que existe en la central, y la respuesta indica que una de las dos bases falló
- **THEN** el skill muestra el mensaje textual, dice qué base sigue teniéndolo tomado, no informa que quedó liberado y sugiere revisarlo con `buscar_formulario_vcs`

### Requirement: jkmate-apply ofrece solicitar o tomar

`jkmate-apply` SHALL, al arrancar, ofrecer solicitar o tomar (según el `ESTADO`) cada formulario del
change que no esté montado en `JK3-ADA/Forms/`, con las confirmaciones de `jkmate-form-checkout`. Si la
solicitud queda pendiente, SHALL tratar las tasks de ese formulario como bloqueadas. Sin las tools (ADA
< 1.8.0), SHALL avisarlo en una línea y continuar.

#### Scenario: Apply con formulario no montado y libre

- **WHEN** `jkmate-apply` arranca un change sobre `reasignar_articulos`, `JK3-ADA/Forms/100385023-reasignar_articulos/` no existe y el formulario está `LIBRE`
- **THEN** ofrece solicitar autorización para `100385023`, mostrando su estado en la central, y no solicita ni toma sin ok

#### Scenario: Apply con solicitud pendiente

- **WHEN** `jkmate-apply` arranca y un formulario del change está en `SOLICITUD PENDIENTE`
- **THEN** informa que las tasks de ese formulario quedan bloqueadas hasta la aprobación y sigue con las que no dependen de él

### Requirement: jkmate-archive ofrece enviar y liberar

`jkmate-archive` SHALL, antes del commit, ofrecer enviar y liberar los formularios del change que
`buscar_formulario_vcs` muestre tomados por el desarrollador, con las confirmaciones de
`jkmate-form-checkout`. Sin las tools (ADA < 1.8.0), SHALL avisarlo en una línea y continuar.

#### Scenario: Archive con formulario todavía tomado

- **WHEN** `jkmate-archive` cierra un change sobre `ingreso_asientos` y `buscar_formulario_vcs` muestra `1002011628` tomado por el desarrollador
- **THEN** ofrece enviarlo y liberarlo, cada operación con su confirmación, antes de ofrecer el commit
