# Tasks

## 1. Prerrequisitos y respaldo

- [ ] 1.1 Confirmar con el desarrollador que ya creó en DESARROLLO, por fuera del sistema de migraciones,
  `PROC_ACT_TERCERO(COD_ASIENTO)` y las columnas `DET_ASIENTOS_MODULOS.TERCERO VARCHAR(100)` y
  `NRO_DOCUMENTO VARCHAR(35)` (versión de Plenitud). Verificarlo con un `SELECT` sobre `RDB$PROCEDURES` y
  `RDB$RELATION_FIELDS` por `firebird-desarrollo`. Sin esto, el script 2.3 no compila.
- [ ] 1.2 Extraer el estado actual de `PROC_GET_CUENTA_X_COND_REG_PROV` a
  `db-scripts/comprobantes_proveedores/rollback/02-proc_get_cuenta_x_cond_reg_prov-rollback.sql`
  (`extract_ddl` de `jk3-TEPIC`, envuelto en `SET TERM`; debe tener 6.138 caracteres de cuerpo y `ORDEN`
  como 2º parámetro). Su lógica es idéntica a la del script 02, que solo agrega el comentario.
- [ ] 1.3 Extraer el estado actual de `GENERAR_ASIENTO_PROV` a
  `db-scripts/comprobantes_proveedores/rollback/03-generar_asiento_prov-rollback.sql` (34.908 caracteres de
  cuerpo). El rollback de 02 y 03 se aplica en orden inverso: primero 03, después 02.
- [ ] 1.4 Antes de aplicar, guardar como referencia los renglones de `DET_ASIENTOS_MODULOS` de un asiento
  de "Factura Comprobacion" (tipo 10704, modelo 71) con reglas condicionales de IVA por artículo (para 3.3).

## 2. Base de datos (DESARROLLO, en este orden)

- [ ] 2.1 Aplicar `db-scripts/comprobantes_proveedores/pendientes/01-articulos_reglas_cond_orden.sql`
  (idempotente; no-op en DESARROLLO).
- [ ] 2.2 Aplicar `db-scripts/comprobantes_proveedores/pendientes/02-proc_get_cuenta_x_cond_reg_prov.sql`
  (misma firma y lógica; solo agrega el comentario de encabezado para que entre en la migración, design D4).
- [ ] 2.3 Aplicar `db-scripts/comprobantes_proveedores/pendientes/03-generar_asiento_prov.sql`.

## 3. Verificación en DESARROLLO

- [ ] 3.1 Cargar `db-scripts/comprobantes_proveedores/datos-prueba/asiento-iva-no-computable.sql` (modelo
  88 como en tepic-prod y marca en el tipo 10731).
- [ ] 3.2 Regenerar con el modelo 88 el asiento de un comprobante del tipo 10731 con IVA 16% y una
  retención (si no hay, cargar uno equivalente a 0-0000-00009999 de tepic-prod): cada renglón va por
  neto + su IVA a la cuenta de compra del artículo, la retención va en su propio renglón, no hay renglones
  de IVA y `BALANCEADO` da OK (spec: "IVA sumado al neto..." e "IVA no duplicado...").
- [ ] 3.3 Regenerar el asiento de referencia de 1.4 y comparar sus renglones (cuenta, Debe, Haber,
  leyenda) con los guardados: deben coincidir (spec: "Sin cambios en tipos sin la marca").
- [ ] 3.4 Verificar que los renglones de los asientos de 3.2 y 3.3 tienen `TERCERO` y `NRO_DOCUMENTO` del
  proveedor.
- [ ] 3.5 Revertir los datos de prueba con el bloque inverso del archivo de 3.1.

## 4. Antes de migrar a clientes y configurar tepic-prod

- [ ] 4.1 Revisar en `plenitud-prod` (cuando responda) la firma de `PROC_GET_CUENTA_X_COND_REG_PROV`, la
  columna `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` y si tiene alícuotas con `RESUELVE_CONDICIONAL = 1`, y
  probar en una copia de un cliente que `PROC_GET_CUENTA_X_COND_REG_PROV` (6 parámetros) se altera sin error
  con su `GENERAR_ASIENTO_PROV` viejo dependiendo de él (design, Risks).
- [ ] 4.2 Dejar al desarrollador el SQL de configuración de tepic-prod de `design.md` ("Configuración
  posterior en tepic-prod"), para aplicar con su ok puntual una vez migrados los SPs y confirmado con
  contabilidad el efecto de la marca en la DIOT y el traslado de IVA.
