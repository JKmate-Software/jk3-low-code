# Tasks

## 1. Preparación

- [x] 1.1 Extraer el DDL actual de `PROC_INSERT_SEMI_DET_PROV_ALI` con `extract_ddl` (`jk3-DESARROLLO`) y guardarlo, envuelto en `SET TERM`, en `db-scripts/ordenescompra/rollback/01-PROC_INSERT_SEMI_DET_PROV_ALI-rollback.sql`. Verificar: el archivo existe y su cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual (sigue usando `:MONTO_IVA` = `D.IVA` en ambos `INSERT`).
- [x] 1.2 Aplicar desde la GUI de ClienteFlutterMigraciones el script central pendiente #37 (`apt-asiento-prov-iva-no-computable`) si el desarrollador lo confirma, para verificar el asiento contra la versión vigente de `GENERAR_ASIENTO_PROV`. Verificar: `--pendientes` ya no lista el #37.
- [x] 1.3 Extraer el DDL actual de `JKMT_TOTAL_IMPORTE_ART_PROV` y `JKMT_TOTAL_IMPORTE_ART_PROV_NET` (`extract_ddl`) y guardarlos, envueltos en `SET TERM`, en `db-scripts/ordenescompra/rollback/02-JKMT_TOTAL_IMPORTE_ART_PROV-rollback.sql` y `03-JKMT_TOTAL_IMPORTE_ART_PROV_NET-rollback.sql`. Verificar: el cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual (`SUM(NETO_TOTAL)` en ambos; `TOTAL_AUX = PRECIO_UNITARIO + IVA` en `_NET`).

## 2. Corrección de los SPs

