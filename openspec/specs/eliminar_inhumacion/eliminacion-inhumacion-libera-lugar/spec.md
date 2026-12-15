# eliminar_inhumacion/eliminacion-inhumacion-libera-lugar Specification

## Purpose

Define el estado en que quedan los lugares y la parcela cuando se elimina una inhumación desde Eliminar
Inhumación, para que un lugar desocupado vuelva a estar disponible sin perder la venta.

## Requirements

### Requirement: Los lugares desocupados vuelven a vendido desocupado
Al eliminar una inhumación, `PROC_ELIMINAR_INHUMACION` SHALL pasar al estado configurado en `ESTLUGVENT`
(vendido desocupado) cada lugar que ocupaba, siempre que se cumplan las dos condiciones siguientes:
- no le queda otra inhumación vigente (no exhumada) en `LUGAR_INHUMACION`;
- su estado actual es un estado con fallecido (`ESTADOS_LUGARES.CON_FALLECIDO = 1`).

Un lugar que conserva otra inhumación vigente, o que está en un estado sin fallecido, SHALL conservar su
estado.

#### Scenario: Inhumación que ocupa dos lugares
- **WHEN** se elimina una inhumación que ocupa el nivel 1, lugar 1 y el nivel 1, lugar 2, ambos en
  OCUPADA y sin otras inhumaciones
- **THEN** los dos registros de `LUGAR` quedan en el estado de `ESTLUGVENT` y se pueden volver a usar para
  inhumar

#### Scenario: El lugar conserva otra inhumación
- **WHEN** se elimina una inhumación de un lugar que también tiene otra inhumación vigente en
  `LUGAR_INHUMACION`
- **THEN** el lugar sigue en OCUPADA

#### Scenario: Lugar en un estado sin fallecido
- **WHEN** se elimina una inhumación cuyo lugar ya no está en un estado con `CON_FALLECIDO = 1` (por
  ejemplo, corregido a mano)
- **THEN** el estado del lugar no cambia

### Requirement: La parcela sin inhumados vuelve a vendida
Al eliminar una inhumación, `PROC_ELIMINAR_INHUMACION` SHALL pasar al estado configurado en `ESTPARVENT`
cada parcela de la inhumación, siempre que se cumplan las dos condiciones siguientes:
- no le queda otra inhumación vigente;
- su estado actual es un estado con fallecido (`ESTADOS_PARCELA.CON_FALLECIDO = 1`).

El cambio SHALL quedar registrado en `HIST_ESTADOS_PARCELAS`, con el usuario y la observación
`Eliminacion de inhumacion <cod>`. Una parcela que conserva otra inhumación vigente SHALL conservar su
estado.

#### Scenario: Parcela con otro inhumado
- **WHEN** se elimina la inhumación 11272 de la parcela B-09-09 (Mater Terra), que conserva la
  inhumación 3923 en el nivel 3
- **THEN** la parcela mantiene su estado y los lugares del nivel 3 siguen en OCUPADA

#### Scenario: Única inhumación de la parcela
- **WHEN** se elimina la única inhumación vigente de una parcela en estado ocupada
- **THEN** la parcela queda en el estado de `ESTPARVENT` y se inserta una fila en
  `HIST_ESTADOS_PARCELAS`

### Requirement: Error de configuración informado
Si falta el valor de `ESTLUGVENT` o `ESTPARVENT` en `CONFIGURACION_GENERAL`, o la inhumación no existe,
`PROC_ELIMINAR_INHUMACION` SHALL devolver una fila con `RESULTADO = 0` y un `MENSAJE` que indique la
causa, sin eliminar nada.

#### Scenario: Macro sin configurar
- **WHEN** se intenta eliminar una inhumación y `ESTLUGVENT` no tiene valor
- **THEN** el webservice devuelve una fila con `RESULTADO = 0` y un mensaje que nombra la macro, y la
  inhumación no se elimina

### Requirement: Compatibilidad con el formulario
El webservice `PROC_ELIMINAR_INHUMACION` SHALL mantener sus parámetros de entrada y salida, de modo que
`abm/eliminar_inhumacion` siga funcionando sin cambios. Con la eliminación exitosa devuelve
`RESULTADO = 1`.

#### Scenario: Eliminación exitosa desde el formulario
- **WHEN** el usuario busca una inhumación y confirma en `BTN_ELIMINAR` (`BTN_ELIMINAR_CLICK`)
- **THEN** la inhumación se elimina, se muestra "Inhumación eliminada correctamente" y los lugares
  quedan según los requisitos anteriores
