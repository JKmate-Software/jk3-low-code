## Why

En el formulario `1111111704-imputyfacturacion` (proceso `abm/imputyfacturacion`), cuando termina
una corrida de imputación y facturación solo se imprime el movimiento de fondos. Si la corrida
también emitió una factura (o una NC/ND), ese comprobante no se imprime, y el operador tiene que
buscarlo aparte para entregárselo al cliente. El formulario tiene que imprimir todos los
comprobantes que se crearon en la corrida.

## What Changes

- Al terminar la corrida, se imprimen **todos los comprobantes creados en ella** y solo esos, en
  este orden fijo:
  1. **Factura**: solo si la corrida la emitió (`PROC_PROCESAR_PAGOS_YF` devuelve
     `NRO_COMPROBANTE_FAC`).
  2. **Movimiento de fondos**: igual que hoy.
  3. **Nota de crédito**: si la corrida la emitió (`NRO_COMPROBANTE_NC`).
  4. **Nota de débito**: si la corrida la emitió (`NRO_COMPROBANTE_ND`).
- Una factura **preexistente** (imputación contra cuotas ya facturadas, que solo trae
  `NRO_COMPROBANTE_FACTURACION`) **no** se imprime: no se creó en esta corrida.
- Cada comprobante se abre en **su propia ventana de PDF**. Hoy `MostrarReporte` reutiliza siempre la
  misma ventana, con el nombre fijo `"Saldos Valorizados"`, así que un segundo PDF reemplazaría al
  primero.
- Si un comprobante no tiene reporte de impresión configurado (`PROC_GET_FORMATO_COMPROBANTE`
  devuelve `RESULTADO = 0`), se le muestra el mensaje al operador y se siguen imprimiendo los demás.
- No hay cambio visual ni estructural: no se crea, modifica ni elimina ningún control.

### Fuera de alcance

- Las ramas de impresión propias de `PRJ_SANTA_ROSA`, `PRJ_PARAGUAY` y `PRJ_AREVALO` dentro de
  `ContinuarConReport`: no se tocan. Honduras solo tiene activo `PRJ_HONDURAS` y va por la rama
  genérica.
- Reimprimir una factura preexistente o sumar un botón de reimpresión.
- Impresora fiscal (los bloques `_SesImpresoraFiscal` siguen vacíos).
- El bloque de observación del comprobante (`PROC_UPD_OBSERVACIONES_COMPROB`) de la misma función
  `continuarMovimientoFondoGuardado`: pertenece al change en curso
  `ap-imputyfacturacion-propuesta-y-observacion-comprobante` y no se mezcla acá.

## Capabilities

### New Capabilities

- `imputyfacturacion/impresion-comprobantes-generados`: qué comprobantes se imprimen al finalizar
  una corrida de imputación y facturación (solo los creados en la corrida), en qué orden (Factura,
  Movimiento de fondos, NC, ND), que cada uno abre su propia ventana y cómo se manejan los errores de
  formato sin cortar el resto.

### Modified Capabilities

- Ninguna. Las capabilities vigentes del formulario (`imputyfacturacion/observacion-comprobante-factura`,
  `imputyfacturacion/tipo-comprobante-cobro-relacionado`) no definen requirements de impresión.

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`:
  - `ContinuarConReport(cod_movimiento_fondo)` (`:433`), rama genérica `!PRJ_AREVALO` (`:506`): hoy
    hace una sola llamada a `PROC_GET_FORMATO_COMPROBANTE` con `COD_MOVIMIENTO_FONDO` y un solo
    `MostrarReporte`. Pasa a recorrer la lista ordenada de comprobantes creados.
  - `MostrarReporte(Reporte, parametros)` (`:370`): usa un nombre de ventana único por invocación.
    La comparten las ramas Paraguay/Arévalo, que abren un solo reporte cada una, así que para ellas
    el comportamiento no cambia.
  - `continuarMovimientoFondoGuardado()` (`:2604`), llamada de `:2877`: le pasa a
    `ContinuarConReport` los comprobantes creados (talonario + número), porque `COD_TALONARIO_FC/NC/ND`
    son variables locales de esta función.
- Es un evento **ya existente**: se edita el `.js` directamente en `eventos/`.

**Tools MCP para el cambio estructural**

- Ninguna. No se tocan controles ni columnas de grilla. Igual aplica el protocolo obligatorio:
  `compilar_y_previsualizar` con `exitoso: true` antes de verificar `form.html` con una lectura
  fresca.

**Cambios de BD**

- Sin cambios de esquema ni de objetos. `PROC_GET_FORMATO_COMPROBANTE` ya soporta la búsqueda por
  `COD_TALONARIO` + `NRO_COMPROBANTE` (lee `COMPROBANTES`, toma el formato del talonario y, si no
  tiene, cae en `ReporteFacturaGenerico` para Factura/NC/ND). El webservice homónimo
  (`COD_METODO_WEBSERVICE 111741472`, `DATASET_SQL`) ya expone `@COD_TALONARIO` y
  `@NRO_COMPROBANTE`. No se modifica ningún SP ni webservice, así que no hay consumidores que medir
  con `JKMT_DONDE_SE_USA`.

**Dependencias nuevas a declarar en `dependencias.json`**

- Ninguna nueva. `PROC_GET_FORMATO_COMPROBANTE` ya lo usa hoy el formulario, aunque
  `dependencias/dependencias.json` no lo declara. Es una omisión previa de ese archivo: no se linkea
  automáticamente, solo queda anotada.

**Riesgos**

- El navegador puede bloquear popups a partir del segundo `window.open` si el sitio no tiene
  permitidas las ventanas emergentes. Hoy se abre una sola y funciona. Hay que verificarlo en la
  prueba manual.

**Trazabilidad**

- Sin ticket de soporte JKmate: el problema lo reportó el desarrollador directamente.
