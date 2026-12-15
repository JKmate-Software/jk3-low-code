# cierre_caja/reporte-cierre-caja Specification

## Purpose

Define el encabezado del reporte `CR_ConsultaCaja_JK3` que Cierre Caja Jk3 (`1111210249`) emite
automáticamente al cerrar la caja, para que identifique la caja cerrada igual que Consulta de Caja JK3.

## Requirements

### Requirement: Título con el número de caja cerrada
Al confirmar el cierre (`btnAceptar_Click`) y después de que `PROC_SET_CERRAR_CAJAS` devuelva resultado,
el sistema SHALL emitir `CR_ConsultaCaja_JK3` con `T_TITULO` =
`"Consulta de Caja, sesión: " + NUMERO_CAJA + " para Usuario: " + USUARIO_CAJA`, donde `NUMERO_CAJA` es
`MOVIMIENTOS_CAJAS.NUMERO_CAJA` de la caja cerrada y `USUARIO_CAJA` es `USUARIOS.ALIAS` del usuario de
caja (`MOVIMIENTOS_CAJAS.COD_USUARIO`), ambos obtenidos con `PROC_GET_NRO_CAJA_X_MOV`. El título MUST NOT
contener valores fijos ni el alias del usuario que opera (`_usuario.ALIAS`).

#### Scenario: Cierre de una caja con número asignado
- **WHEN** el usuario operador `AGARCIA` cierra la caja del usuario de caja `CAJA TESORERIA`, cuyo
  `MOVIMIENTOS_CAJAS.NUMERO_CAJA` es `96`
- **THEN** el reporte emitido muestra `Consulta de Caja, sesión: 96 para Usuario: CAJA TESORERIA`

#### Scenario: Mismo encabezado que la consulta
- **WHEN** se cierra una caja y luego se la previsualiza desde Consulta de Caja JK3 (`1111210224`,
  `Previsualizar_ConsultaCaja`)
- **THEN** `T_TITULO` es idéntico en los dos reportes

#### Scenario: La grilla tiene cuentas sin movimiento de caja
- **WHEN** la primera fila de `GRILLACUENTAS` tiene `COD_MOVIMIENTO` nulo y otra fila lo tiene informado
- **THEN** el número y el usuario de caja se obtienen con el `COD_MOVIMIENTO` de la primera fila que lo
  tenga

#### Scenario: No se puede obtener el número de caja
- **WHEN** ninguna fila de `GRILLACUENTAS` tiene `COD_MOVIMIENTO` o `PROC_GET_NRO_CAJA_X_MOV` devuelve
  `RESULTADO` = 0 o ninguna fila
- **THEN** el cierre ya realizado no se revierte, el reporte se emite igual con `T_TITULO` =
  `"Consulta de Caja para Usuario: " + _usuario.ALIAS` (sin número), y no se muestra ningún número fijo

### Requirement: Horas de apertura y cierre legibles
`T_SUB_TITULO` SHALL mostrar `"Caja Apertura: DD/MM/YYYY HH:mm:ss Cierre: DD/MM/YYYY HH:mm:ss"`, donde la
hora de apertura es `HORA_APERTURA` de `GRILLACUENTAS` (entero en segundos desde medianoche) convertida a
`HH:mm:ss`, y la hora de cierre es la usada en `PROC_SET_CERRAR_CAJAS` (`PHORA_CIERRE`).

#### Scenario: Apertura a las 15:09:59
- **WHEN** se cierra una caja con `FECHA_APERTURA` 20/10/2026 y `HORA_APERTURA` = `54599`, a las
  16:20:00 del mismo día
- **THEN** el subtítulo muestra `Caja Apertura: 20/10/2026 15:09:59 Cierre: 20/10/2026 16:20:00`

#### Scenario: La apertura nunca aparece posterior al cierre por formato
- **WHEN** se cierra una caja abierta y cerrada el mismo día
- **THEN** la hora de apertura del subtítulo es anterior o igual a la hora de cierre
