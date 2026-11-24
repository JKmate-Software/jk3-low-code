## Context

Ver `proposal.md` (Why). Estado relevado en `plenitud-test` y DESARROLLO el 2026-11-13:

- Una "solicitud" es una fila de `CONFIG_CUOTAS_PERIODICAS` (PK `COD_CONFIGURACION`, titular en `COD_CLIENTE`, contrato
  en `COD_CONTRATO_SS`); sus integrantes están en `CONFIG_CUOTA_PER_CLIENTES` (PK `COD_CLIENTE, COD_CONFIGURACION,
  ORDEN`). En Plenitud casi todas las solicitudes tienen contrato (solo 8 sin `COD_CONTRATO_SS`).
- Estados de baja en Plenitud: 2008 BAJA (heredado, 513.816 solicitudes) y 5000 BAJA (56.216). Ninguna tiene `FECHA_BAJA`
  nula ni `SUSPENDIDO_HASTA` cargado. Los códigos de estado cambian por base: en DESARROLLO no existen 2008 ni 5000.
- En unas 43.600 combinaciones contrato + cédula hay más de una solicitud (casi siempre varias en baja; unas 7.000
  además tienen una activa). De ahí la regla "varias en baja → cargar por número de solicitud".
- Integrantes de solicitudes en baja: 711.743 salieron el mismo día que la solicitud y 1.042.232 antes (fallecidos,
  excluidos). Unas 1.860 solicitudes en baja no tienen ningún integrante con la misma fecha.
- La emisión (`CONFIG_ACTIVA_EMISION`) toma toda solicitud con `ESTADOS_DEUDAS.ACTIVA = 1` y `CUOTAS_PERIODICAS_HASTA`
  genera las cuotas siguientes desde la `FECHA_HASTA` de la última cuota existente, salteando períodos mientras
  `SUSPENDIDO_HASTA` sea posterior a la fecha de la cuota. El generador central que inserta cuotas,
  `GENERAR_CUOTAS_PERIODICAS` (lo llaman `GENERAR_CUOTAS_PER_GRAL`, `GEN_CUOTAS_PER_TODOS_CLI`,
  `PROC_GEN_CUO_PER_CONT_SS`, las renovaciones, entre otros), tiene la misma lógica (verificado leyendo el código en
  `plenitud-test`, task 6.1).
- Las bajas no anulan las cuotas ya generadas: en `plenitud-test`, 31.203 solicitudes en estado 5000 tienen 385.584
  cuotas sin anular, sin pago ni rendición con `FECHA_CUOTA` posterior a su `FECHA_BAJA` (227.752 con fecha igual o
  posterior a hoy; hay cuotas generadas hasta 2052). Ninguna tiene factura, comprobante de emisión o de imputación, ni
  movimiento de fondos. Al reactivar, sin más, volverían a ser deuda cobrable del período de baja.
- `PROC_ANULAR_CUOTA_PER(COD_CONFIGURACION, CUOTA, PAGO)` existe en Plenitud (no en DESARROLLO): pone `ANULADO = 1` y
  devuelve `RESULTADO = -1` si la cuota tiene factura, emisión, imputación, movimiento de fondos o de traslado, o está
  pagada/rendida. `ANULAR_BORRAR_CUOTAS_GENERADAS` borra cuotas y anula cupones ("usado en parque azul"): no aplica.
- `CONFIG_CUOTA_PER_CLIENTES` tiene en Plenitud `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA`, que DESARROLLO no tiene.
- En Plenitud (no en DESARROLLO, que solo tiene `TR_CONFIG_CUOTA_PER_CLI_INS`) `TR_CONFIG_CUOTA_PER_CLIENTES` (after
  update) copia a `HIST_CONFIG_CUOTA_PER_CLI` todo cambio de `FECHA_SALIDA` o `COD_MOTIVO_SALIDA`;
  `TR_CONFIG_CUOTAS_PERIODICAS_BI` solo exige `COD_SUCURSAL`.
