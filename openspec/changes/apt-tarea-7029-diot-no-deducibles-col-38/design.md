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
- Que todo IVA de un tipo no computable salga en la 38, con una sola regla para construcción y No
  Deducibles.
- Que el borrador muestre esa clasificación.

**Non-Goals:**
- Cambiar comprobantes, asientos, traslados de IVA o la configuración de tipos.
- Tocar `PRV_FORMATEAR_RENGLON_DIOT` o las columnas 12, 16 y 50-52.
- Actualizar DESARROLLO: entra en el cierre de la excepción (`apt-limpieza-fin-excepcion-tepic-prod`).

## Decisions

### D1. La marca es `IVA_NO_COMPUTABLE` del tipo de comprobante
La 38 pasa a depender de `IVA_NO_COMPUTABLE` = 1, en lugar de `ES_CONSTRUCCION_DIOT` = 1. Construcción
queda cubierta porque 10941 tiene las dos marcas. "IVA no computable" (el IVA se suma al gasto y no se
traslada) es, para la DIOT, IVA no acreditable.

Esto revisa la D2 de `apt-tarea-6831-diot-comprobante-construccion`, que separó las marcas: la contable
(`IVA_NO_COMPUTABLE`) y la de DIOT (`ES_CONSTRUCCION_DIOT`). La separación sigue vigente para la columna
16/12 de construcción. Para el IVA, en cambio, el desarrollador decidió que la regla contable es la que
corresponde. `ES_CONSTRUCCION_DIOT` deja de influir en `PROC_EXPORTAR_DIOT`: desde
`apt-diot-construccion-neto-columna-12`, la base de construcción ya suma en la 12 con el resto. Se
mantiene en el borrador como dato.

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
- `V_IVA_NO_ACREDITABLE` (renombra a `V_IVA_CONSTRUCCION`): `IMPORTE_IVA <> 0 AND IVA_NO_COMPUTABLE = 1`.
- `V_VALOR_ACTOS`, exento, tasa 0, retenciones, el filtro `OMITIR_EN_DIOT` y el gate
  `VALOR_TOTAL_ACTOS_16 > 0` de 22/23/36 no cambian. `P_COL_38 = ROUND(V_IVA_NO_ACREDITABLE, 2)` se asigna
  igual que hoy, sin gate.

Como el borrador rotula estos renglones como 'IVA NO ACREDITABLE', la condición de 22/23/36 por
`TIPO_IVA` ya los excluiría. Igual se filtra por la marca, para no depender del texto (D2).

### D5. Aplicación en tepic-prod con respaldo
Se aplican dos scripts `CREATE OR ALTER` en tepic-prod con `firebird-clientes`. Va primero el borrador,
porque `PROC_EXPORTAR_DIOT` lee su salida nueva. Antes de aplicar, se respalda el fuente vigente de los
dos en `rollback/`. El encabezado del script lleva la base destino y la excepción.

## Risks / Trade-offs

- **[Excel del borrador con una columna más]** El exportador genérico arma las columnas a partir de la
  salida del webservice. → Mismo precedente que `ES_CONSTRUCCION_DIOT`, que se agregó sin tocar el
  formulario. Se verifica generando el Excel del borrador de octubre.
- **[Dependencia entre SPs]** Si se aplica `PROC_EXPORTAR_DIOT` antes que el borrador, falla al
  compilar (columna desconocida). → Orden fijo en tasks: primero el borrador.
- **[Otro tipo no computable futuro]** Un tipo nuevo marcado no computable va a salir en la 38 sin más
  configuración. → Es la regla buscada. Queda documentado en la spec.
- **[DIOT de meses ya presentados]** Regenerarla cambia 22/23/36/38 de los proveedores con No
  Deducibles. → Es el efecto pedido. No se toca ningún dato. Se avisa en el mensaje al cliente.
- **[DESARROLLO desactualizado]** Los scripts parten de tepic-prod. No se aplican en DESARROLLO, porque
  allí falta la columna `ES_CONSTRUCCION_DIOT` en el borrador. → Lo resuelve la limpieza de fin de la
  excepción.

## Migration Plan

1. Respaldar en `rollback/` el fuente vigente de los dos SPs en tepic-prod.
2. Aplicar `pendientes/01-proc_exportar_diot_borrador_iva_no_computable.sql` y después
   `pendientes/02-proc_exportar_diot_iva_no_computable_col38.sql`, con ok.
3. Verificar octubre 2026 contra la foto previa (tasks 3.x).
4. Rollback: aplicar los dos respaldos en orden inverso (primero `PROC_EXPORTAR_DIOT`, después el
   borrador).
