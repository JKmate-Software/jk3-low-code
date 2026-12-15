## MODIFIED Requirements

### Requirement: Versión mínima de ADA para el checkout desde el agente

`tools/setup-entorno.ps1` SHALL emitir un `Aviso` (nunca `Falla`) si `ada-release.json` indica un ADA
anterior a 1.9.0, explicando que hace falta para el checkout desde el agente.
También SHALL agregar `mcp__jk3-<Instancia>__buscar_formulario_vcs` a `permissions.allow` de
`.claude/settings.local.json`. Los skills SHALL detectar que faltan las tools `*_formulario_vcs` en
`jk3-<Instancia>` y pedir que se actualice ADA, sin intentar otra vía.

#### Scenario: Setup con ADA viejo

- **WHEN** el desarrollador corre `tools\setup-entorno.ps1 -SoloVerificar` con ADA 1.8.1 instalado
- **THEN** el script muestra un `Aviso` que pide instalar ADA ≥ 1.9.0 para solicitar, tomar, enviar y liberar desde el agente, y sigue con el resto del setup

#### Scenario: Skill sin las tools

- **WHEN** se pide "tomá reasignar_articulos" y `jk3-DESARROLLO` no expone `solicitar_formulario_vcs` o `tomar_formulario_vcs`
- **THEN** el skill informa que hace falta ADA ≥ 1.9.0 y no intenta tomar por otro medio

#### Scenario: Tools presentes con ADA 1.8.x

- **WHEN** `jk3-DESARROLLO` expone las tools `*_formulario_vcs` y `ada-release.json` indica 1.8.1
- **THEN** el skill avisa una vez que conviene actualizar a ≥ 1.9.0, porque con esa versión enviar no sube las dependencias ni libera, y sigue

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

#### Scenario: Confirmación de enviar con ADA 1.9.0

- **WHEN** el skill muestra la confirmación para enviar `1002011628`
- **THEN** el efecto dice que también sube los webservices, browsers y reportes linkeados que el desarrollador tiene tomados, que libera el formulario y esas dependencias en la central y en la local, y que para seguir editándolo hay que volver a tomarlo

### Requirement: jkmate-archive ofrece enviar y liberar

`jkmate-archive` SHALL, antes del commit, ofrecer enviar los formularios del change que
`buscar_formulario_vcs` muestre tomados por el desarrollador, con la confirmación de
`jkmate-form-checkout`, sin ofrecer liberar aparte después de un envío exitoso (el envío ya libera).
Sin las tools (ADA < 1.8.0), SHALL avisarlo en una línea y continuar.

#### Scenario: Archive con formulario todavía tomado

- **WHEN** `jkmate-archive` cierra un change sobre `ingreso_asientos` y `buscar_formulario_vcs` muestra `1002011628` tomado por el desarrollador
- **THEN** ofrece enviarlo, con su confirmación, antes de ofrecer el commit, y no ofrece liberarlo después si el envío salió bien

## ADDED Requirements

### Requirement: Enviar libera y liberar avisa sobre cambios sin enviar

Después de `enviar_formulario_vcs` exitoso, el skill SHALL informar que el formulario y sus dependencias
subidas quedaron liberados, verificar con un listado nuevo que la carpeta ya no esté en
`JK3-ADA/Forms/` y SHALL NOT ofrecer liberar. Antes de `liberar_formulario_vcs`, SHALL advertir que los
cambios no enviados quedan fuera de la central y ofrecer enviar primero. Antes de enviar, si la última
tanda de cambios no pasó por `compilar_y_previsualizar` con `exitoso: true`, SHALL ofrecer compilar.

#### Scenario: Envío exitoso

- **WHEN** `enviar_formulario_vcs` de `1002011628` devuelve éxito
- **THEN** el skill informa que quedó subido y liberado, verifica que `JK3-ADA/Forms/1002011628-ingreso_asientos/` ya no exista y no pregunta si lo libera

#### Scenario: Liberar con cambios sin enviar

- **WHEN** se pide "liberá ingreso_asientos" y en la sesión hubo cambios sobre `1002011628` que no se enviaron
- **THEN** el skill advierte que esos cambios no llegan a la central y ofrece enviar antes de liberar

