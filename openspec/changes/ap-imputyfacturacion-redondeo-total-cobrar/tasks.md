# Tasks

## 1. Redondeo del total en el front

- [ ] 1.1 En `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`, agregar el helper
  `redondearMoneda(valor)` basado en `D_CANT_DECIMALES` (design, decisión 1).
- [ ] 1.2 En `SumaTatal()`, aplicar `redondearMoneda` a `Total`, `PuniTotal`, `GastosTotal` y `DescuentoTotal`
  antes de asignar `IMPUTYFACT.TOTAL` y de escribir `pTotal`, `lblcancelar`, `lblTotal`, `lblPunitorios`,
  `lblValorGastoGral` y `lblValorDescuentoGral`. Las líneas reemplazadas se comentan con fecha y el nombre del
  change, no se borran.
- [ ] 1.3 En `continuaGrabacionDespuesDeValidacionDescuentos()`, redondear con `redondearMoneda` las dos
  asignaciones de `movFondo.SALDO_HABER` (decisión 2).
- [ ] 1.4 Releer en frío `1111111704-FORM_SCRIPTS.js` completo contra el original: que no falte código fuera de
  los bloques tocados (el VFS reemplaza el archivo entero).
- [ ] 1.5 `compilar_y_previsualizar` del formulario y esperar `exitoso: true`.

## 2. Testing

- [ ] 2.1 Testing automatizado (Playwright): `imputyfacturacion` ya está en `playwright/formularios.json`; lo
  cubre el smoke genérico `playwright/specs/_smoke.spec.js` con `npm test -- -g "imputyfacturacion"`. No hay
  spec puntual que escribir.
- [ ] 2.2 Verificación manual (requiere confirmación del desarrollador, con captura): en una base PRJ_TEPIC,
  seleccionar cuotas cuya suma exacta sea de 2 decimales (p. ej. el caso de `COD_TRANSACCION` 318364: 0,7 +
  5 × 53,28 + 4 × 37,16 + 36,47) y verificar que `lblTotal` muestra 452,21 y que en `movimientosfondos` la
  cuenta a acreditar trae `IMPORTE` 452,21 y `SALDO` 0.