- Patrón existente a copiar: `ImportacionMasivaSS` (100841145) lee el archivo con `FileReader`, lo manda como BLOB a
  `PROC_IMP_CSV_SEMI_ALTA_MASIVA`, que genera un `FILTRO` (`PROC_GENERAR_FILTRO`), parte el CSV con `SPLIT_STRING2` y
  carga una tabla semi temporal; la grilla se llena con `PROC_GET_SEMI_ALTA_MASIVA(FILTRO)`.

## Goals / Non-Goals

**Goals:**
- Objetos 100 % nuevos: ningún SP, webservice ni formulario existente cambia de comportamiento.
- Un proceso set-based en una sola transacción (el lote se aplica entero o no se aplica).
- Historial suficiente para auditar y para revertir un lote a mano.

**Non-Goals:**
- Revertir un lote desde el formulario (queda posible por SQL con el historial, sin UI).
- Tocar las cuotas impagas anteriores a la baja o con fecha igual o posterior a la reactivación, ni recalcular importes.
- Registrar la reactivación en `LOG_MODIF_CONFIGS` (descartado por el desarrollador: se eligió la tabla propia).
- Asignar el formulario a menús o perfiles de Plenitud (lo hace soporte al desplegar).

## Decisions

### D1. Estados configurables por macro, no fijos
`ESTREACORI` (`TIPO_DATO 'Caracter'`, `VALOR_CARACTER` = lista separada por comas, en Plenitud `2008,5000`) y `ESTREACDES`
(`'Numérico'`, `TABLA_REFERENCIA ESTADOS_DEUDAS`, en Plenitud `1`). El SP compara con
`',' || REPLACE(lista, ' ', '') || ',' CONTAINING ',' || COD_ESTADO_DEUDA || ','`.
*Alternativa descartada*: fijar 2008/5000/1 en el SP: no existen en DESARROLLO y rompería en otra base. *Alternativa
descartada*: "baja" = `ACTIVA = 0`: incluye ANULADO (2), RECHAZADA AUDITORIA (1002) y otros que no se deben reactivar.
Las macros se insertan sin valor; Plenitud las configura al desplegar.

### D2. Tabla semi temporal + validación privada reutilizada
`SEMI_REACTIVACION_MASIVA` (PK `FILTRO, NRO_FILA`) guarda cada fila del CSV con lo resuelto (`COD_CONFIGURACION`, titular,
estado, fecha de baja, integrantes a reactivar) y `ERRORES`. `PRV_VAL_SEMI_REACT_MASIVA(FILTRO, COD_CONTRATO_SS)` resuelve
y valida todas las filas; la llaman el análisis (`PROC_IMP_CSV_SEMI_REACT_MASIVA`) y el proceso
(`PROC_SET_REACTIVACION_MASIVA`), así una fila que cambió en el medio se descarta. `PRV_DEL_SEMI_REACT_MASIVA` borra un
`FILTRO` y, de paso, los de más de 2 días (la tabla no crece indefinidamente).

### D3. Contrato de retorno según `firebird-conventions`
Los tres SPs que llama el formulario devuelven `RESULTADO SMALLINT` (1 ok / 0 error) + `MENSAJE_ERROR VARCHAR(500)`.
Los `PRV_*` no lo usan: señalizan con excepciones. Se aparta a propósito de `ImportacionMasivaSS` (que usa 0/-99).
Los errores por fila no son errores del SP: van en `ERRORES` y el SP devuelve `RESULTADO = 1`.

### D4. Integrantes a reactivar: misma fecha que la baja de la solicitud
Criterio: `CAST(FECHA_SALIDA AS DATE) = FECHA_BAJA` de la solicitud (decisión del desarrollador). Una solicitud sin
ningún integrante en esa condición no se reactiva (error de fila): una solicitud activa sin integrantes la volvería a dar
de baja el change `dm-ticket-73413` en la próxima conversión.

