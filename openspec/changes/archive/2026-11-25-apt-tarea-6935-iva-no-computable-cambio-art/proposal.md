**Tarea JKmate:** #6935 -- Permitir cambiar artículo exento <-> IVA 0% en comprobantes de proveedores contabilizados

# Proposal

## Why

En `abm/modificarComprobantesProveedores`, el cambio de artículo de un renglón de un comprobante contabilizado exige que el artículo nuevo tenga la misma cuenta de compra y la misma alícuota (tarea 6892), con la única excepción del par Exento ↔ IVA 0% (change archivado `apt-tarea-6935-exento-iva0-contabilizado`). Cuando el tipo del comprobante tiene `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE = 1`, esa restricción no hace falta: `GENERAR_ASIENTO_PROV` netea el IVA del renglón con su neto en la cuenta de compra del artículo (`CP_DARTNET`/`CP_DCONNET` = `NETO + NO_GRAVADO + EXENTO` + IVA del renglón, spec `comprobantes_proveedores/asiento-iva-no-computable`). Mientras la cuenta y el total sin percepciones del renglón no cambien, el asiento es el mismo con cualquier configuración de IVA del artículo nuevo. Hoy el usuario tiene que descontabilizar para corregir el artículo de estos comprobantes.

## What Changes

- **Contabilizado de tipo IVA no computable.** El cambio de artículo deja de exigir la misma alícuota: se admite cualquier artículo con la misma `COD_CUENTA_COMPRA` (la cuenta se sigue validando igual que hoy).
- **Importes recalculados con el artículo nuevo** (decisión del desarrollador, 2026-11-24). El renglón nuevo conserva `TOTAL`, `CANTIDAD` y las percepciones/retenciones del original; la base `TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO` se reparte en `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` según la alícuota de compra del artículo nuevo para el proveedor a la fecha del comprobante. `IMPORTE` se recalcula como `(NETO + NO_GRAVADO + EXENTO) / CANTIDAD`.
- **Filas de alícuota regeneradas.** Las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ES_IVA = 1` del renglón se reemplazan por las del artículo nuevo (incluida la 102 con `IMPORTE` 0 si es IVA 0%). Las filas de retenciones/percepciones (`ES_IVA = 0`) pasan al renglón nuevo sin cambios.
- **Cabecera ajustada por diferencia.** `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` de `COMPROBANTES_PROVEEDORES` se ajustan por la diferencia entre el renglón nuevo y el original; su `TOTAL` y sus cuotas no cambian.
- **Se rechaza** (con `MENSAJE_ERROR`) cuando el asiento cambiaría o no se puede calcular: el renglón original o el artículo nuevo tienen `IMPUESTO` distinto de 0, el artículo nuevo genera percepciones propias, o no tiene alícuota de compra para el proveedor ni es exento o no gravado.
- **Sin cambios:**
  - los tipos sin la marca (siguen con la regla de misma alícuota y el par Exento ↔ IVA 0%);
  - los comprobantes no contabilizados;
  - el asiento de módulo y el asiento contable;
  - la división de renglón;
  - el JS y la estructura del formulario.

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `modificarComprobantesProveedores/cambio-articulo-renglon`:
  - "Validaciones del artículo nuevo" no exige la misma alícuota en un contabilizado de tipo IVA no computable, y suma los rechazos propios de ese caso.
  - "Filas de alícuota del renglón en un comprobante contabilizado" agrega la regeneración de las filas de IVA en ese caso.
  - Se agrega el requisito "Cambio de artículo en un contabilizado de tipo IVA no computable" (importes recalculados y cabecera ajustada).

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`, sin cambios. El JS (`FORM_SCRIPTS.js`: `calcularCambioArticulo`, `confirmarCambioArticulo`) ya muestra los importes y el `MENSAJE_ERROR` que devuelve la base.
- **Tools MCP (estructura)**: ninguna.
- **BD**: sin cambios de esquema. Scripts en `db-scripts/modificarComprobantesProveedores/`:
  - `PRV_ALI_CAMBIO_ART_PROV` (nuevo, privado): impuestos del artículo nuevo por alícuota sobre la base del renglón. Única definición del cálculo, que usan los dos SPs siguientes.
  - `PRV_CALC_CAMBIO_ART_PROV` (modificado, misma firma): rama de IVA no computable en un contabilizado, con `TIPO_RECLASIF` 3.
  - `PROC_UPD_CAMBIO_ART_RENG_PROV` (modificado, misma firma): con `TIPO_RECLASIF` 3 regenera las filas de IVA del renglón y ajusta la cabecera.
  - `PRV_CALC_DIV_RENGLON_PROV` (modificado, misma firma): en el cambio de artículo (`P_MIN_DESTINOS = 1`) de un tipo con `IVA_NO_COMPUTABLE = 1` no exige la misma alícuota (design D6). Llamadores: `PRV_CALC_CAMBIO_ART_PROV` y la división (`PROC_INS_DIV_RENGLON_PROV`, `PROC_GET_CALC_DIV_RENG_PROV`, que pasan 2 y no cambian; riesgo BAJO).
- **Consumidores (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`)**:
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_UPD_CAMBIO_ART_RENG_PROV`, misma firma, lógica interna nueva.
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_SET_CAMBIO_ART_RENG_PROV`, a través de `PRV_CALC_CAMBIO_ART_PROV`; misma firma, cambia la previsualización en el caso nuevo.
  - `PRV_CALC_CAMBIO_ART_PROV` (riesgo BAJO): `TIPO_RECLASIF` suma el valor 3; `JKMT_DONDE_SE_USA` no le encuentra consumidores directos y `RDB$DEPENDENCIES` solo lista `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.
- **DIOT**: los renglones cambiados pasan a clasificarse según el artículo nuevo (es el objetivo). Las filas de IVA nuevas quedan con cuentas de traslado nulas; las completa `PRV_ACT_CTAS_PROV_ALI` al generar el borrador (spec `exportar_diot/comprobante-construccion-diot`). El traslado de IVA ya excluye estos tipos.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
