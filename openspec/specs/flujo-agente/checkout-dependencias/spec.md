# flujo-agente/checkout-dependencias Specification

## Purpose

Tomar, enviar y liberar métodos de webservice y browsers del VCS de JK3 desde el agente
(`jkmate-dep-checkout`, server `jk3-<Instancia>`, ADA ≥ 1.11.0), con un ok explícito por operación, y
ofrecerlo desde `jkmate-apply` antes de modificar uno existente y desde `jkmate-archive` antes del
commit.

## Requirements

### Requirement: Versión mínima de ADA para el checkout de dependencias

`jkmate-dep-checkout` SHALL detectar con ToolSearch si `jk3-<Instancia>` expone las tools de tomar y
enviar métodos y browsers. Si falta alguna, SHALL informar que hace falta ADA ≥ 1.11.0 y no intentar
otra vía (`ADA-JK3-CLI.exe`, SQL).

#### Scenario: Skill sin las tools de dependencias

- **WHEN** se pide "tomá el webservice PROC_GET_CLIENTES_ACTIVOS" y `jk3-DESARROLLO` no expone `tomar_metodo_webservice_vcs`
- **THEN** el skill informa que hace falta ADA ≥ 1.11.0 y no intenta tomarlo por otro medio

### Requirement: Setup avisa la versión y permite las consultas

`tools/setup-entorno.ps1` SHALL emitir un `Aviso` (nunca `Falla`) si `ada-release.json` indica un ADA
anterior a 1.11.0, y SHALL agregar a `permissions.allow` solo las tools de consulta de dependencias
(`buscar_*_disponibles_vcs`, `listar_*_tomados_vcs`), nunca las de tomar, enviar o liberar.

#### Scenario: Permisos de consulta

- **WHEN** el setup configura `jk3-DESARROLLO` con ADA 1.11.0
- **THEN** `permissions.allow` incluye `mcp__jk3-DESARROLLO__listar_browsers_tomados_vcs` y no incluye `mcp__jk3-DESARROLLO__enviar_browser_vcs`

#### Scenario: Setup con ADA 1.10

- **WHEN** el desarrollador corre `tools\setup-entorno.ps1 -SoloVerificar` con `ada-release.json` en 1.10.1
- **THEN** el script muestra un `Aviso` que pide ADA ≥ 1.11.0 para tomar y enviar webservices y browsers desde el agente, y sigue con el resto del setup

### Requirement: Tomar con confirmación y sin decidir por la búsqueda

`jkmate-dep-checkout` SHALL obtener el código con `buscar_*_disponibles_vcs` sin usar su
`COD_DESARROLLADOR` para decidir la toma (refleja la base local). SHALL llamar `tomar_*_vcs` solo con
un ok explícito sobre una confirmación que diga que la versión local se reemplaza por la de la central.
Si la tool rechaza porque lo tiene otro desarrollador, SHALL informar quién y no reintentar.

#### Scenario: Tomar un método libre

- **WHEN** el desarrollador pide tomar `NO_USAR_GET_TOTAL_SIN_IMPUESTOS` y da el ok a la confirmación
- **THEN** el skill llama `tomar_metodo_webservice_vcs(codMetodoWebservice: 111121072)` e informa que quedó tomado

#### Scenario: Tomar un browser que tiene otro

- **WHEN** `buscar_browsers_disponibles_vcs` muestra `buscarmodeloveh` con `COD_DESARROLLADOR` vacío y `tomar_browser_vcs(codFormularioBrowser: 1)` responde "lo tiene tomado el desarrollador 100911 … en la central"
- **THEN** el skill informa ese desarrollador, dice que la base local no cambió y no vuelve a intentar

#### Scenario: Ok genérico

- **WHEN** el skill muestra la confirmación de tomar y el desarrollador responde "seguí con el change"
- **THEN** el skill repite la pregunta y no llama `tomar_browser_vcs`

### Requirement: Enviar sube y libera

Antes de `enviar_*_vcs`, `jkmate-dep-checkout` SHALL confirmar con `listar_*_tomados_vcs` que el
desarrollador lo tiene tomado y SHALL pedir un ok explícito sobre una confirmación que diga que sube la
cabecera y los parámetros a la central y lo libera. Después de un envío exitoso no SHALL ofrecer
liberar.

#### Scenario: Enviar un browser tomado

- **WHEN** el desarrollador pide subir `pruebabrowserdesa`, figura en `listar_browsers_tomados_vcs` y da el ok
- **THEN** el skill llama `enviar_browser_vcs(codFormularioBrowser: 1118512)`, informa "enviado a la central y liberado" y no ofrece liberar

#### Scenario: Enviar algo no tomado