### D5. Período de baja sin cobrar: `SUSPENDIDO_HASTA` para lo nuevo, anulación para lo ya generado
Dos mecanismos complementarios:
- **Cuotas que se generen de acá en más**: `SUSPENDIDO_HASTA = MAXVALUE(COALESCE(SUSPENDIDO_HASTA, CURRENT_DATE),
  CURRENT_DATE)`. Reutiliza el salto que ya hacen `GENERAR_CUOTAS_PERIODICAS` y `CUOTAS_PERIODICAS_HASTA`; no se toca la
  emisión. El salto es por períodos enteros, así que el período en curso a la fecha de reactivación no se cobra si empezó
  antes (supuesto documentado).
- **Cuotas ya generadas**: se anulan con `PROC_ANULAR_CUOTA_PER` las cuotas sin anular, sin pago ni rendición, con
  `FECHA_BAJA <= FECHA_CUOTA < fecha de reactivación`. El mismo límite superior que el salto de `SUSPENDIDO_HASTA`: el
  período en curso, si empezó antes de reactivar, tampoco se cobra. Las de fecha igual o posterior siguen vigentes.
*Alternativas descartadas*: borrar las cuotas (como `ANULAR_BORRAR_CUOTAS_GENERADAS`): se pierde trazabilidad. `UPDATE
ANULADO = 1` directo: duplica las reglas de anulación que ya tiene Plenitud. Bloquear la reactivación de solicitudes con
cuotas generadas: dejaría afuera a más de la mitad de las bajas. Insertar cuotas anuladas por los períodos faltantes:
ensucia `CUOTAS_PERIODICAS` y otros procesos las leen.

### D6. Historial en cuatro tablas con valores anteriores
`REACTIVACIONES_SOLICITUDES` (lote, PK por `GEN_REACTIVACIONES_SOLICITUDES`), `REACTIVACIONES_SOL_DETALLES` (PK lote +
`COD_CONFIGURACION`), `REACTIVACIONES_SOL_INTEGRANTES` (PK lote + `COD_CLIENTE, COD_CONFIGURACION, ORDEN`) y
`REACTIVACIONES_SOL_CUOTAS` (PK lote + `COD_CONFIGURACION, CUOTA, PAGO`, con `FECHA_CUOTA`; revertir = `ANULADO = 0`).
Se insertan
**antes** de los `UPDATE`, leyendo los valores actuales, y los `UPDATE` se hacen por join con esas tablas (lo que se
reactiva es exactamente lo que quedó registrado). Sin FK a `CONFIG_CUOTAS_PERIODICAS` / `CONFIG_CUOTA_PER_CLIENTES` para
no bloquear depuraciones futuras; FK solo del detalle al lote.

### D7. Nivelación de `CONFIG_CUOTA_PER_CLIENTES` en DESARROLLO
Se agregan `COD_USUARIO_BAJA T_CLAVE_UNICA` y `FECHA_HORA_BAJA T_FECHA_HORA` (mismos dominios que Plenitud) con un
`EXECUTE BLOCK` idempotente que solo agrega lo que falta. Así el SP es el mismo en ambas bases, sin precompilador.

### D9. Nivelación de `PROC_ANULAR_CUOTA_PER` y validación previa
Se crea en DESARROLLO con el texto exacto de `plenitud-test` (`CREATE OR ALTER`, misma firma: 3 `INTEGER` de entrada,
`RESULTADO INTEGER` y `MENSAJE_ERROR VARCHAR(100)` de salida). Al archivar no se sube a migraciones si el hash coincide con
el de Plenitud. `PRV_VAL_SEMI_REACT_MASIVA` replica sus condiciones (factura, emisión, imputación, movimiento de fondos o
de traslado) sobre las cuotas a anular y marca la fila con error, para que el SP nunca rechace a mitad del lote; si aun así
devuelve `RESULTADO <> 1`, `PROC_SET_REACTIVACION_MASIVA` lanza una excepción con su mensaje y la transacción del lote
vuelve atrás entera. La semi temporal guarda `CANT_CUOTAS_ANULAR` por fila para mostrarla en la grilla.

