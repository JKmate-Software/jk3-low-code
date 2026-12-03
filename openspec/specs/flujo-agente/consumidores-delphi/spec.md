# consumidores-delphi Specification

## Purpose

Da a los skills jkmate-* visibilidad sobre el código Delphi del sistema viejo (JEDI VCS): qué
unidades y formularios Delphi usan un SP que un change modifica, y dónde está la lógica original de un
formulario Delphi que se quiere rehacer en JK3, a partir de una copia local de solo lectura.

## Requirements

### Requirement: El sync de código Delphi es de solo lectura sobre JEDI VCS

`tools/delphi-sync/sync-delphi.ps1` SHALL usar solo comandos de lectura de `jvcs` (`listproject`,
`listprojects`, `openproject`, `getmodule` sin `dest`) con un usuario JVCS de solo lectura. SHALL NOT
emitir `checkin`, `checkout`, `undocheckout` ni `labelproject`.

#### Scenario: Corrida normal del sync
- **WHEN** se ejecuta `sync-delphi.ps1` con `JVCS_EXE`, `JVCS_SERVER`, `JVCS_USER` y `JVCS_PASSWORD` definidas
- **THEN** el archivo de comandos que pasa a `jvcs -input` contiene solo `openproject <proyecto>` y `getmodule <id> noprompt`
- **AND** ningún comando de escritura del VCS

### Requirement: Solo se sincronizan .pas/.dfm de la raíz de código

