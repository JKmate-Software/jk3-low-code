# Tasks

## 1. Rollback

- [ ] 1.1 Extraer el DDL actual de `LIST_DET_CONTRATOS_SS_XSERV` con `extract_ddl` de `jk3-DESARROLLO` a `db-scripts/facturacion_contratos_ss_convenios/rollback/01-list_det_contratos_ss_xserv-rollback.sql` (con `SET TERM`); verificar que el archivo existe y conserva el coeficiente `NUMERIC(8,6)` original.

## 2. Redondeo del reparto por servicio

- [ ] 2.1 Aplicar `db-scripts/facturacion_contratos_ss_convenios/pendientes/01-list_det_contratos_ss_xserv-redondeo.sql` en DESARROLLO (lo ejecuta `jkmate-apply` con la confirmación del programador); verificar con `RDB$PROCEDURE_SOURCE` que contiene `ORDER BY C.IMPORTE, C.COD_SERVICIO` y que la firma (`GENERADOR`, `COD_CONTRATO` → `COD_SERVICIO`, `IMPORTE`, `DESCUENTO_APLICADO`) no cambió.
- [ ] 2.2 Verificar con un `SELECT * FROM LIST_DET_CONTRATOS_SS_XSERV(<GENERADOR>, <COD_CONTRATO>)` sobre un `SEMI_FILTRO_FACT_CONVENIOS` de DESARROLLO con una configuración de varios servicios: todos los `IMPORTE`/`DESCUENTO_APLICADO` con a lo sumo 2 decimales y, por configuración, la suma igual a `ROUND(SUM(MONTO),2)` / `ROUND(SUM(DESCUENTO_APLICADO),2)` del semi (spec: "El reparto cuadra con la cuota"). Si no hay datos en el semi, cargarlos con un fixture en `db-scripts/facturacion_contratos_ss_convenios/datos-prueba/`.
- [ ] 2.3 Verificar el caso de un servicio con `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` = 0 (devuelve 0,00 y el residuo cae en el de mayor importe) y el caso `TOTAL_SERV = 0` (una sola fila con la cuota redondeada).

## 3. Integración con la facturación

- [ ] 3.1 Generar una factura desde `abm/facturacion_contratos_ss_convenios` (`BTN_GENERAR_FACTURA`) en DESARROLLO y verificar con `SELECT` que su `DET_COMPROBANTES.IMPORTE`, `DET_COMPROBANTES_DESCUENTOS.IMPORTE` y `COMPROBANTES.MONTO_PACIENTE` tienen a lo sumo 2 decimales y que `CREDITOS.MONTO` coincide con `COMPROBANTES.TOTAL`.

## Testing

- **Testing automatizado (Playwright)**: `facturacion_contratos_ss_convenios` ya está en `playwright/formularios.json`; el smoke genérico cubre que el formulario abre sin errores (`npm test -- -g "facturacion_contratos_ss_convenios"`). No hay spec nuevo: el cambio es de SP y se valida con las consultas de los grupos 2 y 3.
- **Verificación manual**: 3.1 (generar una factura real) requiere confirmación del desarrollador con el número de comprobante generado.

## Workflow follow-up

- Archivar con `jkmate-archive` y subir la migración al repositorio central para llevar el SP a Plenitud.
