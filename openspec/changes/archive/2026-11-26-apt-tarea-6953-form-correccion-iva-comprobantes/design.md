# Design

## Context

- **Motivo y alcance:** proposal.md. **Comportamiento:**
  `specs/reclasificar_art_comprobantes_proveedores/correccion-iva-renglones/spec.md`.
- **Lógica actual:** `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-facturas-art-no-computable.sql`
  (`TMP_CORREGIR_IVA_FACTURAS_ART`, bloque C con el chequeo de cuenta) y
  `tepic-prod-tmp-corregir-iva-construccion.sql`. Las dos tienen alícuotas fijas (77/102, 1.16) y no
  consideran al proveedor.
- **Cambio de artículo (tareas 6886/6892/6935, aplicado en DESARROLLO):**
  - `PRV_ALI_CAMBIO_ART_PROV(cp, orden)` lee el artículo destino de `SEMI_DET_DIV_RENGLONES_PROV` y
    devuelve el desglose por alícuota con `JKMT_TOTAL_IMP_ART_PROV_INV(artículo, base, proveedor,
    fecha)`.
  - `PRV_CALC_CAMBIO_ART_PROV` suma esas filas para la previsualización (`TIPO_RECLASIF` 3; `NETO`
    absorbe el redondeo).
  - `PROC_UPD_CAMBIO_ART_RENG_PROV`, con `TIPO_RECLASIF` 3: inserta el renglón nuevo con los importes
    calculados, reemplaza las filas `ES_IVA` = 1 por las del desglose y ajusta la cabecera por
    diferencia.
- **`JKMT_TOTAL_IMP_ART_PROV_INV`** devuelve por alícuota `IVA`, `IMPUESTO`, `EXENTO`, `NO_GRAVADO`,
  `PERCEP_IVA`, `PERCEP_IMPUESTO`, `ES_IVA` y `ES_PERCEPCION`. Recibe el monto con impuestos incluidos
  (inverso).
- **Datos de prueba:** DESARROLLO no tiene tipos con `IVA_NO_COMPUTABLE` = 1. La tarea 6935 ya tiene
  `datos-prueba/tipo-iva-no-computable-cambio-art.sql`, que marca el tipo 10696 temporalmente.
- **tepic-prod:** los `EXISTS` correlacionados son muy lentos. La selección de comprobantes usa
  `JOIN`/`UNION`.
- **SPs:** los parámetros van sin `DEFAULT` (SQLHammer los borra) y ningún SP lleva `WHEN ... DO`.

## Goals / Non-Goals

**Goals:**
- Una sola definición del desglose esperado de un renglón y una sola escritura de ese desglose,
  compartidas por la corrección y por el cambio de artículo.
- Que la previsualización y la aplicación den exactamente lo mismo.
- Que cada corrida se pueda deshacer.

**Non-Goals:**
- Refactorizar `PRV_CALC_CAMBIO_ART_PROV`: sigue sumando las filas del wrapper con su propia fórmula,
  que es la misma.
- Cambiar `JKMT_TOTAL_IMP_ART_PROV_INV` o `GENERAR_ASIENTO_PROV`.
- Restaurar las condicionales de centro de costo de las filas de IVA borradas. En los tipos no
  computables el IVA no tiene cuenta propia, y en los computables solo se tocan filas de 0%.

## Decisions

### D1. Patrón SEMI para previsualizar, seleccionar y aplicar
La previsualización llena `SEMI_CORR_IVA_RENG_PROV` y el resto del ciclo usa los SPs del patrón:

| SP | Rol |
|---|---|
| `PROC_INS_SEMI_CORR_IVA_PROV` | Llena el lote y devuelve el `FILTRO` |
| `PROC_GET_SEMI_CORR_IVA_PROV` | Devuelve las filas del lote, para la grilla |
| `PROC_SEL_SEMI_CORR_IVA_PROV` | Fija `SELECCION` de una fila o de todo el lote |
| `PROC_UPD_SEMI_CORR_IVA_PROV` | Aplica los renglones seleccionados |
| `PROC_DEL_SEMI_CORR_IVA_PROV` | Descarta el lote |

