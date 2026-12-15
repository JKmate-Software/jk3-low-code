# mock-vista-consultar-documentacion Specification

## Purpose

Da forma a la vista "Consultar documentación" del dashboard, con indicadores, filtro y grilla
mockeados, a la espera de que una tarea futura la conecte a datos reales.

## Requirements

### Requirement: Stat cards de la vista "Consultar documentación"
La vista "Consultar documentación" SHALL mostrar 4 stat cards con el estilo de
`dashboardDesarrollo`, con datos reales calculados en el momento desde `ARTICULOS_HELPDESK` y
`ARTICULOS_HELPDESK_VERSIONES` (vía el webservice `PROC_GET_STATS_CONSULTA_DASHD`), con los
siguientes textos:
- El denominador "Y" de las 3 primeras tarjetas es, en todos los casos, la cantidad de procesos
  distintos (`COUNT(DISTINCT COD_PROCESO_SISTEMA)`) que tienen al menos un artículo en
  `ARTICULOS_HELPDESK` (`COD_PROCESO_SISTEMA` no nulo) -- no el total de `PROCESOS_SISTEMAS`.
- "Con guia de usuario": valor "X / Y" + subtexto "Z% de los procesos del sistema", donde X es la
  cantidad de esos procesos con al menos un artículo con `AUDIENCIA` en (0, 2) que tenga una versión
  en `ARTICULOS_HELPDESK_VERSIONES` con `ESTADO` = 'Publicado', y Z es el porcentaje redondeado de X
  sobre Y.
- "Con guia tecnica": igual criterio que "Con guia de usuario" pero con `AUDIENCIA` en (1, 2).
- "Con video": valor "X / Y" + subtexto "Z% de los procesos del sistema", donde X es la cantidad de
  esos procesos con al menos un artículo que tenga `URL_VIDEO` no nulo y una versión publicada (mismo
  criterio ya usado en `PROC_GET_PROCESOS_DASHD` para la columna "Video": `EXISTS` sobre
  `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` con `URL_VIDEO IS NOT NULL` y
  `V.ESTADO = 'Publicado'`, sin filtrar por `AUDIENCIA`).
- "Sin ninguna documentacion": valor con la cantidad de esos procesos (de los Y con al menos un
  artículo) que no cumplen ninguno de los tres criterios anteriores (ni guía de usuario, ni guía
  técnica, ni video publicados), más subtexto "Ni guia publicada ni video".

Si cambia el `ESTADO` de una versión de un artículo (se publica o despublica una guía), al recargar
el dashboard los 4 valores SHALL reflejar ese cambio, sin necesidad de ningún otro paso manual.

#### Scenario: Carga de la vista "Consultar documentación"
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** se ejecuta `WebserviceJKMT.Ejecutar('PROC_GET_STATS_CONSULTA_DASHD', ...)` desde
  `cargarStatsConsultarDocumentacion()` en `eventos/170771186-FORM_onLoad.js`
- **AND** se muestran los 4 stat cards, cada uno con su título y subtexto exactos, con los valores
  devueltos por ese webservice

#### Scenario: Cambio de estado de una guía se refleja al recargar
- **WHEN** se publica o despublica la última versión de un artículo de `ARTICULOS_HELPDESK` y luego
  se recarga el dashboard
- **THEN** los valores de las stat cards correspondientes (guía de usuario, guía técnica, sin
  documentación) cambian de forma consistente con el nuevo estado de esa versión

### Requirement: Select de filtro vacío
La vista SHALL mostrar un select de filtro arriba de la grilla, sin opciones cargadas en esta tarea.

#### Scenario: Select sin opciones
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** se muestra el control de select de filtro, sin ninguna opción cargada

### Requirement: Paneles de prioridad ausentes en esta vista
La vista "Consultar documentación" SHALL NOT mostrar los paneles "Impacto de lo documentado" ni
"Motivo de los tickets".

#### Scenario: Paneles no visibles en "Consultar documentación"
- **WHEN** el usuario está en la vista "Consultar documentación"
- **THEN** no se muestran los paneles "Impacto de lo documentado" ni "Motivo de los tickets"
