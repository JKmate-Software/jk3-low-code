# Tasks

## 1. Prerrequisitos y respaldo

- [x] 1.1 Confirmar con el desarrollador que ya creó en DESARROLLO `PROC_ACT_TERCERO(COD_ASIENTO)` y las
  columnas `DET_ASIENTOS_MODULOS.TERCERO VARCHAR(100)` y `NRO_DOCUMENTO VARCHAR(35)` (versión de Plenitud).
  Verificarlo con un `SELECT` sobre `RDB$PROCEDURES` y `RDB$RELATION_FIELDS` por `firebird-desarrollo`. Sin
  esto, el script 2.3 no compila.
- [x] 1.2 Extraer el estado actual de `PROC_GET_CUENTA_X_COND_REG_PROV` a
  `db-scripts/comprobantes_proveedores/rollback/02-proc_get_cuenta_x_cond_reg_prov-rollback.sql`
  (`extract_ddl` de `jk3-TEPIC`, envuelto en `SET TERM`; debe tener 6.138 caracteres de cuerpo y `ORDEN`
  como 2º parámetro). Su lógica es idéntica a la del script 02, que solo agrega el comentario.
- [x] 1.3 Extraer el estado actual de `GENERAR_ASIENTO_PROV` a
  `db-scripts/comprobantes_proveedores/rollback/03-generar_asiento_prov-rollback.sql` (34.908 caracteres de
  cuerpo). El rollback de 02 y 03 se aplica en orden inverso: primero 03, después 02.
- [x] 1.4 Antes de aplicar, guardar como referencia los renglones de `DET_ASIENTOS_MODULOS` de un asiento
  de "Factura Comprobacion" (tipo 10704, modelo 71) con reglas condicionales de IVA por artículo (para 3.3).
- [x] 1.5 Adoptar a este change, con `SPDB_ADOPTAR_CAMBIOS_CHANGE` y ok del desarrollador sobre las filas
  mostradas, las filas de `DB_AUDITORIA_CAMBIOS` de 1.1 (`ALTER TABLE DET_ASIENTOS_MODULOS` y
  `CREATE PROCEDURE PROC_ACT_TERCERO`), para que viajen en la migración antes de `GENERAR_ASIENTO_PROV`.
  Después el desarrollador borró la fila del `ALTER TABLE DET_ASIENTOS_MODULOS` (803): las columnas de
  tercero viajan como prerequisito (design D5). Quedan 804, 805 y 806.

## 2. Base de datos (DESARROLLO, en este orden)

Las altas idempotentes de columnas (01 `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` y 04
`ALICUOTAS.RESUELVE_CONDICIONAL`) se sacaron del change: respetando el esquema de migraciones, las columnas
que falten en un cliente se agregan como prerequisitos (design D5).

- [x] 2.2 Aplicar `db-scripts/comprobantes_proveedores/pendientes/02-proc_get_cuenta_x_cond_reg_prov.sql`
  (misma firma y lógica; solo agrega el comentario de encabezado para que entre en la migración, design D4).
- [x] 2.3 Aplicar `db-scripts/comprobantes_proveedores/pendientes/03-generar_asiento_prov.sql`.

## 3. Verificación en DESARROLLO

- [x] 3.1 Cargar `db-scripts/comprobantes_proveedores/datos-prueba/asiento-iva-no-computable.sql` (marca
  en el tipo 10731, que ya usa el modelo 71).
- [x] 3.2 Regenerar con el modelo 71 el asiento de un comprobante del tipo 10731 con IVA 16% y una
  retención (si no hay, cargar uno equivalente a 0-0000-00009999 de tepic-prod): cada renglón va por
  neto + su IVA a la cuenta de compra del artículo, la retención va en su propio renglón, no hay renglones
  de IVA y `BALANCEADO` da OK (spec: "IVA sumado al neto..." e "IVA no duplicado...").
  Hecho con el comprobante 22854 (tipo 10432, marcado temporalmente): el único 10731 con IVA y retención
  (6651) está contabilizado. Detalle en `referencia-asiento-10704.md`.
- [x] 3.3 Regenerar el asiento de referencia de 1.4 y comparar sus renglones (cuenta, Debe, Haber,
  leyenda) con los guardados: deben coincidir (spec: "Sin cambios en tipos sin la marca").
- [x] 3.4 Verificar que los renglones de los asientos de 3.2 y 3.3 tienen `TERCERO` y `NRO_DOCUMENTO` del
  proveedor.
- [x] 3.5 Revertir los datos de prueba con el bloque inverso del archivo de 3.1.

## 4. Antes de migrar a clientes y configurar tepic-prod

- [x] 4.1 Revisar en `plenitud-prod` (cuando responda) la firma de `PROC_GET_CUENTA_X_COND_REG_PROV`, la
  columna `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` y si tiene alícuotas con `RESUELVE_CONDICIONAL = 1`
  (resultado: 5 parámetros, `ORDEN` presente, `ALICUOTAS.RESUELVE_CONDICIONAL` ausente también en Honduras
  => prerequisito al migrar, design D5).
- [x] 4.2 Dejar al desarrollador el SQL de configuración de tepic-prod de `design.md` ("Configuración
  posterior en tepic-prod"), para aplicar con su ok puntual una vez migrados los SPs y confirmado con
  contabilidad el efecto de la marca en la DIOT y el traslado de IVA.

Después de archivar y subir la migración (operación del desarrollador, fuera de este change): capturar con
`SPDB_EJECUTAR_PREREQUISITO(<COD_SCRIPT>, 'TABLE', ...)` las columnas que falten en cada cliente al aplicarla
(tepic-prod: `DET_ASIENTOS_MODULOS.TERCERO`/`NRO_DOCUMENTO`; Plenitud y Honduras:
`ALICUOTAS.RESUELVE_CONDICIONAL`), y antes de migrar Plenitud comparar asientos del modelo 75 (design, Risks).