- **WHEN** el desarrollador pide enviar el método 112081069 y no figura en `listar_metodos_webservice_tomados_vcs`
- **THEN** el skill informa que no lo tiene tomado en esta instancia, ofrece tomarlo antes (avisando que eso pisa la versión local) y no llama `enviar_metodo_webservice_vcs`

### Requirement: Aviso de CAMPO_TOKEN_ACCESO al enviar un método

Antes de confirmar `enviar_metodo_webservice_vcs`, `jkmate-dep-checkout` SHALL leer
`consultar_parametros_webservice` y, si algún parámetro tiene `CAMPO_TOKEN_ACCESO`, avisar en la
confirmación que ese valor no llega a la central.

#### Scenario: Método con campo de token

- **WHEN** el desarrollador pide enviar un método cuyo parámetro tiene `CAMPO_TOKEN_ACCESO` cargado
- **THEN** la confirmación avisa que ese valor no llega a la central y que hay que revisarlo después en el IDE de JK3

### Requirement: Liberar descarta lo no enviado

Antes de `liberar_metodo_webservice_vcs` o `liberar_browser_vcs`, `jkmate-dep-checkout` SHALL mostrar
una confirmación que diga que los cambios locales no llegan a la central, y SHALL llamar la tool solo
con un ok explícito. Si la respuesta informa que una base quedó sin liberar, SHALL mostrar el mensaje
tal cual y no decir "liberado".

#### Scenario: Descartar una toma

- **WHEN** el desarrollador pide soltar `NO_USAR_Importar_Contabilidad` sin subirlo y da el ok
- **THEN** el skill llama `liberar_metodo_webservice_vcs(codMetodoWebservice: 1003877)` e informa que la central conserva su versión

### Requirement: Error de configuración del webservice con token

Si una tool de dependencias responde que falta `VcsWsApiKey`/`VcsWsApiSecret`, `jkmate-dep-checkout`
SHALL mostrar el error y remitir a ConfiguradorADAVFS ("Configurar VCS de formularios") o al IDE de
JK3, sin reintentar ni probar otra vía.

#### Scenario: Instancia sin token

- **WHEN** `tomar_browser_vcs` responde "Falta configurar el webservice VCS con token (VcsWsApiKey y VcsWsApiSecret …)"
- **THEN** el skill muestra el error, remite a ConfiguradorADAVFS o al IDE de JK3 y no reintenta

### Requirement: jkmate-apply ofrece tomar antes de modificar un existente

Antes de la primera task que modifica (cabecera, parámetros o columnas) un webservice o browser que ya
existía, `jkmate-apply` SHALL ofrecer tomarlo con la confirmación de `jkmate-dep-checkout`, salvo que ya
figure en `listar_*_tomados_vcs`. No SHALL ofrecerlo para los creados por el mismo change. Si el
desarrollador declina, SHALL seguir y mencionarlo al cerrar.

#### Scenario: Apply que modifica un webservice existente

- **WHEN** la task 2.1 del change llama `modificar_webservice` sobre `PROC_GET_CLIENTES_ACTIVOS` y no figura en `listar_metodos_webservice_tomados_vcs`
- **THEN** antes de ejecutarla `jkmate-apply` ofrece tomarlo, con la confirmación de tomar de `jkmate-dep-checkout`

#### Scenario: Apply con un browser creado por el change

- **WHEN** la task 2.1 llama `crear_browser` y la 2.2 `agregar_columna_salida_browser` sobre ese browser
- **THEN** `jkmate-apply` no ofrece tomarlo

### Requirement: jkmate-archive ofrece enviar las dependencias que siguen tomadas

Después de 8.1 (formularios), `jkmate-archive` SHALL llamar `listar_metodos_webservice_tomados_vcs` y
`listar_browsers_tomados_vcs` y SHALL ofrecer enviar, cada uno con su confirmación de
`jkmate-dep-checkout`, los que siguen tomados y el change modificó según `tasks.md`. Los demás tomados
SHALL mencionarse en una línea, sin ofrecer nada. El ok del archive no SHALL contar para ninguna
operación.

#### Scenario: Archive con un webservice modificado y no linkeado

- **WHEN** el change modificó `PROC_GET_CLIENTES_ACTIVOS`, no está linkeado a ningún formulario enviado en 8.1 y sigue en `listar_metodos_webservice_tomados_vcs`
- **THEN** `jkmate-archive` ofrece enviarlo con `enviar_metodo_webservice_vcs`, con su propia confirmación

#### Scenario: Archive con un browser tomado ajeno al change

- **WHEN** `listar_browsers_tomados_vcs` devuelve un browser que no aparece en `tasks.md`
- **THEN** `jkmate-archive` lo menciona en una línea y no ofrece enviarlo ni liberarlo
