# Design

## Context

- Por la excepción DIOT (memoria del proyecto, vigente hasta 2026-12-31), los SPs DIOT viven
  actualizados solo en tepic-prod. Ahí se aplican con un ok puntual del desarrollador, y el desarrollador
  los sube al repositorio de migraciones al terminar. DESARROLLO tiene versiones del 16/11.
- Versiones vigentes en tepic-prod, verificadas el 2026-11-30 por longitud de `RDB$PROCEDURE_SOURCE`:
  - `PROC_EXPORTAR_DIOT`: 7255 caracteres, igual a `db-scripts/exportar_diot/aplicados/20261118-01-proc_exportar_diot_construccion_col12.sql`.
  - `PROC_EXPORTAR_DIOT_BORRADOR`: 19662 caracteres, igual a `aplicados/20261118-05-proc_exportar_diot_borrador_tipo_iva_omitidos.sql`.
- Tipos con `IVA_NO_COMPUTABLE` = 1 en tepic-prod: 10731 Cajas Chicas No Deducible, 10939 Gastos No
  Deducible, 10940 Comprobación No Deducible y 10941 Construcción (este también con
  `ES_CONSTRUCCION_DIOT` = 1). Los cuatro son 'Factura' con `PASAJE_CONTABLE` = 1, así que entran al
  borrador.
- Hoy `PROC_EXPORTAR_DIOT` manda a `P_COL_38` solo el IVA con `ES_CONSTRUCCION_DIOT` = 1. El resto se
  reparte por `TIPO_IVA`: el no identificado va a 23/36 y el resto a 22.
- Borrador de octubre 2026 en tepic-prod, renglones de tipos no computables:

  | Tipo | `TIPO_IVA` | Renglones | IVA |
  |---|---|---|---|
  | 10731 | IVA IDENTIFICADO ACREDITABLE | 3 | 78.58 |
  | 10731 | IVA NO IDENTIFICADO ACREDITABLE | 2 | 147.80 |
  | 10731 | IVA TASA 0% | 3 | 0 |
  | 10940 | IVA IDENTIFICADO ACREDITABLE | 4 | 349.80 |
  | 10940 | (nulo, sin IVA) | 4 | 0 |
  | 10941 | identificado / no identificado | 6 / 1 | 216233.91 / 32530.44 |

  10939 no tiene renglones en el período.

## Goals / Non-Goals

**Goals:**
- Que todo IVA de un tipo no computable salga del IVA acreditable: los No Deducibles en la 37 y
  construcción en la 38.
- Que el borrador muestre esa clasificación.

**Non-Goals:**
- Cambiar comprobantes, asientos, traslados de IVA o la configuración de tipos.
- Tocar `PRV_FORMATEAR_RENGLON_DIOT` o las columnas 12, 16 y 50-52. El único cambio de firma es el tipo de
  `P_COL_37` (D6).
- Actualizar DESARROLLO: entra en el cierre de la excepción (`apt-limpieza-fin-excepcion-tepic-prod`).

## Decisions

### D1. La marca es `IVA_NO_COMPUTABLE`; la columna, `ES_CONSTRUCCION_DIOT`
El IVA sale de las columnas de IVA acreditable cuando el tipo tiene `IVA_NO_COMPUTABLE` = 1. "IVA no
computable" (el IVA se suma al gasto y no se traslada) es, para la DIOT, IVA no acreditable. La columna
donde se informa la decide `ES_CONSTRUCCION_DIOT`:
- 1 (construcción, 10941) → columna 38, como hasta ahora.
- 0 (No Deducibles, 10731/10939/10940) → columna 37.

Decisión de la contadora del 2026-12-01, después de probar en tepic la versión del script 02, que mandaba
todo el IVA no computable a la 38.

