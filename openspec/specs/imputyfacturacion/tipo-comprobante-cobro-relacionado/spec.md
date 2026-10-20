# tipo-comprobante-cobro-relacionado Specification

## Purpose

Determina qué tipos de comprobante se le ofrecen al operador cuando imputa cuotas ya facturadas desde
el formulario `1111111704-imputyfacturacion`, traduciendo el tipo de comprobante con el que se emitió
la factura a los tipos relacionados configurados en `TIPOS_COMPROBANTES_RELACIONADOS`. El tipo que el
operador elige de ese combo es el que termina usándose para el comprobante, porque el formulario lo
envía como `COD_TIPO_COMPROBANTE_FC_ENT`.

## Requirements

### Requirement: Resolución de los tipos de comprobante ofrecibles por relación configurada

Cuando el operador selecciona cuotas en la grilla del formulario `1111111704-imputyfacturacion` y el
formulario pide los tipos de comprobante disponibles (cadena
`CargarTiposComprobantes_X_SemiMostrador` → `XPROC_GET_TIPOS_COMP_YF` → `XPROC_GET_TC_TAL`), el
sistema SHALL resolver el conjunto de tipos ofrecibles tomando aquellos que estén **relacionados**
con el `COD_TIPOCOMP_FACT_ASOCIADA` de las cuotas seleccionadas según
`TIPOS_COMPROBANTES_RELACIONADOS`, en lugar de exigir que el tipo sea igual a él.

Un tipo relacionado SHALL considerarse ofrecible únicamente cuando cumple, además de los filtros que
`XPROC_GET_TC_TAL` ya aplica hoy (usuario, perfil de imputación, módulo, talonario activo y categoría
de IVA del cliente), las dos condiciones que aplica el predecesor Delphi:

1. está asignado al usuario que procesa la imputación, según `TIPOS_COMPRO_USU_ASIG`; y
2. pertenece a la misma `COD_EMPRESA` que el tipo de comprobante origen en `TIPOS_COMPROBANTES`.

#### Scenario: Existen relaciones configuradas y válidas para el tipo de comprobante de la cuota

- **WHEN** se piden los tipos de comprobante para cuotas seleccionadas cuyo `SEMI_PAGOS_MOSTRADOR.COD_TIPOCOMP_FACT_ASOCIADA` tiene filas en `TIPOS_COMPROBANTES_RELACIONADOS`, y esos `COD_TIPO_COMPROBANTE_ASOCIADO` están asignados al usuario en `TIPOS_COMPRO_USU_ASIG` y comparten `COD_EMPRESA` con el tipo origen en `TIPOS_COMPROBANTES`
- **THEN** `XPROC_GET_TC_TAL` devuelve esos tipos asociados con `SALIDA = 0`, y el combo de tipo de comprobante del formulario los ofrece

#### Scenario: Hay más de un tipo relacionado válido

- **WHEN** el `COD_TIPOCOMP_FACT_ASOCIADA` de las cuotas seleccionadas tiene más de un `COD_TIPO_COMPROBANTE_ASOCIADO` que cumple todas las condiciones de validez
- **THEN** `XPROC_GET_TC_TAL` devuelve todos ellos con `SALIDA = 0`, sin cortar con `MOTIVO_SALIDA = 'HAY MAS DE UN RESULTADO'`, y el operador elige cuál usar

#### Scenario: La relación existe pero el tipo asociado no está asignado al usuario

- **WHEN** existe fila en `TIPOS_COMPROBANTES_RELACIONADOS` para el `COD_TIPOCOMP_FACT_ASOCIADA` de la cuota, pero su `COD_TIPO_COMPROBANTE_ASOCIADO` no aparece en `TIPOS_COMPRO_USU_ASIG` para el `COD_USUARIO` que procesa
- **THEN** ese tipo no se ofrece en el combo

#### Scenario: La relación existe pero el tipo asociado es de otra empresa

- **WHEN** existe fila en `TIPOS_COMPROBANTES_RELACIONADOS` para el `COD_TIPOCOMP_FACT_ASOCIADA` de la cuota, pero el `COD_EMPRESA` del tipo asociado difiere del `COD_EMPRESA` del tipo origen en `TIPOS_COMPROBANTES`
- **THEN** ese tipo no se ofrece en el combo