- `PROC_INS_SEMI_CORR_IVA_PROV` siempre abre un lote nuevo: recibe `P_FILTRO` por convención y lo
  ignora si viene con valor. El formulario descarta el lote anterior antes de previsualizar otra vez.
- `SEMI_CORR_IVA_PROV` es la cabecera del lote (`FILTRO`) con los filtros usados. Los copia
  `PROC_UPD_SEMI_CORR_IVA_PROV` a la corrida, así el formulario no los vuelve a mandar.
- Clave de `SEMI_CORR_IVA_RENG_PROV`: `FILTRO`, `COD_COMPROBANTE_PROVEEDOR`, `ORDEN`.
- Columnas de antes y de después: `NETO`, `IVA`, `EXENTO`, `NO_GRAVADO` e `IMPORTE`. Más `CASO`
  ('CORRIGE' / 'EXCLUIDO'), `DESTINO` (descripción de las alícuotas o 'Exento'/'No gravado'), `MOTIVO`,
  `SELECCION` y los datos de la grilla (número, fecha, proveedor, tipo, artículo).
- `PROC_UPD_SEMI_CORR_IVA_PROV` no borra el lote (patrón SEMI). El formulario lo descarta al salir o
  al previsualizar de nuevo.
- *Alternativa descartada:* un único SP con `P_APLICAR` que reciba un BLOB de claves. Sin una tabla, la
  selección no persiste entre llamadas y la aplicación no puede comparar con lo que se previsualizó.

### D2. `PRV_DESGLOSE_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_COD_ARTICULO)`
La única definición del desglose:
- La base es `TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO` del renglón `(cp, orden)`. Sale una fila
  por fila de `JKMT_TOTAL_IMP_ART_PROV_INV(P_COD_ARTICULO, base, proveedor, fecha del comprobante)`,
  con los importes redondeados a 2.
- Cada fila también trae los totales del renglón resultante: `NETO_RENG`, `IVA_RENG`, `EXENTO_RENG`,
  `NO_GRAVADO_RENG`, `IMPUESTO_RENG` y `PERCEPCION_RENG`. `NETO_RENG` = base − `IVA_RENG` −
  `EXENTO_RENG` − `NO_GRAVADO_RENG` y absorbe el redondeo, con la fórmula del D2.4 de la 6935.
- Si la base es ≤ 0 o el motor no devuelve nada, no trae filas.
- `PRV_ALI_CAMBIO_ART_PROV` pasa a ser un wrapper con la misma firma y la misma salida: lee el
  artículo de la tabla de trabajo y llama a este privado con él. La previsualización del cambio de
  artículo no cambia.
- *Alternativa descartada:* devolver los totales en un SP aparte. Duplicaría la llamada al motor y se
  podría desincronizar.

### D3. `PRV_APLICAR_DESGLOSE_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN_ORIGEN, P_ORDEN_DESTINO, P_COD_ARTICULO)`
La única escritura del desglose:
1. Calcula el desglose sobre el renglón origen (D2).
2. Actualiza el renglón destino: `NETO`, `IVA`, `EXENTO`, `NO_GRAVADO` e `IMPORTE` =
   `ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3)`, con el criterio de la 6935.
3. Borra las filas `ES_IVA` = 1 del destino e inserta una por cada fila `ES_IVA` = 1 del desglose:
   `ORDEN` = máximo + 1, `DETALLE` = `DESCRIPCION_ALICUOTA`, cuentas de traslado nulas.
4. Ajusta la cabecera por la diferencia entre el destino nuevo y el origen.
5. Devuelve los importes aplicados.

Quién lo llama:
- **La corrección:** con origen = destino, porque corrige el renglón en el lugar.
- **`PROC_UPD_CAMBIO_ART_RENG_PROV`** (`TIPO_RECLASIF` 3): reemplaza su bloque por
  `EXECUTE PROCEDURE PRV_APLICAR_DESGLOSE_RENG_PROV(cp, P_ORDEN, V_MAX_ORDEN + 1, V_COD_ARTICULO)`. El
  renglón nuevo ya está insertado con los mismos importes, así que actualizarlo no cambia nada.

Es privado: no valida y supone que el llamador ya excluyó `IMPUESTO`, percepciones y la cuenta del
asiento.

