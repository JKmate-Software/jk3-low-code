# Design

## Context

Ver `proposal.md` (Why). Estado relevado el 2026-12-02:

```
generarCupones() -> getrowNoGenera()
   FILTRO_TABLA_VENC = generarFiltro("grillaVencimientos", "GENERADOR")   <- filas seleccionadas, GEN_TABLA_FILTRO
   -> PROC_GENCUPONES_EMITIRFECHA(..., FILTRO_TABLA_VENC, ...)
        PRJ_ZUNDA=1 -> A_EMITIR_COMPROBANTES_FECH_GRUP -> EMITIR_COMP_FECHAS_CONF_FDD_FHH
        resto       -> A_EMITIR_COMPROBANTES_FECHAS5 + EMITIR_COMP_FECHAS_CONF2
           INSERT INTO PRE_VENCIMIENTOS_COMPROBANTES
           SELECT ... FROM SEMI_FILTRO_COMPROBANTES_VENC S WHERE S.GENERADOR = :<filtro>
           ('Porcentaje' -> MONTO * valor / 100; 'Importe' -> valor fijo)
```

- `SEMI_FILTRO_COMPROBANTES_VENC` (PK `GENERADOR`, `ORDEN`; tipos `T_TIPO_MONTO` = `'Importe'|'Porcentaje'`, default `'Importe'`, NOT NULL) y `GEN_SEMI_FILTRO_COMP_VENC` existen iguales en DESARROLLO y Zunda.
- DESARROLLO vs Zunda (comparado por hash de `RDB$PROCEDURE_SOURCE`): faltan `EMITIR_COMP_FECHAS_CONF_FDD_FHH` y `A_EMITIR_COMPROBANTES_FECH_GRUP`; `PROC_GENCUPONES_EMITIRFECHA` no tiene la rama `PRJ_ZUNDA`; `PROC_EXISTE_PRECOMPILADOR2` difiere. `EMITIR_COMP_FECHAS_CONF2`, `GEN_CUOTAS_EMITIR_COMP_FECHAS` y `PROC_INSERTA_SEMI_FIL_COMP_VEN` son idénticos. Todo lo que usa `FDD_FHH` (`DOMICILIO_SIMPLE`, `JKMT_TOTAL_IMP_ART`, `CARGOS_INGRESAR_EMISION` y las columnas que toca) existe en DESARROLLO.
- `PROC_EXISTE_PRECOMPILADOR2` en DESARROLLO hace `EXISTE = ''` sobre un `INTEGER`: falla siempre con "Conversion error from string """. En Zunda arranca en 0 y busca en `PRECOMPILADOR2` (Zunda tiene `PRECOMPILADOR = 'PRJ_ARGENTINA'`, `PRECOMPILADOR2 = 'PRJ_ZUNDA'`; en DESARROLLO las dos columnas son iguales). No tiene dependencias en DESARROLLO.
- Hay dos SPs viejos que insertan vencimientos y no sirven: `PROC_INSERTA_SEMI_FIL_COMP_VEN` (condición invertida, toma un GEN nuevo por fila; el UPDATE usa `:DESCUENTO` en vez de `:DESCUENTO_ENTRA`) y `PROC_INSER_GRILLA_SEM_FIL_COMV` (inserta en `SEMI_GRILLA_FIL_COMPROBA_VENCI`, que la emisión no lee).
- `abm/emisiondechequeras` (1000010136) también llama a `PROC_GENCUPONES_EMITIRFECHA` y no manda `FILTRO_TABLA_VENC`.

## Goals / Non-Goals

**Goals:**
- Que la grilla de vencimientos sea cargable y que sus datos lleguen a `PRE_VENCIMIENTOS_COMPROBANTES`.
- Validar los vencimientos en la base (BD-01) con mensajes por fila que el formulario muestra tal cual.
- Que la emisión de DESARROLLO tenga la misma lógica que Zunda, sin romper `abm/emisiondechequeras`.

**Non-Goals:**
- Corregir o borrar `PROC_INSERTA_SEMI_FIL_COMP_VEN` y `PROC_INSER_GRILLA_SEM_FIL_COMV`.
- Tocar `A_EMITIR_COMPROBANTES_FECHAS5` o `PROC_LLENAR_TABLA_TEMP_FILTRO` (difieren de Zunda pero no son el camino de vencimientos).
- Precargar vencimientos por defecto (por ejemplo desde `CONFIG_VENCIMIENTOS_CUOTAS`, que es otra cosa: vencimientos por días de cada configuración de cuota).
- Linkear webservices que el formulario ya usa sin declarar (`PROC_GENCUPONES_EMITIRFECHA`, `PROC_LLENAR_TABLA_TEMP_FILTRO`): queda como observación, sin cambio.

## Decisions

