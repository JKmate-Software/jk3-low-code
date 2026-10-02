# articulos/condicion-impuesto-alicuotas Specification

## Purpose

Garantizar que, en el ABM Artículos (`abm/articulos`), la condición de impuesto de venta
(`condicion_impuesto_venta`) y las alícuotas de `GRILLA_ALICUOTAS` (tabla `ARTICULOS_TIPOS_ALICUOTAS`) sean
coherentes, validándolas sobre el estado final que se va a guardar y en un único guardado.

## Requirements

### Requirement: Validación sobre el estado final de cabecera y grilla
Al guardar un artículo, tanto en alta (`FORM_ONBEFOREINSERTRECORD`) como en modificación
(`FORM_ONBEFOREUPDATERECORD`), el sistema SHALL evaluar la coherencia entre el valor actual de
`condicion_impuesto_venta` y las filas vigentes de `GRILLA_ALICUOTAS` en ese momento (incluidos los cambios
hechos en la misma edición). No SHALL usar la condición ni las alícuotas persistidas antes de la edición. Las
filas eliminadas de la grilla durante la edición MUST NOT contarse como alícuotas vigentes.

#### Scenario: Gravado a Exento quitando todas las alícuotas en una sola edición
- **WHEN** un artículo guardado como `Gravado` con al menos una fila en `ARTICULOS_TIPOS_ALICUOTAS` se edita:
  el usuario elimina todas las filas de `GRILLA_ALICUOTAS`, cambia `condicion_impuesto_venta` a `Exento` y guarda
- **THEN** el guardado se completa en un solo paso: el artículo queda `Exento` y sin filas en
  `ARTICULOS_TIPOS_ALICUOTAS`

#### Scenario: Gravado a No gravado quitando todas las alícuotas en una sola edición
- **WHEN** un artículo `Gravado` con alícuotas se edita eliminando todas las filas de `GRILLA_ALICUOTAS`,
  cambiando `condicion_impuesto_venta` a `No gravado`, y se guarda
- **THEN** el guardado se completa en un solo paso sin mostrar ningún `BSAlert` de incoherencia

#### Scenario: Exento a Gravado agregando alícuotas en una sola edición
- **WHEN** un artículo guardado como `Exento` sin alícuotas se edita: el usuario agrega al menos una fila completa en
  `GRILLA_ALICUOTAS`, cambia `condicion_impuesto_venta` a `Gravado` y guarda
- **THEN** el guardado se completa en un solo paso: el artículo queda `Gravado` con las alícuotas cargadas,
  sin alertas de depuración ni de incoherencia

#### Scenario: Eliminación parcial de alícuotas manteniendo Gravado
- **WHEN** un artículo `Gravado` con dos o más alícuotas se edita eliminando algunas (no todas) y se guarda sin
  cambiar la condición
- **THEN** el guardado se completa y quedan persistidas solo las alícuotas que siguen en la grilla

### Requirement: Rechazo de combinaciones inválidas
El sistema SHALL cancelar el guardado (el `onBefore*` devuelve `false`) y mostrar un `BSAlert` explicativo
solo cuando el estado final sea incoherente:
- `Gravado` sin ninguna alícuota vigente en `GRILLA_ALICUOTAS`;
- `Exento` o `No gravado` con al menos una alícuota vigente;
- sin condición de venta y con al menos una alícuota vigente.

Esta regla no aplica en instalaciones con precompilador `PRJ_SANTA_ROSA`, que conservan su validación propia.

#### Scenario: Exento con alícuotas vigentes
- **WHEN** `condicion_impuesto_venta` es `Exento` y `GRILLA_ALICUOTAS` tiene al menos una fila vigente al guardar
- **THEN** el guardado se cancela con el `BSAlert` "No se puede registrar el articulo: Esta registrando el
  articulo como NO GRAVADO/EXENTO pero tiene tipos de alicuotas registradas en la grilla."

#### Scenario: Gravado sin alícuotas vigentes
- **WHEN** `condicion_impuesto_venta` es `Gravado` y todas las filas de `GRILLA_ALICUOTAS` fueron eliminadas
  al guardar
- **THEN** el guardado se cancela con el `BSAlert` "No se puede registrar el articulo: Esta registrando el
  articulo como GRAVADO pero no tiene tipos de alicuotas registradas en la grilla"

#### Scenario: Un guardado válido previo no habilita uno inválido posterior
- **WHEN** en la misma sesión del formulario se guarda un artículo válido y después, sin recargar la página,
  se intenta guardar otro artículo (o el mismo) en estado incoherente
- **THEN** el segundo guardado se cancela con el `BSAlert` correspondiente y no se persiste nada