Esto revisa la D2 de `apt-tarea-6831-diot-comprobante-construccion`, que separó las marcas: la contable
(`IVA_NO_COMPUTABLE`) y la de DIOT (`ES_CONSTRUCCION_DIOT`). La separación sigue vigente para la columna
16/12 de construcción. Para el IVA, en cambio, el desarrollador decidió que la regla contable es la que
corresponde para sacarlo del acreditable, y `ES_CONSTRUCCION_DIOT` solo elige entre la 37 y la 38. Desde
`apt-diot-construccion-neto-columna-12`, la base de construcción ya suma en la 12 con el resto.

Alternativa descartada: una marca nueva en `TIPOS_COMPROBANTES` (`ES_NO_DEDUCIBLE_DIOT`). Hacía falta un
DDL y un `UPDATE` de catálogo para expresar lo mismo que `IVA_NO_COMPUTABLE`.

### D2. El borrador expone la marca como salida nueva al final
`PROC_EXPORTAR_DIOT_BORRADOR` agrega `IVA_NO_COMPUTABLE SMALLINT` como salida 40, con
`COALESCE(TC.IVA_NO_COMPUTABLE, 0)` en las ramas de contado y de cuotas (ya hacen `JOIN` a
`TIPOS_COMPROBANTES`) y 0 en comisiones. Es el mismo patrón que `ES_CONSTRUCCION_DIOT`. Agregar un
campo al final es riesgo BAJO.

Alternativa descartada: que `PROC_EXPORTAR_DIOT` decida por el rótulo `TIPO_IVA` = 'IVA NO ACREDITABLE'.
Ataba la lógica a un texto que también puede venir de la descripción de una cuenta. Otra alternativa
descartada: un `JOIN`/`EXISTS` a `TIPOS_COMPROBANTES` en `PROC_EXPORTAR_DIOT`. Los `EXISTS`
correlacionados son lentos en tepic-prod, y el `JOIN` duplicaba lo que el borrador ya resuelve.

### D3. Rótulo 'IVA NO ACREDITABLE' en el borrador
En ambas ramas, después del bloque de "Renglón sin IVA" y antes del de "Artículo omitido", el borrador
hace: si `IMPORTE_IVA` <> 0 y la marca es 1, entonces `TIPO_IVA = 'IVA NO ACREDITABLE'`. El rótulo
omitido (NULL) sigue teniendo prioridad. La constante va en una variable `V_TIPO_IVA_NO_ACREDITABLE`,
como `V_TIPO_IVA_TASA_0`. También cambia el texto de los renglones con IVA de construcción, de
'IVA … ACREDITABLE' a 'IVA NO ACREDITABLE'. Es coherente con la 38.

### D4. Sumas de `PROC_EXPORTAR_DIOT`
- `V_IVA_IDENTIFICADO`: `IMPORTE_IVA <> 0 AND IVA_NO_COMPUTABLE = 0 AND TIPO_IVA IS DISTINCT FROM 'IVA NO IDENTIFICADO ACREDITABLE'`.
- `V_IVA_NO_IDENTIFICADO`: `IMPORTE_IVA <> 0 AND IVA_NO_COMPUTABLE = 0 AND TIPO_IVA = 'IVA NO IDENTIFICADO ACREDITABLE'`.
- `V_IVA_NO_ACREDITABLE` (columna 37): `IMPORTE_IVA <> 0 AND IVA_NO_COMPUTABLE = 1 AND ES_CONSTRUCCION_DIOT = 0`.
- `V_IVA_CONSTRUCCION` (columna 38): `IMPORTE_IVA <> 0 AND IVA_NO_COMPUTABLE = 1 AND ES_CONSTRUCCION_DIOT = 1`.
- `V_VALOR_ACTOS`, exento, tasa 0, retenciones, el filtro `OMITIR_EN_DIOT` y el gate
  `VALOR_TOTAL_ACTOS_16 > 0` de 22/23/36 no cambian. `P_COL_37 = ROUND(V_IVA_NO_ACREDITABLE, 2)` y
  `P_COL_38 = ROUND(V_IVA_CONSTRUCCION, 2)` se asignan sin gate, después de `PRV_FORMATEAR_RENGLON_DIOT`.

