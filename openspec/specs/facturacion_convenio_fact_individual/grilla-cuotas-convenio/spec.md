# facturacion_convenio_fact_individual/grilla-cuotas-convenio Specification

## Purpose

Mostrar a demanda las cuotas de la cartera generada en Facturación de convenios, con las cuotas tildadas marcadas y los
filtros Listar todos / Solo tildados, sin volver más lento el Actualizar.

## Requirements

### Requirement: Cargar la grilla de cuotas a demanda
El formulario SHALL ofrecer un botón "Ver cuotas" (`BTN_VER_CUOTAS`) junto a los radios `LISTAR_TODOS` y
`SOLO_TILDADOS`. El botón SHALL estar deshabilitado hasta que se ejecute Actualizar y SHALL volver a deshabilitarse al
limpiar el formulario. Al presionarlo, `GRILLA_SOLAPA_CUOTAS` SHALL cargarse con todas las cuotas de la cartera del
`GENERADOR` actual, con las cuotas tildadas (`SELECCION = 1`) marcadas, el total `TOTAL_MONTO` y los totales generales
recalculados, y el radio `LISTAR_TODOS` marcado. Actualizar SHALL seguir sin cargar la grilla.

#### Scenario: Ver cuotas tras Actualizar
- **WHEN** el usuario presiona Actualizar y después "Ver cuotas"
- **THEN** la grilla muestra todas las cuotas de la cartera, las tildadas quedan seleccionadas y los totales quedan
  actualizados

#### Scenario: Ver cuotas tras Tildar
- **WHEN** el usuario importa un archivo, presiona Preparar, Tildar y después "Ver cuotas"
- **THEN** la grilla muestra las cuotas con las tildadas por la importación seleccionadas

#### Scenario: Actualizar no carga la grilla
- **WHEN** el usuario presiona Actualizar
- **THEN** se calculan los totales y la grilla de cuotas queda vacía hasta que pida verla

### Requirement: Filtros Listar todos y Solo tildados
Al marcar `LISTAR_TODOS`, la grilla SHALL mostrar todas las cuotas de la cartera actual. Al marcar `SOLO_TILDADOS`,
SHALL mostrar solo las cuotas con `SELECCION = 1`, aunque la grilla no estuviera cargada antes. En ambos casos las
cuotas tildadas SHALL quedar seleccionadas y los totales SHALL recalcularse, sin errores de JavaScript.

#### Scenario: Solo tildados con la grilla vacía
- **WHEN** después de Tildar el usuario marca `SOLO_TILDADOS` sin haber cargado la grilla
- **THEN** la grilla muestra solo las cuotas tildadas, seleccionadas

#### Scenario: Volver a Listar todos
- **WHEN** el usuario pasa de `SOLO_TILDADOS` a `LISTAR_TODOS`
- **THEN** la grilla muestra todas las cuotas, con las tildadas seleccionadas y los totales actualizados

#### Scenario: Sin cartera generada
- **WHEN** el usuario marca un radio o presiona "Ver cuotas" sin haber ejecutado Actualizar
- **THEN** se muestra el mensaje "Falta Actualizar los datos" y la grilla no cambia
