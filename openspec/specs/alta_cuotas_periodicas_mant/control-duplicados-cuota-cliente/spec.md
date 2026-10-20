# control-duplicados-cuota-cliente Specification

## Purpose

Define la verificación previa que le muestra al operador las cuotas periódicas ya existentes antes
de dar de alta una nueva, para que no le cargue dos veces la misma cuota de mantenimiento al mismo
cliente o a la misma propuesta.

## Requirements

### Requirement: Antecedentes visibles antes de confirmar

Antes de que el operador pueda confirmar el alta, el formulario SHALL mostrar en la grilla
`GRILLA_CUOTAS` las configuraciones de cuotas periódicas ya existentes que corresponden a lo que
está por cargar, con las columnas `DESCRIPCION`, `FECHA_INICIO`, `COD_PROPUESTA`, `NOMBRE`,
`LEGAJO`, `ESTADO`, `IMPORTE` y `MONEDA`.

#### Scenario: Existen antecedentes

- **WHEN** la consulta de antecedentes devuelve al menos una fila
- **THEN** el contenedor `panel_grilla` se muestra y `GRILLA_CUOTAS` se llena con esas filas, con
  `FECHA_INICIO` formateada como `DD/MM/YYYY`

#### Scenario: No existen antecedentes

- **WHEN** la consulta de antecedentes no devuelve filas
- **THEN** el contenedor `panel_grilla` queda oculto y `GRILLA_CUOTAS` se limpia

### Requirement: Antecedentes por propuesta

Cuando el alta tiene propuesta seleccionada, los antecedentes SHALL consultarse por esa propuesta.

#### Scenario: Propuesta con cuotas ya cargadas

- **WHEN** el operador selecciona una propuesta en `FRAME_BUSCADOR_PROP_Callback`
- **THEN** se invoca el webservice `PROC_GET_CONFIG_X_PROPUESTA` con el `COD_PROPUESTA` elegido y su
  resultado alimenta `GRILLA_CUOTAS`

### Requirement: Antecedentes por cliente cuando no hay propuesta

Cuando el alta se hace sin propuesta, los antecedentes SHALL consultarse por el cliente efectivo
mediante el webservice `PROC_GET_CONFIG_X_CLIENTE`, de modo que el camino sin propuesta no quede sin
verificación previa.

#### Scenario: Cliente con cuotas ya cargadas

- **WHEN** el operador ingresa un cliente y no selecciona propuesta
- **THEN** se invoca `PROC_GET_CONFIG_X_CLIENTE` con el `COD_CLIENTE` del cliente efectivo y su
  resultado alimenta `GRILLA_CUOTAS` con las configuraciones existentes de ese cliente

#### Scenario: Cliente sin cuotas previas

- **WHEN** el operador ingresa un cliente sin ninguna fila en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** `PROC_GET_CONFIG_X_CLIENTE` no devuelve filas y `panel_grilla` queda oculto

### Requirement: Ninguna configuración se oculta por datos incompletos

La consulta de antecedentes por cliente SHALL listar toda configuración existente del cliente,
incluidas las que no tienen comprobante de factura o moneda asociados, porque una fila omitida
derivaría en un alta duplicada.

#### Scenario: Configuración sin comprobante de factura

- **WHEN** el cliente efectivo tiene una configuración en `CONFIG_CUOTAS_PERIODICAS` con
  `COD_TIPO_COMPROBANTE_FACTURA` NULL
- **THEN** `PROC_GET_CONFIG_X_CLIENTE` la incluye igual en su resultado y la fila aparece en
  `GRILLA_CUOTAS`

### Requirement: Contrato de salida compartido

`PROC_GET_CONFIG_X_CLIENTE` SHALL devolver el mismo conjunto de campos que
`PROC_GET_CONFIG_X_PROPUESTA` — `COD_CONFIGURACION`, `COD_CLIENTE`, `DESCRIPCION`, `FECHA_INICIO`,
`COD_PROPUESTA`, `ESTADO`, `IMPORTE`, `MONEDA`, `NOMBRE`, `LEGAJO`, `COD_EMPRESA` — para que una
misma grilla sirva a los dos caminos sin cambiar sus columnas.

#### Scenario: La grilla no distingue el origen

- **WHEN** `GRILLA_CUOTAS` se llena con el resultado de `PROC_GET_CONFIG_X_CLIENTE` en lugar de
  `PROC_GET_CONFIG_X_PROPUESTA`
- **THEN** todas las columnas definidas de la grilla se completan sin que sea necesario agregar,
  quitar ni renombrar ninguna
