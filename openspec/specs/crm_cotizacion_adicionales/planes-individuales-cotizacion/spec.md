# planes-individuales-cotizacion Specification

## Purpose

Permite asignar, visualizar y quitar planes individuales por integrante del grupo familiar dentro de
la cotización de adicionales (`abm/crm_cotizacion_adicionales`), manteniendo sincronizada la tabla
temporal `CONFIG_CLIENTE_SERV_ADIC_TEMP` con lo que muestra la pantalla.

## Requirements

### Requirement: Listado de planes individuales asignados por integrante
El webservice `crmPlanesIndividualesAsignados` (`PROC_GET_TODOS_ADIC_IND`) SHALL devolver una fila
por cada plan individual asignado en `CONFIG_CLIENTE_SERV_ADIC_TEMP` para la `COD_CONFIGURACION`
recibida, sin importar cuántos planes tenga cada integrante, incluyendo en cada fila `COD_CLIENTE`,
`ORDEN` (posición del integrante), `ORDEN_PLAN` (`ORDEN_DET_CFG`) y `COD_PLAN`. La firma de entrada
y las columnas de salida SHALL mantenerse sin cambios. Al asignarse, cada plan individual SHALL
recibir como `ORDEN_PLAN` el mayor de la configuración más 1, sin importar el integrante, de modo que
los planes de distintos integrantes no comparten número.

#### Scenario: Integrante con varios planes individuales
- **WHEN** en la configuración, un mismo `COD_CLIENTE` tiene 3 filas en
  `CONFIG_CLIENTE_SERV_ADIC_TEMP` (`ORDEN_DET_CFG` 1, 2 y 3)
- **THEN** `PROC_GET_TODOS_ADIC_IND` devuelve 3 filas para ese integrante, una por plan, sin error

#### Scenario: Varios integrantes con un plan cada uno
- **WHEN** en una configuración sin planes individuales se asigna un plan a cada uno de 3
  integrantes (`ORDEN` 1, 2, 3), en ese orden
- **THEN** `PROC_GET_TODOS_ADIC_IND` devuelve 3 filas, cada una con el `ORDEN` de su integrante y
  `ORDEN_PLAN` 1, 2 y 3 respectivamente

#### Scenario: Integrante sin planes individuales
- **WHEN** un integrante de `CONFIG_CUOTA_PER_CLI_TEMP` no tiene filas en
  `CONFIG_CLIENTE_SERV_ADIC_TEMP`
- **THEN** `PROC_GET_TODOS_ADIC_IND` no devuelve filas para ese integrante

### Requirement: Marcado en pantalla de los planes asignados
Al refrescar los planes individuales asignados, el formulario SHALL tildar exactamente los checkboxes
`planIndiv-<COD_PLAN>-<COD_CLIENTE>-<ORDEN>` que correspondan a filas devueltas por
`crmPlanesIndividualesAsignados`, mostrar su importe y fecha de habilitación, y asociar a cada uno el
`ORDEN_PLAN` vigente. Los checkboxes sin plan asignado SHALL quedar sin `ORDEN_PLAN` asociado.

#### Scenario: Integrante con varios planes queda todo marcado
- **WHEN** se abre la cotización de una configuración en la que un integrante tiene 2 o más planes
  individuales
- **THEN** todos esos planes aparecen tildados, cada uno con su importe y fecha de habilitación

#### Scenario: El ORDEN_PLAN se actualiza tras la renumeración
- **WHEN** se quita un plan y `PROC_DELETE_ADIC_IND` renumera `ORDEN_DET_CFG` de los planes restantes
  del integrante
- **THEN** después del refresco cada checkbox tildado tiene asociado el `ORDEN_PLAN` renumerado, y el
  checkbox destildado no tiene `ORDEN_PLAN` asociado

### Requirement: Eliminación del plan individual destildado
Al destildar un plan individual de un integrante, el formulario SHALL invocar
`crmEliminarPlanIndividual` (`PROC_DELETE_ADIC_IND`) enviando `PCOD_CONFIGURACION`, el `COD_CLIENTE`
del integrante y, en `PORDEN`, el `ORDEN_PLAN` (`ORDEN_DET_CFG`) del plan destildado, de modo que
solo se elimine ese plan de ese integrante. Luego SHALL recotizar y refrescar la lista de planes
asignados. Al eliminar el plan, SHALL eliminarse también sus beneficiarios, sin afectar los de los
planes de otros integrantes.

#### Scenario: Quitar el plan de la segunda persona
- **WHEN** el integrante con `ORDEN = 2` tiene un único plan individual y el usuario destilda su
  checkbox
- **THEN** la fila de ese plan se elimina de `CONFIG_CLIENTE_SERV_ADIC_TEMP`, el checkbox queda
  destildado tras el refresco y la cotización se recalcula sin ese plan

#### Scenario: Quitar un plan que no es el primero del integrante
- **WHEN** un integrante tiene 3 planes individuales y el usuario destilda el tercero
  (`ORDEN_DET_CFG = 3`)
- **THEN** se elimina solo ese plan; los otros dos siguen asignados y tildados

#### Scenario: Los planes de otros integrantes no se ven afectados
- **WHEN** el usuario destilda un plan del integrante con `ORDEN = 1`
- **THEN** los planes individuales de los demás integrantes siguen asignados sin cambios

#### Scenario: No se conoce el ORDEN_PLAN del checkbox
- **WHEN** el usuario destilda un checkbox que no tiene `ORDEN_PLAN` asociado
- **THEN** el formulario no invoca `crmEliminarPlanIndividual`, muestra un aviso con `BSAlert` y
  refresca la lista de planes asignados para volver a sincronizar la pantalla