- [x] 2.1 Aplicar `db-scripts/ordenescompra/pendientes/01-PROC_INSERT_SEMI_DET_PROV_ALI.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar: `describe-procedure PROC_INSERT_SEMI_DET_PROV_ALI` muestra el `CASE` por `ES_PERCEPCION`/`ES_IVA` y la misma firma (`PCOD_COMPROBANTE_PROV`, `ES_NETO` → `ERROR`, `RESULTADO`); el webservice `insSemiDetAlicuotas` responde `RESULTADO = 1`.
- [x] 2.2 Escribir `db-scripts/ordenescompra/pendientes/02-JKMT_TOTAL_IMPORTE_ART_PROV.sql` (`CREATE OR ALTER`, misma firma: `NETO_TOTAL` = `MAX(NETO_TOTAL)` de `JKMT_TOTAL_IMP_ART_PROV_INV`; `IVA`/`IMPUESTO`/`PERCEP_IVA`/`PERCEP_IMPUESTO` = `SUM` sobre `JKMT_TOTAL_IMP_ART_PROV(:COD_ARTICULO, neto, :COD_PROVEEDOR, :FECHA_HASTA)`; resto igual) y aplicarlo en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar con `execute-query`: `LEFBOV1.4`, monto 2.897.998,95, proveedor 1073741831 → `NETO_TOTAL` 2.587.499,06, `IVA` 258.749,91, `IMPUESTO` 51.749,98 (±0,01); `LEFBOV1.5` (solo IVA) y `LEFBOV1.6` (solo impuesto) devuelven lo mismo que antes de aplicar (tomar la foto antes).
- [x] 2.3 Escribir `db-scripts/ordenescompra/pendientes/03-JKMT_TOTAL_IMPORTE_ART_PROV_NET.sql` (`CREATE OR ALTER`, misma firma: `MAX(NETO_TOTAL)`; `TOTAL_AUX = PRECIO_UNITARIO + IVA + IMPUESTO + PERCEP_IVA + PERCEP_IMPUESTO`; resto igual) y aplicarlo en DESARROLLO (mismo grupo de confirmación que 2.2). Verificar: `LEFBOV1.4`, monto 1.000.000 → `NETO_TOTAL` 1.000.000, `IVA` 100.000, `IMPUESTO` 20.000; `LEFBOV1.5` y `LEFBOV1.6` sin cambios respecto de la foto previa.

## 3. Diagnóstico de históricos

- [x] 3.1 Revisar que `db-scripts/ordenescompra/datos-prueba/ap-ticket-75240-diagnostico-impuesto-alicuotas.sql` corre sin error en DESARROLLO (`execute-query`, solo lectura) y dejar indicado en el cierre que se corre en la base de Valles Unidos para medir comprobantes afectados. Verificar: la consulta devuelve filas o vacío sin error.

## 4. Verificación funcional

> Datos de prueba cargados directo en DESARROLLO (2026-12-09), para ubicarlos/revertirlos:
> - `TIPOS_ALICUOTAS` 47 'PRUEBA 75240 HONORARIOS' (Impuesto, alícuota 70 'AG RET IIBB 2%' compra y venta).
> - `ARTICULOS_TIPOS_ALICUOTAS` ('LEFBOV1.6' FERETRO BOVEDA 1.6, 47) + `UPDATE ... SET LIQUIDA_AUTOMATICAMENTE = 0` en ('LEFBOV1.6', 13) (antes 1) → solo impuesto 2%; ('LEFBOV1.4' FERETRO BOVEDA 1.4, 47) → IVA 10% + impuesto 2%; ambos `LIQUIDA_AUTOMATICAMENTE = 1` (artículos con `BIEN_COMPRAS = 1`, los que trae el buscador). `LEFBOV1.5` (solo IVA, sin cambios) para la regresión.
> - `PROVEEDORES_TIPOS_ALICUOTAS` (1073741831 ROSANA MABEL RAMIREZ, 47, `LIQUIDA = 1`).
> - (Se probó primero con SERVCIRUG/SERVCATE, que no son `BIEN_COMPRAS`, y con E.S001, que es `Exento`: esos cambios ya se revirtieron.)

- [x] 4.1 En DESARROLLO, configurar (o ubicar) un artículo de honorarios y un proveedor con solo una alícuota de impuesto que liquida automáticamente; en `abm/ordenescompra` modalidad `FACTURACIONPROVEEDORES` cargar una línea, presionar `btnCerrar` y verificar con `execute-query` que `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` de esa alícuota = `IMPUESTO` de la grilla y `SEMI_COMPROBANTES_PROVEEDORES.IMPUESTO` igual.
- [x] 4.2 Grabar ese comprobante (`btnGrabar`) sin abrir `btnEditarAlicuotas`. Verificar: `COMPROBANTES_PROVEEDORES.IMPUESTO`, `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` y el asiento generado (`ASIENTOS_MODULOS`/`DET_ASIENTOS_MODULOS` del comprobante) incluyen el impuesto.
- [x] 4.3 Regresión e IVA + impuesto (después de 2.2 y 2.3): en `FACTURACIONPROVEEDORES`, con asiento modelo "FAC COMPRAS", cargar una línea `LEFBOV1.4` (IVA 10% + impuesto 2%) y otra `LEFBOV1.5` (solo IVA) y cerrar. Verificar: la grilla separa IVA e impuesto de `LEFBOV1.4` (impuesto = 2% del neto); en `SEMI_DET_COMP_PROV_ALICUOTAS` cada alícuota toma el monto de su línea (IVA → `IVA`, impuesto → `IMPUESTO`); la línea `LEFBOV1.5` queda igual que antes; "Editar alícuotas" sigue recalculando al cambiar la base.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `ordenescompra`, `generar_orden_compra` y `recepcion_mercaderia` ya están en `playwright/formularios.json`; el ritual smoke genérico los cubre (`npm test -- -g "ordenescompra|generar_orden_compra|recepcion_mercaderia"`), después de aplicar 2.2 y 2.3. No hay spec nuevo: el cambio es solo de SPs. Verificar: el smoke pasa. (El de `ordenescompra` ya pasó tras 2.1.)
  - 2026-12-09, `--project=DESARROLLO`: 3 pasados (`ordenescompra`, `recepcion_mercaderia`). `generar_orden_compra` falla con el alert "Input string was not in a correct format." al ejercitar los combos: el formulario solo se abre desde `circuitos_posibles` (confirmado por el desarrollador), así que la apertura suelta no es un caso válido y la falla es ajena al change.
- [x] 5.2 Testing con Claude in Chrome: reproducir los casos 4.1 y 4.2 en la instancia web de DESARROLLO (carga, Cerrar, Grabar sin Editar alícuotas) y dejar captura del pie de totales y del asiento.

## Workflow follow-up

- Anotar como deuda `JKMT_TOTAL_IMP_ART_PROV_INV` (corta en la primera alícuota y calcula contra el bruto), fuera de este change por sus otros consumidores.
- Archivar con `jkmate-archive`: subir la migración de los tres SPs al repositorio central y enviar el formulario `1002011537` (tomado, sin cambios) o liberarlo.
- Correr el diagnóstico en la base de Valles Unidos y decidir con el cliente la corrección de históricos (fuera de este change).