#### Scenario: El combo de talonarios acompaña al tipo elegido

- **WHEN** el operador elige del combo un tipo de comprobante obtenido por relación, y el formulario pide los talonarios de ese tipo (`CargarTalonariosImpFact` → `XPROC_GET_TALONARIOS_YF`)
- **THEN** `XPROC_GET_TALONARIOS_YF` devuelve los talonarios activos de ese tipo, porque `XPROC_GET_TC_TAL` ya lo incluye en su salida

### Requirement: El comportamiento nuevo aplica solo bajo el precompilador PRJ_HONDURAS

El sistema SHALL activar la resolución por relación únicamente cuando exista la fila
`PRJ_HONDURAS` en `TABLA_PRECOMPILADORES`. En cualquier instalación sin esa fila,
`XPROC_GET_TC_TAL` SHALL comportarse exactamente como antes de este cambio.

#### Scenario: Instalación sin el precompilador PRJ_HONDURAS

- **WHEN** se invoca `XPROC_GET_TC_TAL` en una base donde no existe la fila `PRJ_HONDURAS` en `TABLA_PRECOMPILADORES`
- **THEN** el procedure resuelve exigiendo que el tipo sea igual al `COD_TIPOCOMP_FACT_ASOCIADA` de las cuotas seleccionadas, y sigue cortando con `SALIDA = 1` y `MOTIVO_SALIDA = 'HAY MAS DE UN RESULTADO'` cuando corresponde, igual que antes del cambio

#### Scenario: Instalación con PRJ_HONDURAS pero sin relaciones configuradas

- **WHEN** existe la fila `PRJ_HONDURAS` en `TABLA_PRECOMPILADORES` pero no hay ninguna fila en `TIPOS_COMPROBANTES_RELACIONADOS` cuyo `COD_TIPO_COMPROBANTE` coincida con el `COD_TIPOCOMP_FACT_ASOCIADA` de las cuotas seleccionadas
- **THEN** `XPROC_GET_TC_TAL` cae a la rama que ya existe hoy para ese caso —listar los tipos del usuario y perfil sin filtrar por el tipo de la cuota— sin error nuevo

### Requirement: Contrato de invocación sin cambios

`XPROC_GET_TC_TAL` SHALL conservar exactamente los mismos ocho parámetros de entrada y los mismos
cuatro campos de salida (`COD_TIPO_COMPROBANTE`, `COD_TALONARIO`, `SALIDA`, `MOTIVO_SALIDA`) que
expone hoy, de modo que `XPROC_GET_TIPOS_COMP_YF` y `XPROC_GET_TALONARIOS_YF` sigan funcionando sin
modificaciones.

#### Scenario: Los envoltorios invocan el procedure con los parámetros actuales

- **WHEN** `XPROC_GET_TIPOS_COMP_YF` o `XPROC_GET_TALONARIOS_YF` invocan `XPROC_GET_TC_TAL` con el mismo conjunto de parámetros posicionales que envían hoy
- **THEN** el procedure responde con el mismo conjunto de campos de salida, y ninguno de los dos envoltorios requiere cambios

#### Scenario: Las validaciones previas siguen vigentes

- **WHEN** se piden los tipos de comprobante para cuotas seleccionadas que pertenecen a más de una `COD_EMPRESA`
- **THEN** `XPROC_GET_TC_TAL` devuelve `SALIDA = 1` y `MOTIVO_SALIDA = 'HAY EMPRESAS DISTINTAS SELECIONADAS'`, igual que antes del cambio, sin que la nueva resolución altere ni saltee esa validación

#### Scenario: No hay ningún tipo ofrecible

- **WHEN** ni por relación ni por el recuento sin filtrar se obtiene algún tipo habilitado para el usuario y perfil
- **THEN** `XPROC_GET_TC_TAL` devuelve `SALIDA = 1` y `MOTIVO_SALIDA = 'NO HAY RESULTADOS'`, igual que antes del cambio
