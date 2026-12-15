**Tarea JKmate:** #6831 -- Crear tipo de comprobante de compras para facturas de construcción con tratamiento especial en la DIOT
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

Desarrollo Urbano de Tepic carga las facturas de construcción con los tipos de compras habituales. Por
eso la DIOT las informa como cualquier otra compra, y además se cargaron con todo el total en `EXENTO`,
sin discriminar el IVA (por ejemplo, las 6 facturas de MEDIA LUNA COMPAÑÍA CONSTRUCTORA, proveedor
10352, pagadas en octubre de 2026, suman en la columna 50). El cliente necesita que la DIOT informe la
construcción en otras columnas: el neto en la 16 y el IVA en la 38. La contabilidad la quiere neteada,
sin cuenta de IVA.

## What Changes

- Nuevo tipo de comprobante de compras "Factura Construccion" en tepic-prod, copiado de "Factura
  Gastos" (10700), con el asiento modelo 88 (FAC COMPRAS NO DEDUCIBLES, neteado),
  `ES_CONSTRUCCION_DIOT` = 1 e `IVA_NO_COMPUTABLE` = 1 (queda fuera del traslado de IVA y con el asiento
  neteado). El usuario lo elige al cargar la factura.
- `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` = 1 es la marca que usa la DIOT para el tratamiento de
  construcción. Es una columna dedicada: la creó el change `apt-tipos-comprobantes-es-construccion-diot`
  y ya existe en tepic-prod. `IVA_NO_COMPUTABLE` conserva su significado contable. No se usa ningún
  código de tipo fijo en el SQL.
- `PROC_EXPORTAR_DIOT_BORRADOR`: nueva columna de salida `ES_CONSTRUCCION_DIOT` al final (39 salidas).
  Las cuentas de traslado de IVA (`PRV_ACT_CTAS_PROV_ALI`) se siguen completando en todos los
  comprobantes.
- `PROC_EXPORTAR_DIOT`: en los renglones con IVA de comprobantes marcados, el neto va a la columna 16
  (entera) y el IVA a la 38 (2 decimales). No suman en las columnas 12, 22, 23 ni 36 y no se les aplica
  `P_FACTOR`. Los renglones sin IVA siguen yendo a la 50, la 51 o la 52, como hoy. `P_COL_38` pasa de
  `INTEGER` a `NUMERIC(18,2)`.
- Configuración de IVA de los 12 artículos CPRO según la planilla del cliente: 11 al 16% (alícuota 77) y
  CPRO-0003 al 0% (alícuota 102).
- SP descartable `TMP_CORREGIR_IVA_CONSTRUCCION`: en los comprobantes de tipos con
  `ES_CONSTRUCCION_DIOT` = 1 con fecha o pago
  desde el 2026-10-01, discrimina el IVA de los renglones de artículos al 16% o al 0% que se cargaron
  sin IVA. No toca el asiento. El desarrollador lo borra dentro de dos semanas.
- Para probar el SP, se pasan al tipo nuevo los 6 comprobantes identificados (0-0000-00002488, 2489,
  2491, 2492, 2493 y 2495). Los siguientes los cambia el desarrollador a medida que se identifiquen.
- El traslado de IVA de estos comprobantes se resuelve en otro change,
  `apt-tarea-6831-traslado-iva-no-computable`, para no mezclar migraciones.

## Capabilities

### New Capabilities
- `exportar_diot/comprobante-construccion-diot`: tratamiento en la DIOT (borrador y final) de los
  comprobantes de tipos con `ES_CONSTRUCCION_DIOT` = 1. El neto con IVA va a la columna 16 y el IVA a
  la 38, fuera de las columnas 12, 22, 23 y 36 y del factor.

### Modified Capabilities
<!-- Ninguna: los requisitos vigentes de exportar_diot (desglose del IVA, tasa 0%, comisiones,
     artículos omitidos) no cambian para los comprobantes sin la marca. -->

## Impact

- **Formulario afectado**: no hay un formulario propio de la DIOT. El archivo se genera con el exportador
  genérico `abm/exportador_excel` sobre el webservice `PROC_EXPORTAR_DIOT` (111741881). `exportar_diot`
  es solo el nombre de la carpeta de capabilities y de `db-scripts/`. No hay cambios
  estructurales de formulario ni tools MCP de estructura. La carga de facturas (comprobantes de
  proveedores) no cambia: el tipo nuevo aparece por configuración.
- **Base de datos (tepic-prod; excepción DIOT acordada hasta ~2026-12-01)**:
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT_BORRADOR`: agrega una salida al final.
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT`: misma entrada, cambia el tipo de `P_COL_38`
    (`INTEGER` -> `NUMERIC(18,2)`).
  - Datos: alta del tipo de comprobante con las dos marcas (y sus usuarios autorizados, módulo,
    talonario y tipos asociados), configuración de `ARTICULOS` / `ARTICULOS_TIPOS_ALICUOTAS` de CPRO-0001 a CPRO-0012,
    cambio de tipo de los 6 comprobantes de prueba y corrección de su detalle.
  - SP descartable `TMP_CORREGIR_IVA_CONSTRUCCION` (se borra a mano).
  - Sin DDL de tabla: `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` ya existe en tepic-prod (verificado el
    2026-11-17, `SMALLINT` nullable, todos los tipos en NULL).
- **Consumidores de los SP modificados** (`JKMT_DONDE_SE_USA` no existe en DESARROLLO ni en
  tepic-prod; se relevó con `RDB$PROCEDURE_SOURCE` y el catálogo de webservices):
  - `PROC_EXPORTAR_DIOT_BORRADOR`: lo usa solo `PROC_EXPORTAR_DIOT`, que se ajusta en este change
    (riesgo BAJO: agrega una salida).
  - Formulario genérico `abm/exportador_excel`, vía el webservice `PROC_EXPORTAR_DIOT` (111741881) (riesgo ALTO por la
    tabla de riesgos: cambia el tipo de una salida). Hay precedente: en 20261110 se cambiaron las
    columnas 22, 23 y 36 a `NUMERIC(18,2)` y el formulario las exporta sin cambios.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Contabilidad**: el asiento de los comprobantes corregidos no cambia. Los nuevos usan el modelo 88.