El sync SHALL pedir solo módulos bajo la raíz de código `n:\` cuyo nombre en `listproject` termina en
`.pas`/`.dfm` o está cortado sin extensión visible, y solo si son nuevos o cambiaron de versión
respecto de `DELPHI_SRC_PATH\_indice\jvcs-estado.json`. Un archivo bajado que no resulta `.pas`/`.dfm`
SHALL borrarse y marcarse en el estado para no volver a pedirlo.

#### Scenario: Módulos fuera de la raíz de código
- **WHEN** `listproject` incluye módulos bajo `m:\configuraciones\`
- **THEN** el archivo de comandos no tiene `getmodule` para ninguno de ellos

#### Scenario: Nombre cortado que no es código
- **WHEN** un módulo con nombre cortado en `listproject` resulta ser un `.res`
- **THEN** el archivo se borra de `DELPHI_SRC_PATH` y la corrida siguiente no lo vuelve a pedir

### Requirement: El código Delphi queda en DELPHI_SRC_PATH, fuera de la unidad virtual

El sync SHALL escribir el código en `DELPHI_SRC_PATH` (`.env`), mapeando con `subst` la raíz guardada
en el VCS hacia esa carpeta. SHALL abortar sin escribir si `DELPHI_SRC_PATH` falta, cae en la unidad
virtual de ADA (`Z:`) o está dentro del repo Jk3OpenSpec.

#### Scenario: DELPHI_SRC_PATH en la unidad virtual
- **WHEN** `DELPHI_SRC_PATH` apunta a una ruta bajo `Z:`
- **THEN** `sync-delphi.ps1` termina con error nombrando la variable, sin invocar `jvcs`

#### Scenario: Destino resuelto por subst
- **WHEN** la raíz guardada en el VCS es una letra de unidad libre en el equipo
- **THEN** el script crea el `subst` de esa letra hacia `DELPHI_SRC_PATH`, corre el sync y lo quita al terminar, aun si el sync falla

### Requirement: La password de JVCS nunca se persiste

La password SHALL leerse solo de la variable de entorno `JVCS_PASSWORD`. SHALL NOT escribirse en
archivos versionados, en el archivo de comandos de `-input`, en logs ni en la salida del script.

#### Scenario: Log de una corrida
- **WHEN** termina una corrida del sync, exitosa o con error
- **THEN** ni el log ni la salida contienen el valor de `JVCS_PASSWORD`

### Requirement: Sin cambios no se reindexa

Si ningún módulo candidato es nuevo ni cambió de versión respecto de `jvcs-estado.json`, el sync
SHALL terminar con código 3 y SHALL NOT correr `indexar-delphi.ps1` (salvo `-ForzarIndice`).

#### Scenario: Dos corridas seguidas
- **WHEN** se corre el sync dos veces seguidas sin cambios en el VCS
- **THEN** la segunda corrida devuelve 3 y no regenera `sp-usos.json` ni `forms.json`

### Requirement: Índice de uso de SPs

`indexar-delphi.ps1` SHALL generar `DELPHI_SRC_PATH\_indice\sp-usos.json` buscando cada SP de
`RDB$PROCEDURES` de DESARROLLO como palabra completa, sin distinguir mayúsculas, en `.pas` y `.dfm`,
con unidad, formulario, componente, línea y proyecto de cada aparición.

#### Scenario: SP usado desde un componente de un .dfm
- **WHEN** un `.dfm` declara `StoredProcName = 'PROC_X'` en un componente
- **THEN** `sp-usos.json` lista para `PROC_X` esa unidad, el formulario, el componente, la línea y el proyecto

#### Scenario: Nombre que contiene a otro SP
- **WHEN** existen `PROC_X` y `PROC_X_DET` y el código solo usa `PROC_X_DET`
- **THEN** `sp-usos.json` no lista esa aparición para `PROC_X`

### Requirement: Índice de formularios Delphi

`indexar-delphi.ps1` SHALL generar `DELPHI_SRC_PATH\_indice\forms.json` con cada formulario Delphi
(clase, `Caption`, rutas `.pas`/`.dfm`, proyecto), para encontrarlo por el título que ve el usuario.

#### Scenario: Buscar un formulario por su título
- **WHEN** un agente busca en `forms.json` el `Caption` que menciona el cliente
- **THEN** obtiene la clase y las rutas `.pas`/`.dfm` del formulario

### Requirement: donde-se-usa.md reporta consumidores Delphi

Cuando un change modifica un SP existente, los skills que siguen `_shared/donde-se-usa.md` SHALL
consultar también `sp-usos.json` y reportar cada consumidor Delphi con la misma tabla de riesgo,
aclarando que implica recompilar y redistribuir. Si `DELPHI_SRC_PATH` falta o está vacía, SHALL
seguir sin mencionar Delphi; si está definida pero el índice no existe, SHALL avisarlo en una línea y
seguir.

#### Scenario: SP con consumidor Delphi en una propuesta
- **WHEN** `jkmate-propose` modifica un SP que aparece en `sp-usos.json`
- **THEN** `Impact` de `proposal.md` lista la unidad y el formulario Delphi con su riesgo y la nota de recompilar y redistribuir

#### Scenario: Desarrollador sin código Delphi
- **WHEN** `DELPHI_SRC_PATH` no está en `.env` o está vacía
- **THEN** el skill sigue con `JKMT_DONDE_SE_USA` sin mencionar Delphi

#### Scenario: Índice no disponible
- **WHEN** `DELPHI_SRC_PATH` está definida y falta `_indice\sp-usos.json`
- **THEN** el skill informa en una línea que no pudo revisar consumidores Delphi y sigue con `JKMT_DONDE_SE_USA`

### Requirement: Respaldo por búsqueda directa ante índice desactualizado

`donde-se-usa.md` SHALL indicar que, si el índice tiene más de un día o el SP no figura, se confirme
con una búsqueda puntual de palabra completa (`rg -w -i`) sobre `DELPHI_SRC_PATH`.

#### Scenario: SP nuevo en DESARROLLO posterior al índice
- **WHEN** el SP no figura en `sp-usos.json` porque se creó después del último indexado
- **THEN** el skill corre `rg -w -i <SP>` sobre `DELPHI_SRC_PATH` y reporta lo que encuentre como consumidor Delphi

### Requirement: DELPHI_SRC_PATH es un directorio de trabajo del agente

`tools/setup-entorno.ps1` SHALL agregar `DELPHI_SRC_PATH` de `.env` a
`permissions.additionalDirectories` de `.claude/settings.local.json`, sin duplicarlo ni pisar otras
entradas, y SHALL avisar sin fallar si la variable falta o la carpeta no existe.

#### Scenario: Setup con DELPHI_SRC_PATH definida
- **WHEN** se corre `setup-entorno.ps1` con `DELPHI_SRC_PATH` apuntando a una carpeta existente
- **THEN** `.claude/settings.local.json` incluye esa ruta en `permissions.additionalDirectories` una sola vez, conservando las entradas previas

#### Scenario: Sin DELPHI_SRC_PATH
- **WHEN** `DELPHI_SRC_PATH` no está en `.env`
- **THEN** el setup informa que el código Delphi no está configurado y sigue sin tocar `additionalDirectories`

### Requirement: Lectura de un formulario Delphi para reusar su lógica

`.claude/skills/_shared/delphi-referencia.md` SHALL describir cómo leer un formulario Delphi (`.dfm`:
controles, datasets, SQL y bindings como `OnClick = btnXClick`; `.pas`: handlers) y traducirlo a JK3
(control → `crear_control`, handler → evento JS, SQL → SP/webservice). `jkmate-explore` SHALL usarlo
cuando el pedido refiera al sistema Delphi o a migrar un formulario.

#### Scenario: Exploración de un formulario a migrar
- **WHEN** se invoca `jkmate-explore` con un pedido de rehacer en JK3 un formulario del sistema Delphi
- **THEN** el skill ubica el formulario en `forms.json` y resume su estructura y handlers siguiendo `delphi-referencia.md`

### Requirement: Referencia Delphi nombrada en un pedido

Cuando el pedido a `jkmate-explore` o `jkmate-propose` nombra un archivo (`.pas`/`.dfm`) o formulario
Delphi como referencia, el skill SHALL ubicarlo en `DELPHI_SRC_PATH` (por nombre de archivo o por
`forms.json`), leer el `.pas` y su `.dfm` según `delphi-referencia.md` y citar el archivo y la lógica
tomada en `design.md`. SHALL preguntar si no lo encuentra o hay varios candidatos.

#### Scenario: Propuesta con un .pas de referencia
- **WHEN** se invoca `jkmate-propose` con "mirá cómo está hecho abmclientes.pas" y existe un único `abmclientes.pas` en `DELPHI_SRC_PATH`
- **THEN** el skill lee `abmclientes.pas` y `abmclientes.dfm` y `design.md` cita su ruta relativa a `DELPHI_SRC_PATH` y la lógica que se reutiliza

#### Scenario: Archivo ambiguo
- **WHEN** el nombre aparece en más de un proyecto bajo `DELPHI_SRC_PATH`
- **THEN** el skill lista las rutas candidatas y pregunta cuál usar, sin elegir una

#### Scenario: Archivo inexistente o código no configurado
- **WHEN** el archivo no existe en `DELPHI_SRC_PATH` o la variable no está definida
- **THEN** el skill lo informa y pide el archivo o la ruta, sin inventar la lógica
