# catalogo-formularios Specification

## Purpose

Operaciones sobre el VCS de formularios de JK3 que no afectan a otros desarrolladores, a través del skill `jkmate-form-catalogo` y el server `jk3-<Instancia>`: buscar formularios en la central, inspeccionarlos sin tomarlos y crear formularios comunes en la base local, con confirmación.

## Requirements

### Requirement: Buscar formularios en la central

`jkmate-form-catalogo` SHALL buscar con `buscar_formulario_vcs` de `jk3-<Instancia>` y mostrar cada
resultado con `COD_PROCESO_SISTEMA`, `PROCESO`, `NOMBRE`, `ESTADO`, `TOMADO_POR` y `FECHA_CHECKOUT`,
indicando además si ya está montado en `JK3-ADA/Forms/` o en `JK3-ADA/Inspect/` de este checkout. La
búsqueda SHALL NOT pedir confirmación.

#### Scenario: Buscar por nombre parcial

- **WHEN** se pide "listame los formularios de asientos"
- **THEN** el skill llama `buscar_formulario_vcs` con filtro `asientos` y muestra la tabla, marcando `1002011628-ingreso_asientos` como montado si su carpeta existe en `JK3-ADA/Forms/`

### Requirement: Ver un formulario sin tomarlo

Para ver un formulario sin bloquearlo, el skill SHALL usar `tomar_formulario_inspeccion` de
`jk3-<Instancia>` (y `liberar_inspeccion_formulario` para quitarlo), nunca `tomar_formulario_vcs`.

#### Scenario: Inspeccionar un formulario tomado por otro

- **WHEN** el desarrollador pide "mostrame cómo está armado reasignar_articulos" y `100385023` está tomado por otro
- **THEN** el skill llama `tomar_formulario_inspeccion` con `100385023` e indica la carpeta en `JK3-ADA/Inspect/`, de solo lectura

### Requirement: Catálogos para el alta de formularios

Para dar de alta un formulario, el skill SHALL usar la categoría por su `CODIGO_VCS` (`categoriaVcs`,
por defecto 270 = Archivo, igual en todos los entornos), y resolver plantilla y módulos con
`listar_plantillas_jk3` y `listar_modulos_disponibles` de `jk3-<Instancia>`. SHALL NOT usar
`listar_categorias_proceso` ni inventar códigos de categoría, plantilla o módulo.

#### Scenario: Módulo no indicado

- **WHEN** se pide crear un formulario sin decir el módulo
- **THEN** el skill llama `listar_modulos_disponibles` y pide elegir al menos uno antes de mostrar la confirmación

#### Scenario: Categoría no indicada

- **WHEN** se pide crear un formulario sin decir la categoría
- **THEN** el skill propone la categoría por defecto (`categoriaVcs` 270, Archivo) en la confirmación, sin pedir un `COD_CAT_PROCESO` local

### Requirement: Crear formulario con confirmación

El skill SHALL crear solo formularios comunes con `crear_formulario` (sin `nombreTabla`), con
`proceso` `abm/` + snake_case y al menos un módulo, previo ok explícito sobre todos los parámetros.
Después SHALL informar el `COD_PROCESO_SISTEMA` nuevo, que quedó tomado y que existe solo en la base
local hasta enviarlo, verificando que la carpeta aparezca en `JK3-ADA/Forms/` en la siguiente lectura.

#### Scenario: Formulario común

- **WHEN** se pide "creá el formulario abm/consulta_saldos_pasivos en VENTAS" y el desarrollador confirma los parámetros
- **THEN** el skill llama `crear_formulario` sin `nombreTabla`, con `categoriaVcs` 270, informa el `COD_PROCESO_SISTEMA` nuevo, que quedó tomado y que existe solo en la base local, y verifica con un listado nuevo que aparezca `JK3-ADA/Forms/<cod>-consulta_saldos_pasivos/`

#### Scenario: Pedido de ABM autogenerado

- **WHEN** se pide "creá un ABM de la tabla CLIENTES"
- **THEN** el skill explica que no genera el ABM desde la estructura de la tabla, ofrece crear un formulario común y que el agente arme los controles, y nunca pasa `nombreTabla` a `crear_formulario`

### Requirement: El primer envío da de alta y libera el formulario creado

Al ofrecer enviar un formulario recién creado, el skill SHALL aclarar que el primer envío lo da de alta
en la central y lo libera en las dos bases (con ADA ≥ 1.9.0), y que para seguir editándolo hay que
volver a tomarlo, así que conviene enviarlo cuando esté terminado. SHALL NOT sugerir reiniciar el
servicio ADAJK3FS para ver el formulario en `JK3-ADA/Forms/`.

#### Scenario: Formulario creado que no aparece en la primera lectura

- **WHEN** después de `crear_formulario` la carpeta no aparece en el primer listado de `JK3-ADA/Forms/`
- **THEN** el skill relee una vez y, si sigue sin aparecer, lo reporta indicando que la fila ya está en la base, sin sugerir reiniciar el servicio

#### Scenario: Ofrecer el primer envío

- **WHEN** el skill ofrece enviar el formulario recién creado `111741730`
- **THEN** aclara que el envío lo da de alta en la central y lo libera, y que para seguir editándolo hay que volver a tomarlo
