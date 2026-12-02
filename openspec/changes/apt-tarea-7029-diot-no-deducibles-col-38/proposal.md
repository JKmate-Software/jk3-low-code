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
  en el borrador lo que la DIOT manda a la columna 38.
- `PROC_EXPORTAR_DIOT`: el IVA de los renglones con `IVA_NO_COMPUTABLE` = 1 va entero a `P_COL_38`
  (identificado y no identificado, 2 decimales, sin `P_FACTOR`) y deja de sumar en `IVA_ACREDITABLE_16`,
  `P_COL_23` y `P_COL_36`. La base sigue en la columna 12. Reemplaza a la condición
  `ES_CONSTRUCCION_DIOT` = 1, que queda incluida porque el tipo de construcción (10941) también es no
  computable.
- La firma de `PROC_EXPORTAR_DIOT` no cambia. `PRV_FORMATEAR_RENGLON_DIOT` no se toca.

## Capabilities

### New Capabilities
- `exportar_diot/iva-no-acreditable-diot`: informa en la columna 38 el IVA de los comprobantes de tipos
  con IVA no computable (No Deducibles y construcción), fuera del IVA acreditable. Incluye la marca y el
  rótulo del borrador.

### Modified Capabilities
- `exportar_diot/comprobante-construccion-diot`: el requirement "Columnas 16 y 38" pasa a depender de
  `IVA_NO_COMPUTABLE` (construcción queda cubierta). El requirement "Marca de construcción en el
  borrador" deja de exigir que `ES_CONSTRUCCION_DIOT` sea la última salida: el borrador pasa a tener 40.
- `exportar_diot/desglose-iva-acreditable-diot`: las columnas 22, 23 y 36 excluyen los renglones con
  `IVA_NO_COMPUTABLE` = 1.

## Impact

- **Código/formulario afectado**: sin cambios de formulario. El archivo se genera con el exportador
  genérico `abm/exportador_excel` sobre los webservices `PROC_EXPORTAR_DIOT` y
  `PROC_EXPORTAR_DIOT_BORRADOR`.
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD** (tepic-prod, por la excepción DIOT con ok puntual; DESARROLLO tiene una versión
  vieja del 16/11 de estos SPs):
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT_BORRADOR`: salida nueva al final y rótulo.
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT`: misma firma, cambia la lógica interna.
  - Sin cambios de esquema de tablas.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA`)**: no devuelve filas en DESARROLLO ni en tepic-prod para los dos
  SPs. Es búsqueda de texto y no ve la configuración del exportador. Consumidor real conocido:
  - `abm/exportador_excel` vía el webservice `PROC_EXPORTAR_DIOT` (riesgo MEDIO: lógica interna, misma
    firma). Cambian los importes de las columnas 22/23/36/38 de los proveedores con No Deducibles.
  - `abm/exportador_excel` vía el webservice `PROC_EXPORTAR_DIOT_BORRADOR` (riesgo BAJO: se agrega un
    campo de resultado). El Excel del borrador suma una columna y cambia el texto de `TIPO_IVA` en los
    renglones con IVA de 10731/10939/10940/10941.
- **Efecto en períodos ya presentados**: si se regenera la DIOT de un mes anterior, el IVA de los No
  Deducibles va a salir en la 38. Es el comportamiento buscado. No se modifica ningún comprobante.
