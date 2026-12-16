# Emisión de Chequeras (1111210210) - guía técnica

## Reglas de negocio

- La emisión llama a `PROC_GENCUPONES_EMITIRFECHA` con cuatro fechas de la pantalla: `FECHA_DESDE` (Cuotas con vencimiento desde), `FECHA_HASTA` (Cuotas con vencimiento hasta), `DESDE_FECHA_IMPAGA` (Excluir clientes con impagas vencidas hasta) y `FECHA_GENERACION` (Fecha de los comprobantes). Las cantidades de meses solo calculan las fechas desde hoy; al SP llegan las fechas que se ven.
- Valores al abrir: desde = hoy, hasta = hoy + 1 mes, excluir = 18/04/2000, fecha de los comprobantes = hoy. Con esos valores no entran cuotas atrasadas.
- Obligatorios: período de emisión, talonario y tipo de comprobante (validación en pantalla y en el SP), y al menos un vencimiento.
- Antes de seleccionar cuotas, `GEN_CUOTAS_EMITIR_COMP_FECHAS` genera las cuotas faltantes hasta `FECHA_HASTA` (`GENERAR_CUOTAS_PERIODICAS`) para todas las configuraciones que pasan los filtros, o solo las del cliente si se cargó uno.
- Configuraciones alcanzadas: estado de deuda con `ACTIVA = 1`, filtradas por estados de deuda, zona de cobranza (la del medio de cobro de la configuración) y categoría de cuota. Una grilla de filtro sin filas seleccionadas equivale a todas.
- Se excluye la configuración completa si tiene alguna cuota impaga, no anulada y no rendida con vencimiento menor o igual a `DESDE_FECHA_IMPAGA` (desde la fecha de suspensión de la configuración, si tiene).
- Entran las cuotas impagas, no anuladas, no rendidas, sin emitir (sin `FECHA_EMISION`, sin `NRO_COMPROBANTE_EMISION` y sin preimpresión) con `FECHA_VENCIMIENTO` entre desde y hasta, y posteriores a la fecha de suspensión.
- Vencimientos del cupón: se graban en lote con `PROC_INS_SEMI_FILTRO_COMP_VENC` antes de emitir y se descartan siempre después (`PROC_DEL_SEMI_FILTRO_COMP_VENC`). Validaciones: fecha obligatoria, fechas estrictamente crecientes, punitorio y descuento no negativos, descuento en porcentaje hasta 100, tipo de monto del dominio `TIPO_MONTO` (Importe o Porcentaje).
- La emisión deja preimpresiones (`COD_PREIMPRESION` en las cuotas); el número de comprobante se asigna al imprimir.
- "Emitir como Próx. Emisión" viaja como `ES_PROXIMA_EMISION`. Por cada preimpresión, `CARGOS_INGRESAR_EMISION` la agrega al cargo activo (`COMPROBANTES_CARGOS`) del cobrador de la zona del medio de cobro para ese período, en `DET_COMPROBANTES_CARGOS` con `PROXIMA_EMISION`. Con 1, la cobranza y la comisión del período la excluyen (`COBRANZA_COBRADOR2`, `PROC_COBRADOR_COMISION`) y el resumen de cobrado no la cuenta como emitida. Sin cargo activo para ese cobrador y período, no se agrega a ningún cargo.
- "Por Modalidad" y "Por Cobrador" solo filtran la lista de zonas que trae Actualizar (`getZonaCobranXPerEmi`); "Por Cobrador" exige período elegido.
- Abierto desde un módulo sin tipos de comprobante habilitados para la caja del usuario (por ejemplo Módulo Central) el combo de tipos queda vacío y no se puede emitir.

## Variantes (precompiladores)

- **PRJ_ZUNDA**: un cupón por configuración que agrupa todas sus cuotas del rango (`A_EMITIR_COMPROBANTES_FECH_GRUP` y `EMITIR_COMP_FECHAS_CONF_FDD_FHH`). Cada vencimiento del cupón se guarda con su recargo; en porcentaje, el recargo es el monto del cupón por el porcentaje sobre 100.
- **Sin PRJ_ZUNDA**: un comprobante por cuota (`A_EMITIR_COMPROBANTES_FECHAS5` y `EMITIR_COMP_FECHAS_CONF2`).
- **PRJ_AREVALO**: el cliente es obligatorio para emitir.
