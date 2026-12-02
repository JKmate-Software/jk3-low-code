# mantencion-liberada-contrato Specification

## Purpose

Mostrar en "Consulta General de Cliente" el vínculo de las ventas liberadoras de mantención desde los
dos lados: en la grilla de contratos, qué cuota de mantención liberó cada contrato y desde qué fecha; en
la grilla de mantenimientos, afiliaciones y créditos, qué contrato liberó cada cuota y cuándo.

## Requirements

### Requirement: Mantención liberada en la grilla de contratos
La grilla `GRILLAHOJA2` del formulario `consultageneralcliente` SHALL mostrar las columnas
"Mantención liberada" (campo `MANTENCION_LIBERADA`) y "Fecha liberación" (campo `FECHA_LIBERACION`,
formato `DD/MM/YYYY`). Para un contrato con `CONTRATOS.COD_CONFIGURACION_RELA` informado,
"Mantención liberada" SHALL mostrar `<COD_CONFIGURACION> - <CATEGORIA>` de la cuota
`CONFIG_CUOTAS_PERIODICAS` apuntada (categoría de `CAT_CUOTAS_PERIODICAS`), y "Fecha liberación" su
`FECHA_BAJA`. Para un contrato sin `COD_CONFIGURACION_RELA`, ambas columnas SHALL quedar vacías.

#### Scenario: Contrato liberador con cuota dada de baja
- **WHEN** se consulta en `consultageneralcliente` un cliente con un contrato cuyo
  `COD_CONFIGURACION_RELA` apunta a una cuota con `COD_CONFIGURACION` 605790, categoría
  "MANTENIMIENTO ANUAL LOTE FUTURO" y `FECHA_BAJA` 03/11/2026
- **THEN** la fila de ese contrato en `GRILLAHOJA2` muestra "605790 - MANTENIMIENTO ANUAL LOTE FUTURO"
  en "Mantención liberada" y "03/11/2026" en "Fecha liberación"

#### Scenario: Contrato que no liberó ninguna cuota
- **WHEN** una fila de `GRILLAHOJA2` corresponde a un contrato con `COD_CONFIGURACION_RELA` nulo
  (incluidos los contratos de mantención perpetua vendidos antes del liberador)
- **THEN** "Mantención liberada" y "Fecha liberación" quedan vacías en esa fila

### Requirement: Campos de salida de mantención liberada en PROC_CONTRATOS_CLIENTES_PAR
El stored procedure `PROC_CONTRATOS_CLIENTES_PAR` SHALL devolver, sin cambiar sus parámetros de
entrada ni los campos de salida existentes, los campos `MANTENCION_LIBERADA`, `FECHA_LIBERACION` y
`FECHA_FALLECIMIENTO` en las 4 vías de búsqueda (parcela sin fila en `CONTRATOS_PARCELAS`, parcela con
fila en `CONTRATOS_PARCELAS`, cliente, propuesta). `FECHA_FALLECIMIENTO` SHALL ser
`CLIENTES.FECHA_FALLECIMIENTO` del cliente de la fila, como exige
`consultageneralcliente/estado-titular-fallecido`.

#### Scenario: Cualquier vía de búsqueda devuelve los campos
- **WHEN** el webservice `contratosClientesPar` se invoca con `COD_CLIENTE_ENT`, con
  `COD_PROPUESTA_ENT` o con `COD_PARCELA_ING`
- **THEN** cada fila del resultado incluye `MANTENCION_LIBERADA`, `FECHA_LIBERACION` y
  `FECHA_FALLECIMIENTO`, con los mismos valores para un mismo contrato y cliente en las tres vías

#### Scenario: Los consumidores existentes no cambian
- **WHEN** `abm/consultageneralxcliente`, `abm/frame_buscadorclientes`, `abm/infoparcelas` o
  `PROC_GET_CREDITOS_X_NRO_DOC` consumen `PROC_CONTRATOS_CLIENTES_PAR`
- **THEN** reciben los mismos campos existentes con los mismos valores que antes del cambio

### Requirement: Liberación en la grilla de mantenimientos, afiliaciones y créditos
La grilla `GRILLA4` del formulario `consultageneralcliente` SHALL mostrar las columnas "Liberada por"
(campo `LIBERADA_POR`) y "Fecha liberación" (campo `FECHA_LIBERACION`, formato `DD/MM/YYYY`). Para una
fila de `CONFIG_CUOTAS_PERIODICAS` cuyo `COD_CONFIGURACION` está apuntado por
`CONTRATOS.COD_CONFIGURACION_RELA`, "Liberada por" SHALL mostrar el `COD_CONTRATO` de ese contrato y
"Fecha liberación" la `FECHA_BAJA` de la cuota. Para las filas de `CREDITOS` y para las cuotas que
ningún contrato apunta, ambas columnas SHALL quedar vacías.

#### Scenario: Cuota liberada por una venta liberadora
- **WHEN** se consulta en `consultageneralcliente` el cliente o la propuesta de la cuota
  `COD_CONFIGURACION` 605790, apuntada por el contrato 36613 y con `FECHA_BAJA` 03/11/2026
- **THEN** la fila de esa cuota en `GRILLA4` muestra "36613" en "Liberada por" y "03/11/2026" en
  "Fecha liberación"

#### Scenario: Cuota dada de baja a mano o fila de crédito
- **WHEN** una fila de `GRILLA4` es un crédito, o una cuota con `FECHA_BAJA` que ningún contrato apunta
  por `COD_CONFIGURACION_RELA` (por ejemplo, una cuota "PERPETUA" dada de baja a mano)
- **THEN** "Liberada por" y "Fecha liberación" quedan vacías en esa fila

### Requirement: Campos de salida de liberación en PROC_CONS_CRED_CUOPER_PAR
El stored procedure `PROC_CONS_CRED_CUOPER_PAR` SHALL devolver, sin cambiar sus parámetros de entrada
ni los campos de salida existentes, los campos `LIBERADA_POR` y `FECHA_LIBERACION` en sus 3 vías de
búsqueda (parcela, propuesta, cliente).

#### Scenario: Cualquier vía de búsqueda devuelve los campos
- **WHEN** el webservice `consCredCuoperPar` se invoca con `COD_CLIENTE_ENT`, con `COD_PROPUESTA_ENT`
  o con `COD_PARCELA_ING`
- **THEN** cada fila del resultado incluye `LIBERADA_POR` y `FECHA_LIBERACION`, con los mismos valores
  para una misma cuota en las tres vías

#### Scenario: Los consumidores existentes de PROC_CONS_CRED_CUOPER_PAR no cambian
- **WHEN** `abm/ConsultaMostradorServiciosSociales`, `abm/consultageneralxcliente`,
  `abm/ficha_visaciones`, `abm/frame_buscadorclientes`, `abm/generacion_contratos_porcliente`,
  `abm/infoparcelas` o `abm/imputyfacturacion` consumen `PROC_CONS_CRED_CUOPER_PAR`
- **THEN** reciben los mismos campos existentes con los mismos valores que antes del cambio
