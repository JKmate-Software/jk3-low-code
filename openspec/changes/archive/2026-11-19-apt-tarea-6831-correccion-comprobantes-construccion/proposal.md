**Tarea JKmate:** #6831 -- Crear tipo de comprobante de compras para facturas de construcción con tratamiento especial en la DIOT
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

El change `apt-tarea-6831-diot-comprobante-construccion` creó en tepic-prod el tipo "Factura Construccion"
(`COD_TIPO_COMPROBANTE` 10941, `ES_CONSTRUCCION_DIOT` = 1) y corrigió 6 facturas de prueba. El cliente
mandó la planilla completa (`workspace/Correcion Construccion.xlsx`, 118 facturas de enero a noviembre de
2026 de 6 proveedores). Esas facturas siguen cargadas como "Factura Compras" (10432) o "Factura Gastos"
(10700), con todo el total en `EXENTO` o `NO_GRAVADO`. Así, la DIOT no las informa como construcción (neto
en la columna 12 y el IVA en la 38).
Además, la configuración de IVA de tres conceptos no coincide con la planilla.

## What Changes

- Configuración de IVA de los conceptos según la planilla (columna TASA). Hoy hay tres diferencias en
  tepic-prod:
  - `CPRO-0002` (pasto): pasa del 16% (alícuota 77) al 0% (alícuota 102, tipo 55).
  - `CPRO-0003` (tierra negra): pasa del 0% (102) al 16% (77).
  - `CPRO-0004` (construcción de criptas): hoy figura como 'No gravado' y sin alícuota. Alguien lo cambió
    después de la corrida del 2026-11-18, que lo había dejado al 16%. Vuelve al 16% (77).
  - `CPRO-0001`, `CPRO-0009` y `CPRO-0012` ya están al 16%, como pide la planilla. No se tocan.
- Cambio de tipo a 10941 de los 110 comprobantes de la planilla que todavía no lo tienen: 11 de 10432 y 99
  de 10700. Los otros 8 ya tienen el tipo 10941 y el IVA discriminado.
- Corrida del SP descartable `TMP_CORREGIR_IVA_CONSTRUCCION` (ya existe en tepic-prod) desde el
  2026-01-01. Discrimina el IVA de los 110 renglones según la alícuota del concepto: 107 al 16% y 3 al 0%
  (pasto). El total no cambia y el asiento tampoco.
- Sin código nuevo: solo datos en tepic-prod, con su respaldo.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `exportar_diot/comprobante-construccion-diot`: se agrega el requisito de que las facturas de construcción
  de 2026 de la planilla del cliente queden en el tipo de construcción, con el IVA discriminado según la
  tasa de su concepto.

## Impact

- **Formulario afectado**: ninguno. No hay cambios estructurales ni tools MCP de estructura. La DIOT se
  sigue generando con el exportador genérico `abm/exportador_excel` (webservice `PROC_EXPORTAR_DIOT`),
  sin cambios. La carga de facturas de proveedores tampoco cambia, salvo la alícuota que propone para
  `CPRO-0002`, `CPRO-0003` y `CPRO-0004` en las facturas nuevas.
- **Base de datos (tepic-prod; excepción DIOT acordada hasta ~2026-12-01)**: sin cambios de esquema.
  Datos:
  - `ARTICULOS` / `ARTICULOS_TIPOS_ALICUOTAS` de `CPRO-0002`, `CPRO-0003` y `CPRO-0004`.
  - `COMPROBANTES_PROVEEDORES.COD_TIPO_COMPROBANTE` de 110 comprobantes.
  - Detalle (`DET_COMPROBANTES_PROVEEDORES`), filas de alícuota (`DET_COMPROBANTES_PROV_ALICUOTAS`) y
    cabecera (NETO/IVA/EXENTO/NO_GRAVADO) de esos 110, vía `TMP_CORREGIR_IVA_CONSTRUCCION`.
  - No se modifica ningún SP, webservice, browser ni reporte: no aplica `JKMT_DONDE_SE_USA`.
- **DIOT**: cambian las DIOT de enero a noviembre de 2026 de los 6 proveedores. Si alguno de esos meses
  ya se presentó, habrá que regenerarlo y evaluar una complementaria (decisión del cliente).
- **Contabilidad**: el asiento de los 110 no cambia. El tipo 10941 tiene hoy el mismo asiento modelo
  (71) que 10432 y 10700.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