El script 02 (aplicado el 2026-11-30) tenía una sola suma `IVA_NO_COMPUTABLE = 1` hacia la 38; el script
03 la parte en dos. Un tipo con `ES_CONSTRUCCION_DIOT` = 1 sin `IVA_NO_COMPUTABLE` = 1 no lleva su IVA a la
38 (queda en 22/23/36).

Como el borrador rotula estos renglones como 'IVA NO ACREDITABLE', la condición de 22/23/36 por
`TIPO_IVA` ya los excluiría. Igual se filtra por la marca, para no depender del texto (D2).

### D5. Aplicación en tepic-prod con respaldo
Se aplican scripts `CREATE OR ALTER` en tepic-prod con `firebird-clientes`. Va primero el borrador,
porque `PROC_EXPORTAR_DIOT` lee su salida nueva. Antes de aplicar cada uno, se respalda el fuente vigente
en `rollback/`. El encabezado del script lleva la base destino y la excepción. El script 03 parte del 02
aplicado (`aplicados/20261130-02`), que es el vigente en tepic-prod.

### D6. `P_COL_37` pasa a `NUMERIC(18,2)`
Hasta ahora `P_COL_37` era `INTEGER` y `PRV_FORMATEAR_RENGLON_DIOT` la devolvía fija en 0. Para informar
el IVA con centavos, como la 38, pasa a `NUMERIC(18,2)`, sin `P_FACTOR`. Es el único cambio de firma:
`RDB$DEPENDENCIES` no muestra objetos que dependan de `PROC_EXPORTAR_DIOT` (verificado en tepic-prod el
2026-12-01), y `PRV_FORMATEAR_RENGLON_DIOT` no se toca: su 0 entero se asigna a la variable decimal y el SP
lo pisa después.

Alternativa descartada: dejarla `INTEGER` y truncar o redondear a entero. La contadora pidió el importe
con 2 decimales.

## Risks / Trade-offs

- **[Excel del borrador con una columna más]** El exportador genérico arma las columnas a partir de la
  salida del webservice. → Mismo precedente que `ES_CONSTRUCCION_DIOT`, que se agregó sin tocar el
  formulario. Se verifica generando el Excel del borrador de octubre.
- **[Tipo de la columna 37]** El exportador genérico recibe un decimal donde antes había un entero. →
  Ningún objeto de BD depende del SP; se verifica generando el Excel de octubre (task 5.1).
- **[Dependencia entre SPs]** Si se aplica `PROC_EXPORTAR_DIOT` antes que el borrador, falla al
  compilar (columna desconocida). → Orden fijo en tasks: primero el borrador.
- **[Otro tipo no computable futuro]** Un tipo nuevo marcado no computable va a salir en la 37 (o en la 38
  si también es de construcción) sin más configuración. → Es la regla buscada. Queda documentado en la spec.
- **[DIOT de meses ya presentados]** Regenerarla cambia 22/23/36/37 de los proveedores con No
  Deducibles. → Es el efecto pedido. No se toca ningún dato. Se avisa en el mensaje al cliente.
- **[DESARROLLO desactualizado]** Los scripts parten de tepic-prod. No se aplican en DESARROLLO, porque
  allí falta la columna `ES_CONSTRUCCION_DIOT` en el borrador. → Lo resuelve la limpieza de fin de la
  excepción.

## Migration Plan

1. Respaldar en `rollback/` el fuente vigente de los dos SPs en tepic-prod.
2. Aplicar `pendientes/01-proc_exportar_diot_borrador_iva_no_computable.sql` y después
   `pendientes/02-proc_exportar_diot_iva_no_computable_col38.sql`, con ok.
3. Verificar octubre 2026 contra la foto previa (tasks 3.x).
4. Respaldar `PROC_EXPORTAR_DIOT` vigente (versión 02) en `rollback/` y aplicar
   `pendientes/03-proc_exportar_diot_no_deducibles_col37.sql`, con ok. Verificar octubre (tasks 4.x).
5. Rollback: para volver a la versión 02, aplicar el respaldo del 03. Para deshacer todo, después aplicar
   los respaldos del 02 y del 01, en ese orden.