### D4. Clasificación de cada renglón (en `PROC_INS_SEMI_CORR_IVA_PROV`)
Para cada renglón de los comprobantes seleccionados (D5):
1. Calcula el desglose (D2). Si coincide con lo actual (importes ±0.01 y la misma cantidad de filas
   `ES_IVA` = 1, con iguales `COD_ALICUOTA` e `IMPORTE` ±0.01), el renglón está alineado y no se carga.
2. Si no coincide, queda excluido con el primer motivo que aplique:
   - `IMPUESTO` del renglón o `IMPUESTO_RENG`/`PERCEPCION_RENG` ≠ 0;
   - sin filas, o sin alícuota de IVA y con `EXENTO_RENG` y `NO_GRAVADO_RENG` en 0 → 'El proveedor no
     tiene la alícuota del artículo';
   - tipo computable con `IVA` actual o `IVA_RENG` ≠ 0 → 'IVA computable: cambiaría el asiento';
   - tipo no computable sin un único asiento o sin el cierre por cuenta (D6).
3. Si no hay motivo de exclusión, queda con caso 'CORRIGE' y `SELECCION` 1.

Vive en el público porque tiene un solo consumidor. `PROC_UPD_SEMI_CORR_IVA_PROV` no reclasifica:
compara los importes actuales con el antes del lote y el desglose con el después.

### D5. Selección de comprobantes sin `EXISTS`
Una tabla derivada con `UNION` de tres ramas, con `DISTINCT` sobre `COD_COMPROBANTE_PROVEEDOR`:
- `CP.FECHA` en el rango;
- `JOIN MOVIMIENTOS_FONDOS` por `COD_MOVIMIENTO_FONDO` con `MF.FECHA` en el rango;
- `JOIN CUOTAS_PROVEEDORES` por `COD_CREDITO_PROVEEDOR` con `FECHA_PAGO` en el rango.

Los filtros de proveedor, tipo y número van en el `WHERE` externo, y el de artículo en el recorrido de
renglones. Así se respeta la restricción de rendimiento de tepic-prod.

### D6. Chequeo de cuenta del asiento (tipos no computables)
Igual al bloque C:
- un único registro en `ASIENTOS_MODULOS` para el comprobante;
- por cada `COD_CUENTA_COMPRA` de los artículos de sus renglones, `SUM(NETO + EXENTO + NO_GRAVADO +
  IVA)` = `SUM(DEBE - HABER)` de `DET_ASIENTOS_MODULOS` en esa cuenta, ±0.05;
- un artículo sin cuenta no cierra.

Se evalúa una vez por comprobante, con los artículos actuales. Es la condición para que el asiento,
que no se regenera, siga siendo válido.

### D7. Corridas y deshacer
Tablas:

| Tabla | Contenido |
|---|---|
| `CORRECCIONES_IVA_PROV` | PK `COD_CORRECCION_IVA_PROV` (`GEN_CORRECCIONES_IVA_PROV`); `FECHA_HORA`, `COD_USUARIO`, filtros, `RENGLONES`, `COMPROBANTES`, `IMPORTE`, `DESHECHA`, `FECHA_HORA_DESHACE`, `COD_USUARIO_DESHACE` |
| `CORRECCIONES_IVA_PROV_RENG` | PK (`COD_CORRECCION_IVA_PROV`, `COD_COMPROBANTE_PROVEEDOR`, `ORDEN`): antes y después de `NETO`, `IVA`, `EXENTO`, `NO_GRAVADO` e `IMPORTE` |
| `CORRECCIONES_IVA_PROV_ALI` | Las filas `ES_IVA` = 1 que tenía el renglón antes: todas las columnas de `DET_COMPROBANTES_PROV_ALICUOTAS` y su `ORDEN` original |

Las tres tienen FK a la cabecera con borrado en cascada.

Para deshacer, `PROC_DEL_CORRECCION_IVA_PROV`:
1. Valida que la corrida no esté deshecha y que cada renglón tenga hoy los importes de después
   (±0.01). Así se garantiza deshacer en orden inverso: si una corrida posterior tocó el renglón, el
   después ya no coincide.
2. Restaura el renglón con los importes de antes.
3. Borra sus filas `ES_IVA` = 1 y reinserta las guardadas, con `ORDEN` = máximo + 1, porque el
   original pudo reutilizarse.
