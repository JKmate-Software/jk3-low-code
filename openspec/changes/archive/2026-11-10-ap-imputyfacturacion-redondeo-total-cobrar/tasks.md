# Tasks

## 1. Redondeo del total en el front

- [x] 1.1 En `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`, agregar el helper
  `redondearMoneda(valor)` basado en `D_CANT_DECIMALES` (design, decisión 1).
- [x] 1.2 En `SumaTatal()`, aplicar `redondearMoneda` a `Total`, `PuniTotal`, `GastosTotal` y `DescuentoTotal`
  antes de asignar `IMPUTYFACT.TOTAL` y de escribir `pTotal`, `lblcancelar`, `lblTotal`, `lblPunitorios`,
  `lblValorGastoGral` y `lblValorDescuentoGral`. Las líneas reemplazadas se comentan con fecha y el nombre del
  change, no se borran.
- [x] 1.3 En `continuaGrabacionDespuesDeValidacionDescuentos()`, redondear con `redondearMoneda` las dos
  asignaciones de `movFondo.SALDO_HABER` (decisión 2).
- [x] 1.4 Releer en frío `1111111704-FORM_SCRIPTS.js` completo contra el original: que no falte código fuera de
  los bloques tocados (el VFS reemplaza el archivo entero).
- [x] 1.5 `compilar_y_previsualizar` del formulario y esperar `exitoso: true`.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): `imputyfacturacion` ya está en `playwright/formularios.json`; lo
  cubre el smoke genérico `playwright/specs/_smoke.spec.js` con `npm test -- -g "imputyfacturacion"`. No hay
  spec puntual que escribir.
- [x] 2.2 Verificación manual (requiere confirmación del desarrollador, con captura): en una base PRJ_TEPIC,
  seleccionar cuotas cuya suma exacta sea de 2 decimales (p. ej. el caso de `COD_TRANSACCION` 318364: 0,7 +
  5 × 53,28 + 4 × 37,16 + 36,47) y verificar que `lblTotal` muestra 452,21 y que en `movimientosfondos` la
  cuenta a acreditar trae `IMPORTE` 452,21 y `SALDO` 0.
  > 2026-11-10: el desarrollador la dio por superada sin reproducir el caso en PRJ_TEPIC (no disponible), en base a la prueba del helper con node: suma del caso real 452.2099999999999 → 452.21; con 0 decimales, 1234.6 → 1235.