#### Scenario: Primer envío de un formulario creado

- **WHEN** se envía por primera vez `111741730`, creado en esta instancia con `crear_formulario`, y `enviar_formulario_vcs` devuelve éxito
- **THEN** el skill informa que quedó dado de alta en la central y liberado en las dos bases, y que para seguir editándolo hay que volver a tomarlo

#### Scenario: Enviar con ADA 1.8.x

- **WHEN** `ada-release.json` indica 1.8.1 y `enviar_formulario_vcs` de `1002011628` devuelve éxito
- **THEN** el skill informa el envío y ofrece liberar como pregunta aparte, como antes de 1.9.0

### Requirement: Enviar informa las dependencias subidas

Después de `enviar_formulario_vcs`, el skill SHALL listar cada dependencia que la respuesta informe
(tipo webservice, browser o reporte, código, nombre y si se subió y liberó o con qué error falló). Si
la respuesta no trae dependencias, SHALL decir que se subió solo el formulario.

#### Scenario: Envío con dependencias tomadas

- **WHEN** el desarrollador tenía tomados el webservice `PROC_GET_ASIENTOS` y el browser `BR_CUENTAS`, linkeados a `1002011628`, y el envío sale bien
- **THEN** el skill lista los dos con tipo, código, nombre y resultado, además del formulario

#### Scenario: Envío sin dependencias tomadas

- **WHEN** la respuesta de `enviar_formulario_vcs` no trae dependencias
- **THEN** el skill informa que se subió y liberó solo el formulario

### Requirement: Enviar informa cada falla según lo que quedó en la central

Ante un error de `enviar_formulario_vcs`, el skill SHALL mostrar el mensaje textual y decir qué quedó:
si falló una dependencia, cuáles ya se subieron y liberaron y que el formulario no se subió y sigue
tomado; si faltan `VcsWsApiKey`/`VcsWsApiSecret` o no se pudieron leer linkeos o tomados, que no se
subió nada. SHALL NOT reintentar ni enviar las dependencias por otra vía.

#### Scenario: Falla una dependencia

- **WHEN** enviar `1002011628` sube `PROC_GET_ASIENTOS` y la central rechaza `BR_CUENTAS`
- **THEN** el skill muestra el error, dice que `PROC_GET_ASIENTOS` quedó subido y liberado, que `1002011628` no se subió y sigue tomado, y no reintenta

#### Scenario: Dependencias tomadas sin webservice con token

- **WHEN** enviar `1002011628` falla porque tiene dependencias tomadas y la instancia no tiene `VcsWsApiKey`/`VcsWsApiSecret`
- **THEN** el skill dice que no se subió nada, remite a ConfiguradorADAVFS ("Configurar VCS de formularios") y no sugiere enviar el formulario solo

### Requirement: Liberación incompleta después de enviar

Si `enviar_formulario_vcs` informa que el formulario se subió pero alguna base no lo liberó, el skill
SHALL decir que el contenido ya está en la central, qué base sigue teniéndolo tomado, y ofrecer
`liberar_formulario_vcs` con su confirmación. Es el único caso en que se ofrece liberar después de
enviar con ADA ≥ 1.9.0.

#### Scenario: Checkin bien, liberación local fallida

- **WHEN** enviar `1002011628` responde que el formulario se subió y se liberó en la central pero la base local falló
- **THEN** el skill informa que el envío llegó a la central, que la base local lo sigue teniendo tomado, y ofrece reintentar con `liberar_formulario_vcs`, con su confirmación

## REMOVED Requirements

### Requirement: Enviar no libera y liberar avisa sobre cambios sin enviar

**Reason**: Con ADA 1.9.0 `enviar_formulario_vcs` libera al terminar, como el IDE de JK3. Lo reemplaza "Enviar libera y liberar avisa sobre cambios sin enviar".
**Migration**: Después de un envío exitoso no se ofrece liberar; `liberar_formulario_vcs` queda para descartar una toma sin enviar o para una liberación incompleta del envío.