4. Ajusta la cabecera por la diferencia y marca la corrida como deshecha.

La escritura es directa y no pasa por D3, porque restaura valores guardados y no los recalcula.

### D8. Usuario y webservices
- Los públicos que registran o deshacen reciben `P_COD_USUARIO`. El formulario lo manda desde
  `_cod_usuario`, el patrón más usado en los eventos del repo.
- Los siete públicos se exponen con `crear_webservice_desde_procedure` (webservice con el mismo
  nombre que el SP), que también los linkea.
- Las fechas van como `Date` (`YYYY-MM-DD`, con `moment`, EVT-03). `P_FECHA_HASTA` es `DATE` y se
  compara contra columnas `DATE`.

### D9. Formulario
Formulario sin tabla, con cuatro paneles:

- **Filtros:**
  - `INPUT DATE2` para desde y hasta;
  - SELECT AJAX (17) para proveedor, tipo de comprobante y artículo, con `DATASET` a SPs existentes
    que se ubican en la task 6.1 (CTRL-01). Si alguno no existe, se pregunta antes de crear uno;
  - `INPUT TEXT` para el número;
  - botón Previsualizar.
- **Previsualización:**
  - SELGRID (20, GRID-01) llenada con `PROC_GET_SEMI_CORR_IVA_PROV` y en modo multiselección. El cambio
    de selección llama a `PROC_SEL_SEMI_CORR_IVA_PROV`;
  - columnas de importes con `jk_Numero` (GRID-02);
  - un resumen con los totales y la cantidad de excluidos.
- **Aplicar:** botón con confirmación (`BSConfirm` o el equivalente que use el formulario de
  referencia) que muestra la cantidad de renglones y el importe seleccionados, y aclara que el
  asiento no cambia.
- **Historial:** SELGRID con `PROC_LIST_CORRECCIONES_IVA_PROV` y botón Deshacer en la fila
  seleccionada, también con confirmación.

Toda la lógica está en los SPs (BD-01). El JS solo arma los parámetros, llama a los webservices,
muestra los errores con `BSAlert` y refresca las grillas.

## Risks / Trade-offs

- **[Cambiar `PROC_UPD_CAMBIO_ART_RENG_PROV` y `PRV_ALI_CAMBIO_ART_PROV`, que la 6935 todavía está
  probando]** → Este change se aplica recién después de archivar la 6935. Antes, se respalda la versión
  vigente en `rollback/` y se repiten las pruebas de la 6935 como regresión (task 3.4).
- **[El motor redondea distinto que los `TMP_`: `ROUND(T/1.16, 2)`]** → Al previsualizar sobre los
  datos que ya corrigieron los `TMP_` pueden aparecer diferencias de centavos. Se revisan en tepic-prod
  después de migrar y antes de aplicar nada (tasks.md, Workflow follow-up).
- **[Lote SEMI que no se descarta]** → El formulario lo borra al previsualizar de nuevo y al salir.
- **[Deshacer con una corrida posterior sobre el mismo renglón]** → Se rechaza (D7) y el mensaje
  indica qué corrida deshacer primero.
- **[Pocos datos de prueba en DESARROLLO]** → Se marca temporalmente un tipo con
  `IVA_NO_COMPUTABLE` = 1 con un script de `datos-prueba/` que después se revierte.

## Migration Plan

1. Archivar la 6935. Respaldar en `rollback/` las versiones vigentes de `PRV_ALI_CAMBIO_ART_PROV` y
   `PROC_UPD_CAMBIO_ART_RENG_PROV`.
2. Aplicar en DESARROLLO los scripts de `pendientes/` en orden: 01 tablas y generador → 02 y 03
   privados → 04 wrapper → 05 `PROC_UPD_CAMBIO_ART_RENG_PROV` → 06 a 12 públicos.
3. Crear los webservices y el formulario, compilar y probar.
4. Llevar a producción con el repositorio de migraciones. Al cierre se sube la migración con
   `jkmate-archive`; después, asignar el formulario al perfil de IT.
5. **Rollback:** restaurar 05 y 04 desde `rollback/` y borrar los objetos nuevos en orden inverso. El
   `DROP` de cada uno está en el encabezado de su script.