### D1. SELGRID editable en línea, no DATAGRID
`grillaVencimientos` (111121317) sigue como SELGRID (20). Sus columnas pasan a `EDITABLE = 1` y las filas se agregan y eliminan con `FuncionesGrillas.agregarFilaInline` / `eliminarFilaInline`, con un ícono de eliminar en una columna `ELIMINAR`. Es el patrón de `1000110356-indumentaria` (`INDUMENTARIAS`, 100201123, también sin `NOMBRE_TABLA`).
- Alternativa descartada: DATAGRID (19), que pedía la tarea. GRID-01 dice que no funciona fuera de un ABM con `NOMBRE_TABLA`, y este formulario no lo tiene. Lo confirmó el desarrollador.

### D2. Tipos de columna
- `FECHA_HASTA`: INPUT DATE (18). La convención JS pide INPUT DATE2 (27), pero no hay ninguna columna de grilla en DESARROLLO que use 27; 18 es lo que ya funciona en una SELGRID editable (`INDUMENTARIAS.FECHA_RECIBIO`).
- `PUNITORIO`, `DESCUENTO`: INPUT TEXT (1) con `CLASE = jk_Numero` (GRID-02). `val()` devuelve el valor real sin formato.
- `TIPO_MONTO_PUNITORIO`, `TIPO_MONTO_DESCUENTO`: SELECT AJAX (17) con `DATASET` a `PROC_GET_TIPOS_MONTO` (CTRL-01). Los 4 campos de dataset se mandan juntos en `modificar_columna_grilla` (`DATASET`, `CAMPO_CLAVE_DATASET`, `CAMPO_DESC_DATASET`, `CAMPO_FILTRO = "A"`), si no quedan en NULL.
- `GENERADOR`, `ORDEN`: `OCULTA = 1`. El orden lo da la posición en la grilla.
- Botón "Agregar vencimiento": control BUTTON nuevo dentro de `tab_Vencimiento`, antes de la grilla, con evento `click` que llama a `agregarVencimiento()`.

### D3. Lote en `SEMI_FILTRO_COMPROBANTES_VENC` con su propio generador
El SP nuevo usa `GENERADOR` y `GEN_SEMI_FILTRO_COMP_VENC`, no `FILTRO` + `GEN_FILTRO_SEMI` como pide el patrón SEMI de `firebird-conventions`. La tabla y los SPs de emisión que la leen ya existen así (en DESARROLLO y en clientes). Cambiarlos sería un cambio de esquema sin beneficio para este pedido.

### D4. SP nuevo `PROC_INS_SEMI_FILTRO_COMP_VENC` con BLOB, no corregir el viejo
- Firma: `(P_GENERADOR INTEGER, P_FILAS BLOB SUB_TYPE 1)` -> `(GENERADOR INTEGER, RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(500))`. Si `P_GENERADOR` es NULL abre un lote nuevo; si viene, agrega a ese lote (contrato `PROC_INS_SEMI`). El formulario siempre lo manda NULL.
- Formato de `P_FILAS`: una fila por vencimiento separada por `|`, campos por `;` en el orden `FECHA_HASTA (AAAA-MM-DD);PUNITORIO;TIPO_MONTO_PUNITORIO;DESCUENTO;TIPO_MONTO_DESCUENTO`, decimales con `.`. Montos vacíos -> 0; tipo vacío -> `Importe`. Se parte con `SPLIT_STRING2` (existe en DESARROLLO y Zunda).
- Dos pasadas: la primera solo valida (fecha, montos >= 0, descuento porcentual <= 100, tipos válidos, fechas crecientes) y ante el primer error devuelve `RESULTADO = 0` con el mensaje de la spec, sin insertar nada. La segunda inserta con `ORDEN` = posición. Sin filas -> `RESULTADO = 0`, "Debe cargar al menos un vencimiento en la solapa Vencimientos.".
- Sin `WHEN ... DO`: un error de la base (fecha mal formada, conversión) se propaga y lo muestra el formulario.
- Una sola llamada para todas las filas (prohibido el loop de webservice).
- Alternativa descartada: corregir `PROC_INSERTA_SEMI_FIL_COMP_VEN`. Habría que llamarlo fila por fila y cambiar un objeto existente que puede usar otro cliente.

### D5. Descarte del lote: `PROC_DEL_SEMI_FILTRO_COMP_VENC`
`(P_GENERADOR INTEGER)` -> `(RESULTADO, MENSAJE_ERROR)`. Borra el lote. El formulario lo llama después de `PROC_GENCUPONES_EMITIRFECHA`, con éxito o con error. El patrón SEMI deja el descarte a cargo de `PROC_DEL_SEMI` explícito. Si este borrado falla, se avisa, pero el resultado de la emisión ya se mostró.

### D6. Obligatoriedad en el formulario y en el SP nuevo, no en `PROC_GENCUPONES_EMITIRFECHA`
`abm/emisiondechequeras` llama a `PROC_GENCUPONES_EMITIRFECHA` sin `FILTRO_TABLA_VENC`. Si se validara ahí, ese formulario dejaría de emitir. El control va en `generarCupones()` (grilla vacía, antes de llamar a nada) y en `PROC_INS_SEMI_FILTRO_COMP_VENC` (respaldo).