### D8. Formulario
Proceso `abm/reactivacion_masiva_ss`, sin `NOMBRE_TABLA` (no es ABM), módulo Servicios Sociales. Controles:
`COD_CONTRATO_SS` (17, dataset `PROC_GET_CONTRATOS_MASIVO_IMP(@COD_USUARIO)`, filtro `COD_USUARIO` en `FORM_ONLOAD`
como en 100841145), `TIPO_IDENTIFICACION` (15, opciones fijas "Cédula"/"Número de solicitud" cargadas en `FORM_ONLOAD`:
excepción de CTRL-01), `FILECSV` (7), `btnLimpiar` y `btnProcesar` (25), `filtro` (4, oculto), `spinner` (38), título con
Titulo JK3 (39) y la SELGRID (20) `GRILLAREACTIVACION` (GRID-01). Columnas de código y cantidad en INPUT INT sin clase
numérica (excepción de CTRL-03); fechas formateadas con `moment` como en 100841145. El resaltado de filas con error se
hace en el `draw` de DataTables igual que `mostrarDataTemporal` de 100841145. Lógica de negocio solo en SPs (BD-01).

## Risks / Trade-offs

- [Plenitud emite con otro proceso que no respeta `SUSPENDIDO_HASTA`] → task de verificación en `plenitud-test` con una
  solicitud reactivada (emisión de prueba) antes de dar por cerrado; si falla, se replantea D5 antes de desplegar.
- [Lotes grandes (miles de filas) y SP lento] → la validación recorre las filas con un cursor (cada fila hace consultas
  por índice: `CLIENTES.NRO_DOCUMENTO`, PK de `CONFIG_CUOTAS_PERIODICAS`), el historial se graba con `INSERT ... SELECT`
  y los `UPDATE` van por PK a partir del historial (un `UPDATE ... WHERE EXISTS` sobre `CONFIG_CUOTA_PER_CLIENTES`
  recorrería la tabla entera). Límite de 4 MB de archivo, igual que 100841145. Se mide el tiempo con un lote real en
  `plenitud-test` (task 6.2).
- [Reactivar por error un lote entero] → confirmación con cantidades antes de procesar; historial con valores anteriores
  para revertir por SQL.
- [Cédulas con formato distinto (puntos, guiones, ceros)] → se compara `TRIM` exacto contra `CLIENTES.NRO_DOCUMENTO`,
  sin normalizar (misma regla que la importación existente); una cédula mal escrita sale como "no encontrada".
- [Lotes con muchas cuotas a anular] → una llamada a `PROC_ANULAR_CUOTA_PER` por cuota, por PK; se mide en la task 6.2.
- [Reemplazar SPs ya aplicados en DESARROLLO (05, 07, 08) y alterar `SEMI_REACTIVACION_MASIVA`] → respaldo previo en
  `rollback/` (task 9.1) y confirmación del grupo en `jkmate-apply`.
- [`ALTER TABLE` sobre una tabla grande de DESARROLLO] → solo agrega columnas nulas (operación de metadatos en
  Firebird 3); rollback con `DROP` en `rollback/`.

## Migration Plan

1. DESARROLLO: scripts de `db-scripts/reactivacion_masiva_ss/pendientes/` en orden (01 a 08, y después 09 a 13 para la
   anulación de cuotas), con confirmación en `jkmate-apply`; `datos-prueba/` para configurar las macros de prueba.
2. Plenitud: subir los DDL por ClienteFlutterMigraciones al archivar. El `ALTER TABLE CONFIG_CUOTA_PER_CLIENTES ADD
   ...` que deja el 01 en `DB_AUDITORIA_CAMBIOS` **no** se sube (en Plenitud las columnas ya existen y fallaría), ni
   `PROC_ANULAR_CUOTA_PER` (09) si su texto es el mismo que en Plenitud: excluirlos al previsualizar la subida en
   `jkmate-archive`. Configurar `ESTREACORI = 2008,5000` y `ESTREACDES = 1`.
3. Rollback: borrar el formulario, los SPs y las tablas nuevas; el `ALTER` tiene su inverso en `rollback/`.
