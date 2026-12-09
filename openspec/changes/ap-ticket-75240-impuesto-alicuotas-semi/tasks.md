# Tasks

## 1. Preparación

- [ ] 1.1 Extraer el DDL actual de `PROC_INSERT_SEMI_DET_PROV_ALI` con `extract_ddl` (`jk3-DESARROLLO`) y guardarlo, envuelto en `SET TERM`, en `db-scripts/ordenescompra/rollback/01-PROC_INSERT_SEMI_DET_PROV_ALI-rollback.sql`. Verificar: el archivo existe y su cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual (sigue usando `:MONTO_IVA` = `D.IVA` en ambos `INSERT`).
- [ ] 1.2 Aplicar desde la GUI de ClienteFlutterMigraciones el script central pendiente #37 (`apt-asiento-prov-iva-no-computable`) si el desarrollador lo confirma, para verificar el asiento contra la versión vigente de `GENERAR_ASIENTO_PROV`. Verificar: `--pendientes` ya no lista el #37.

## 2. Corrección del SP

- [ ] 2.1 Aplicar `db-scripts/ordenescompra/pendientes/01-PROC_INSERT_SEMI_DET_PROV_ALI.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar: `describe-procedure PROC_INSERT_SEMI_DET_PROV_ALI` muestra el `CASE` por `ES_PERCEPCION`/`ES_IVA` y la misma firma (`PCOD_COMPROBANTE_PROV`, `ES_NETO` → `ERROR`, `RESULTADO`); el webservice `insSemiDetAlicuotas` responde `RESULTADO = 1`.

## 3. Diagnóstico de históricos

- [ ] 3.1 Revisar que `db-scripts/ordenescompra/datos-prueba/ap-ticket-75240-diagnostico-impuesto-alicuotas.sql` corre sin error en DESARROLLO (`execute-query`, solo lectura) y dejar indicado en el cierre que se corre en la base de Valles Unidos para medir comprobantes afectados. Verificar: la consulta devuelve filas o vacío sin error.

## 4. Verificación funcional

- [ ] 4.1 En DESARROLLO, configurar (o ubicar) un artículo de honorarios y un proveedor con solo una alícuota de impuesto que liquida automáticamente; en `abm/ordenescompra` modalidad `FACTURACIONPROVEEDORES` cargar una línea, presionar `btnCerrar` y verificar con `execute-query` que `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` de esa alícuota = `IMPUESTO` de la grilla y `SEMI_COMPROBANTES_PROVEEDORES.IMPUESTO` igual.
- [ ] 4.2 Grabar ese comprobante (`btnGrabar`) sin abrir `btnEditarAlicuotas`. Verificar: `COMPROBANTES_PROVEEDORES.IMPUESTO`, `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` y el asiento generado (`ASIENTOS_MODULOS`/`DET_ASIENTOS_MODULOS` del comprobante) incluyen el impuesto.
- [ ] 4.3 Regresión: cerrar una factura con una línea solo con IVA y otra con IVA + impuesto. Verificar: el IVA queda igual que antes y la alícuota de impuesto toma el `IMPUESTO` de su línea; "Editar alícuotas" sigue recalculando al cambiar la base.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `ordenescompra` ya está en `playwright/formularios.json`; el ritual smoke genérico lo cubre (`npm test -- -g "ordenescompra"`). No hay spec nuevo: el cambio es solo de SP. Verificar: el smoke pasa.
- [ ] 5.2 Testing con Claude in Chrome: reproducir los casos 4.1 y 4.2 en la instancia web de DESARROLLO (carga, Cerrar, Grabar sin Editar alícuotas) y dejar captura del pie de totales y del asiento.

## Workflow follow-up

- Archivar con `jkmate-archive`: subir la migración del SP al repositorio central y enviar el formulario `1002011537` (tomado, sin cambios) o liberarlo.
- Correr el diagnóstico en la base de Valles Unidos y decidir con el cliente la corrección de históricos (fuera de este change).