### D7. Llevar la emisión de DESARROLLO a la versión de Zunda
- `EMITIR_COMP_FECHAS_CONF_FDD_FHH` y `A_EMITIR_COMPROBANTES_FECH_GRUP`: copia exacta del fuente de Zunda (firma tomada de `RDB$PROCEDURE_PARAMETERS` de Zunda), en ese orden (el segundo usa al primero).
- `PROC_GENCUPONES_EMITIRFECHA`: copia de Zunda, corrigiendo solo el texto "Selccionar" -> "Seleccionar". Misma firma.
- `PROC_EXISTE_PRECOMPILADOR2`: copia de Zunda (`EXISTE = 0`, busca en `PRECOMPILADOR2`). Sin esto, la versión nueva de `PROC_GENCUPONES_EMITIRFECHA` fallaría en DESARROLLO al consultar `PRJ_ZUNDA`.
- Los scripts se arman desde el fuente leído por `firebird-zunda` (solo lectura) y se revisan contra caracteres fuera de ISO-8859-1 (los fuentes de Zunda traen `'EmisiÃ³n'` mal codificado: se escribe `'Emisión'`).

### D8. Llamadas desde el JS
Las tres llamadas nuevas usan `WebserviceJKMT.Ejecutar` con callback de error y `asincrono = false`, para mantener el flujo secuencial de `generarCupones()`. Los tres caminos de error (callbackError, `RESULTADO != 1`, respuesta vacía) se muestran con `BSAlert`. No se usa `await` (memoria del proyecto: en la web JK3 vieja de los clientes da `undefined`). `getrowNoGenera()` recibe el `GENERADOR` como parámetro en vez de llamar a `generarFiltro()` para vencimientos.

## Risks / Trade-offs

- [La rama `PRJ_ZUNDA` no se puede probar en DESARROLLO (no tiene ese precompilador)] -> en DESARROLLO se prueba el camino `EMITIR_COMP_FECHAS_CONF2`, que lee la misma tabla. La rama Zunda la verifica el desarrollador en producción de Zunda (no tiene base de testing) después del pase, con una emisión real acotada a un cliente.
- [`FuncionesGrillas.data(id).filas` puede no reflejar la edición de una fila no guardada] -> la task de lectura de la grilla lo verifica en el formulario compilado y, si hace falta, lee con `FuncionesGrillas.controles(id).porFila(i)` (como `indumentaria`).
- [Cambiar `PROC_EXISTE_PRECOMPILADOR2` en DESARROLLO] -> hoy está roto y no tiene dependientes; el cambio solo lo arregla. Rollback en `rollback/`.
- [Lotes huérfanos si el navegador se cierra entre el insert y el delete] -> filas sueltas en una tabla de staging, sin efecto en la emisión. Se aceptan.
- [Formato de texto en el BLOB (separadores `|` y `;`)] -> los campos son fechas, números y dos valores fijos: ninguno puede traer esos caracteres.

## Migration Plan

1. Aplicar en DESARROLLO, en orden, los scripts de `db-scripts/EmisionChequera/pendientes/` (con su rollback previo para los dos modificados), con el ok del desarrollador en `jkmate-apply`.
2. Crear webservices, cambios de grilla y eventos; compilar.
3. Pase a Zunda, antes de archivar (la verificación 6.4 lo necesita). Relevado el 2026-12-02 con `firebird-zunda`. Orden: SPs, webservices, formulario.
   - SPs nuevos, que no existen en Zunda (scripts 05, 06, 07): `PROC_INS_SEMI_FILTRO_COMP_VENC`, `PROC_DEL_SEMI_FILTRO_COMP_VENC`, `PROC_GET_TIPOS_MONTO`.
   - Webservices nuevos, que no existen en Zunda: `PROC_INS_SEMI_FILTRO_COMP_VENC`, `PROC_DEL_SEMI_FILTRO_COMP_VENC`.
   - Formulario `abm/EmisionChequera` (1111210210). Su `FORM_SCRIPTS` en Zunda es el original de DESARROLLO salvo la línea 7: no se pisa nada propio de Zunda.
   - No se pasan, porque ya existen en Zunda (los de DESARROLLO son copias): `EMITIR_COMP_FECHAS_CONF_FDD_FHH`, `A_EMITIR_COMPROBANTES_FECH_GRUP`, `PROC_EXISTE_PRECOMPILADOR2`, `SEMI_FILTRO_COMPROBANTES_VENC`, `GEN_SEMI_FILTRO_COMP_VENC`, `T_TIPO_MONTO`, `SPLIT_STRING2`.
   - `PROC_GENCUPONES_EMITIRFECHA` difiere de Zunda solo por el typo "Selccionar": pasarlo es opcional.
   - El resto de los clientes, por ClienteFlutterMigraciones en `jkmate-archive`.
Rollback: restaurar los dos SPs modificados desde `rollback/`, y hacer `DROP` de los nuevos (indicado en el encabezado de cada script).
