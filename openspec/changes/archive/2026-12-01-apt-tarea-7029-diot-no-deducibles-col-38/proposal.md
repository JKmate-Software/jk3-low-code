**Tarea JKmate:** #7029 -- Exportar DIOT: incluir comprobantes No Deducibles en la columna IVA No Acreditable
**Ticket JKmate:** #73822 -- Reporte para DIOT Infor de Comproba y Traslado IVA

# Proposal

## Why

Desde la corrección del 24-25/11 (change `apt-ticket-73822-iva-facturas-art-no-computable`), los
comprobantes No Deducibles (tipos 10731 Cajas Chicas No Deducible y 10940 Comprobación No Deducible)
tienen el IVA discriminado por renglón. `PROC_EXPORTAR_DIOT` solo aparta el IVA de construcción
(`ES_CONSTRUCCION_DIOT` = 1). El IVA de los No Deducibles se suma como acreditable: el identificado va a la
columna 22 y el no identificado se reparte entre la 23 y la 36. En octubre 2026 son 576.18 informados
como acreditables (10731: 78.58 identificado + 147.80 no identificado; 10940: 349.80) que el cliente
necesita informar como IVA no acreditable.

## What Changes

- `PROC_EXPORTAR_DIOT_BORRADOR` agrega la salida `IVA_NO_COMPUTABLE SMALLINT`, que toma
  `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` del tipo del comprobante. Vale 0 si es nulo y en las comisiones.
  En los renglones con IVA de esos tipos, `TIPO_IVA` pasa a decir `IVA NO ACREDITABLE`. Así el usuario ve
  en el borrador lo que la DIOT aparta del IVA acreditable.
- `PROC_EXPORTAR_DIOT`: el IVA de los renglones con `IVA_NO_COMPUTABLE` = 1 deja de sumar en
  `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36`, y va entero (identificado y no identificado, 2 decimales,
  sin `P_FACTOR`) a una columna según `ES_CONSTRUCCION_DIOT`:
  - No Deducibles (`ES_CONSTRUCCION_DIOT` = 0: 10731/10939/10940) → `P_COL_37`.
  - Construcción (`ES_CONSTRUCCION_DIOT` = 1: 10941) → `P_COL_38`, como hasta ahora.

  La base sigue en la columna 12. Decisión de la contadora del 2026-12-01, tras probar en tepic la versión
  que mandaba todo a la 38 (script 02, ya aplicado); el script 03 lo corrige.
- Cambia la firma de `PROC_EXPORTAR_DIOT`: `P_COL_37` pasa de `INTEGER` a `NUMERIC(18,2)`. Las demás
  entradas y salidas no cambian. `PRV_FORMATEAR_RENGLON_DIOT` no se toca (sigue devolviendo 37 en 0, que el
  SP pisa después).

## Capabilities

### New Capabilities
- `exportar_diot/iva-no-acreditable-diot`: informa el IVA de los comprobantes de tipos con IVA no
  computable fuera del IVA acreditable: los No Deducibles en la columna 37 y construcción en la 38. Incluye
  la marca y el rótulo del borrador.

### Modified Capabilities
- `exportar_diot/comprobante-construccion-diot`: en el requirement "Columnas 16 y 38", la 38 pasa a ser el
  IVA con `ES_CONSTRUCCION_DIOT` = 1 e `IVA_NO_COMPUTABLE` = 1 (solo construcción). El requirement "Marca de construcción en el
  borrador" deja de exigir que `ES_CONSTRUCCION_DIOT` sea la última salida: el borrador pasa a tener 40.
- `exportar_diot/desglose-iva-acreditable-diot`: las columnas 22, 23 y 36 excluyen los renglones con
  `IVA_NO_COMPUTABLE` = 1 (su IVA va a la 37 o a la 38).

## Impact

- **Código/formulario afectado**: sin cambios de formulario. El archivo se genera con el exportador
  genérico `abm/exportador_excel` sobre los webservices `PROC_EXPORTAR_DIOT` y
  `PROC_EXPORTAR_DIOT_BORRADOR`.
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD** (tepic-prod, por la excepción DIOT con ok puntual; DESARROLLO tiene una versión
  vieja del 16/11 de estos SPs):
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT_BORRADOR`: salida nueva al final y rótulo.
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT` (script 02, aplicado): misma firma, todo el IVA no
    computable a la 38.
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT` (script 03): No Deducibles a la 37 y `P_COL_37` a
    `NUMERIC(18,2)`. `RDB$DEPENDENCIES` no muestra objetos que dependan de `PROC_EXPORTAR_DIOT`.
  - Sin cambios de esquema de tablas.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA`)**: no devuelve filas en DESARROLLO ni en tepic-prod para los dos
  SPs. Es búsqueda de texto y no ve la configuración del exportador. Consumidor real conocido:
  - `abm/exportador_excel` vía el webservice `PROC_EXPORTAR_DIOT` (riesgo MEDIO: cambia el tipo de la
    salida `P_COL_37`, de entero a 2 decimales, y la lógica interna). Cambian los importes de las columnas
    22/23/36/37 de los proveedores con No Deducibles; la 38 queda solo con construcción.
  - `abm/exportador_excel` vía el webservice `PROC_EXPORTAR_DIOT_BORRADOR` (riesgo BAJO: se agrega un
    campo de resultado). El Excel del borrador suma una columna y cambia el texto de `TIPO_IVA` en los
    renglones con IVA de 10731/10939/10940/10941.
- **Efecto en períodos ya presentados**: si se regenera la DIOT de un mes anterior, el IVA de los No
  Deducibles va a salir en la 37. Es el comportamiento buscado. No se modifica ningún comprobante.
