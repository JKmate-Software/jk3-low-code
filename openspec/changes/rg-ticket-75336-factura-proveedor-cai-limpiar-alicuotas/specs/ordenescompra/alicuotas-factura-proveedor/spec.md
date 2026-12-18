## ADDED Requirements

### Requirement: Aviso y corte si las alícuotas no se graban

Al cerrar la carga (`btnCerrar`), `grabarSemiDetCompProvAlicuota()` SHALL mostrar un `BSAlert` y
devolver un texto de error no vacío cuando:

- falla la invocación de `insSemiDetAlicuotas` (`callbackError`), con el detalle del error; o
- `insSemiDetAlicuotas` (`PROC_INSERT_SEMI_DET_PROV_ALI`) devuelve `RESULTADO = 0`, con su campo `ERROR`.

`btnCerrar` SHALL revisar el valor devuelto y, si no está vacío, no seguir con el cierre del comprobante.
Si las alícuotas se graban bien, el flujo SHALL seguir igual que antes.

#### Scenario: El SP rechaza las alícuotas
- **WHEN** `PROC_INSERT_SEMI_DET_PROV_ALI` devuelve `RESULTADO = 0` con `ERROR = 'NO SE PUEDEN INGRESAR LAS ALICUOTAS PROVEEDORE'`
- **THEN** se muestra un `BSAlert` con ese error y `btnCerrar` no avanza

#### Scenario: Falla la invocación
- **WHEN** la llamada a `insSemiDetAlicuotas` termina en `callbackError` (por ejemplo, una excepción del SP)
- **THEN** se muestra un `BSAlert` con el detalle del error y `btnCerrar` no avanza

#### Scenario: Alícuotas grabadas (sin regresión)
- **WHEN** `insSemiDetAlicuotas` devuelve `RESULTADO = 1`
- **THEN** `btnCerrar` sigue con el cierre como hasta ahora

### Requirement: Medellín graba el monto de cada alícuota según su tipo

La base de Medellín SHALL tener la versión de `PROC_INSERT_SEMI_DET_PROV_ALI` del ticket 75240, de modo
que se cumpla en Medellín el requisito "Monto de cada alícuota según su tipo al cerrar la carga" (IVA de
la línea para alícuotas de IVA, impuesto de la línea para alícuotas de impuesto, percepción calculada
para percepciones).

#### Scenario: Factura con IVA y un impuesto en Medellín
- **WHEN** en `medellin-test` se cierra una factura cuya línea tiene IVA e impuesto
- **THEN** en `SEMI_DET_COMP_PROV_ALICUOTAS` la alícuota de IVA queda con el IVA de la línea y la de impuesto con el impuesto de la línea
