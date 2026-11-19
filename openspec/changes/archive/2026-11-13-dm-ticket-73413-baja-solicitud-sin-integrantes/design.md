## Context

- `PROC_LLAMADA_A_SERVICIO_SEP` no tiene transacción explícita propia y hace muchas escrituras (extinto, servicio,
  artículos, contratos, descuentos, estado de la llamada) antes del bloque "Damos de baja al afiliado". Un error que
  aparezca recién en ese bloque deja el servicio a medio crear.
- **DESARROLLO y `plenitud-test` tienen versiones distintas del SP**, con la misma firma. La de Plenitud (22.155
  caracteres) suma protegidos (`CONFIG_CUOTA_PER_PROTEGIDOS`), graba `COD_CONFIGURACION`/`COD_PROTEGIDO` en el servicio,
  la lógica de parcela con `PRJ_TEPIC`, `PROC_CREAR_ACCIONES_X_SERV_SEP` y artículos con orden/asociado. Llama a
  `PROC_ALTA_BASICA_EXTINTO` (10 entradas), `PROC_GRABAR_ORDEN_SERVICIO` (25) y `PROC_INGRESO_ARTS_SERVICIO_SEP` (21), que
  en DESARROLLO tienen 9, 24 y 15. Por decisión del desarrollador, la base del cambio es la versión de Plenitud y
  DESARROLLO se nivela.
- Brechas de esquema entre DESARROLLO y Plenitud: `SERVICIO_SEPELIO_ARTICULOS.COD_CONFIGURACION/COD_CLIENTE_SS/ORDEN_SS`
  (las escribe `PROC_INGRESO_ARTS_SERVICIO_SEP`) y `CALL_CENTER_LLAMADAS_ARTICULOS.ORDEN_ASOCIADO` (la lee el SP
  principal; se detectó recién al compilarlo en DESARROLLO, el resto de las columnas y SPs que usa existen).
- En Plenitud las solicitudes individuales tienen sus integrantes en `CONFIG_CUOTA_PER_CLIENTES` (muchas con un único
  TITULAR). `CONFIG_CUOTA_PER_PROTEGIDOS` se usa en solicitudes colectivas (miles de protegidos por configuración).
- `PROC_GET_TODOS_BAJA_CONFIG(COD_CONFIGURACION)` existe en ambas bases con igual código: devuelve 1 si no queda ningún
  `CONFIG_CUOTA_PER_CLIENTES` con `FECHA_SALIDA` nula y la cabecera no tiene `FECHA_BAJA`.
- **Base del JS: la versión vigente de hoy, idéntica a `plenitud-test`.** Al tomar el formulario (2026-11-12) quedaron
  vigentes en DESARROLLO `FORM_SCRIPTS` 172791 y los 23 eventos de controles, iguales (largo y `HASH`) a los de Plenitud
  (`FORM_SCRIPTS` 42435, del 2026-06-06). La versión de DESARROLLO del 2026-09-03 (`FORM_SCRIPTS` 166036: `async
  logicaConvertir`, `BSConfirmAsync`, chequeo `PROC_CANT_ART_X_SERV_CALL_LLAM`) nunca llegó a Plenitud y, por decisión
  del desarrollador, no se usa como base: queda en el historial de `PROCESOS_SISTEMAS_EVENTOS`.
- En el formulario, el click del control 100382891 (evento 353423) lee `#lblCodLla`, que no existe (el hidden del
  código de llamada es `#lblCodLLamada`, control 11253253, que hoy solo setea `finalizarLlamada`), y además
  `convertirLlamada()` abre el modal `MODTIT` sin guardar el código de la llamada en ningún lado. Así
  `Set_Cliente_Nuevo_SS_Llamada` recibe `COD_LLAMADA` vacío y `logicaConvertir()` corre sin argumento. Los 7 callbacks de éxito de
  `Insertar_Llamada_a_Ser_Sep` en `FORM_SCRIPTS` (`insertarLlamadaModal`, línea ~443, y 6 dentro de `logicaConvertir`,
  líneas ~611, 682, 739, 794, 865, 921) no miran `COD_ERROR`: muestran el `BSAlert` de éxito y llaman a
  `buscarLlamadas()`.

## Goals / Non-Goals

**Goals:**
- Que la validación de la macro no deje datos a medio grabar.
- Que DESARROLLO compile la versión de Plenitud sin romper a otros consumidores de los SPs nivelados.

**Non-Goals:**
- Contar `CONFIG_CUOTA_PER_PROTEGIDOS` para decidir la baja: se usa el mismo criterio que `PROC_GET_TODOS_BAJA_CONFIG`
  (solo `CONFIG_CUOTA_PER_CLIENTES`).
- Unificar las dos versiones del SP más allá de lo necesario para compilar.

## Decisions

1. **Pre-cálculo al inicio, ejecución al final.** En el bloque inicial donde hoy se valida `CCPC_FAL` (antes de
   `PROC_ALTA_BASICA_EXTINTO`) se calcula `QUEDA_SIN_INTEGRANTES`: la cabecera no tiene `FECHA_BAJA` y no existe otro
   `CONFIG_CUOTA_PER_CLIENTES` activo distinto de (`COD_CLIENTE_SS`, `ORDEN_SS`). Solo en ese caso se lee `SOLEDOBAJA`
   (unida a `ESTADOS_DEUDAS` con `ACTIVA = 0`) y, si no hay valor válido, se devuelve `COD_ERROR = -17` con
   `MSG_ERROR_OS` y `EXIT`, sin haber escrito nada. Después del bloque de baja del afiliado (y del cambio de titular), se
   confirma con `PROC_GET_TODOS_BAJA_CONFIG` y se hace el `UPDATE` de la cabecera con el estado ya leído.
   *Alternativa descartada:* validar dentro del bloque de baja → dejaría servicio, extinto y llamada convertidos sin baja
   de solicitud. *Alternativa descartada:* `EXCEPTION` para revertir → el SP usa el contrato `COD_ERROR` y el formulario
   espera esa salida.
2. **`COD_ERROR = -17`.** Los códigos -1 a -11 y -15 ya están usados. Se evita -16 porque un script anterior
   (`db-scripts/llamada_cob_paq/aplicados/20260907-propagar-descuento-...`) lo usó para `MOTISALCA`. Mensaje:
   `'No está configurado el estado de baja de la solicitud (macro SOLEDOBAJA). La solicitud quedaría sin integrantes
   activos: configure la macro en Configuración General y vuelva a convertir.'` (cabe en `MSG_ERROR_OS VARCHAR(255)`).
3. **`UPDATE` directo de la cabecera** (`COD_ESTADO_DEUDA`, `FECHA_BAJA = CAST(MAX(FECHA_SALIDA) AS DATE)`,
   `COD_USUARIO_BAJA`), no `PROC_BAJA_CERTIFICADO`. Decisión del desarrollador: `PROC_BAJA_CERTIFICADO` exige un motivo
   "cargo" (`MOTISALCA`, inexistente en Plenitud) y anula cupones, lo que está fuera de alcance.
4. **Macro propia `SOLEDOBAJA`** (`TIPO_DATO 'Numérico'`, `TABLA_REFERENCIA ESTADOS_DEUDAS`), se lee como
   `COALESCE(VALOR_NUMERICO, VALOR_ENTERO)`. Se da de alta sin valor: en DESARROLLO permite probar el -17, y en Plenitud se
   configura en 5000 (el estado que usan hoy sus bajas manuales). *Alternativa no usada:* reusar `ESTDEURETI` ("Estado
   deuda retiro masivo"), que es de otro proceso.
5. **Nivelación con `DEFAULT NULL`.** Los parámetros nuevos de `PROC_ALTA_BASICA_EXTINTO`, `PROC_GRABAR_ORDEN_SERVICIO` y
   `PROC_INGRESO_ARTS_SERVICIO_SEP` se declaran al final y con `DEFAULT NULL`, así `Insertar_Art_Ind` (15 argumentos)
   sigue funcionando. El cuerpo de cada uno es el de `plenitud-test`, sin cambios.
6. **`PROC_CREAR_ACCIONES_X_SERV_SEP` se nivela combinando ambas versiones** (pedido del desarrollador: mantener las
   dos partes si alguna tenía funcionamiento propio). Comparadas, tienen la misma lógica: 7 orígenes de acciones
   (tipo de servicio, cobertura, catering, artículo y entidades) con los códigos -1 a -7. Solo difieren en:
   - **Salida:** `OUTPUT_PARAM` en DESARROLLO y `RESULTADO` en Plenitud. Se devuelven **ambas** con el mismo valor, y el
     SP principal mantiene la llamada de Plenitud (`SELECT PCAS.RESULTADO`).
   - **Hora:** `PROC_TIMEAENTERO(CURRENT_TIMESTAMP)` en cada insert (DESARROLLO) y `PROC_GET_HORA_A_ENTERO(CURRENT_TIME)`
     una vez (Plenitud). Se usa la de Plenitud: los dos helpers existen en ambas bases y calculan segundos desde la
     medianoche, con una diferencia de redondeo de menos de un segundo.

   Consumidores en DESARROLLO: `abm/retiro_finado` y `abm/funeraria_reg_civ`, que no leen la salida.
   *Alternativa descartada:* llamada posicional sin nivelar, que dejaba las dos bases divergentes.
7. **JS:** `convertirLlamada()` guarda `data[seleccionado].COD_LLAMADA` en el hidden `#lblCodLLamada` antes de abrir
   `MODTIT`, y el click del control 100382891 lo lee con `$("#lblCodLLamada").val()` para el parámetro y para
   `logicaConvertir(codLlamada)`, con `BSAlert` en el error (decisión del desarrollador: reusar el hidden existente en
   vez de una variable global). `CambioTitularNuevo()` tiene el mismo defecto pero nadie la llama: queda fuera. En `FORM_SCRIPTS` se agrega una función
   `mostrarResultadoConversion(resultados)` que centraliza el chequeo de `COD_ERROR` y la usan los 7 callbacks de
   `Insertar_Llamada_a_Ser_Sep`. También se cambian los `alert(error)` de esos 7 callbacks por `BSAlert`. El resto de
   los `alert` del evento no se toca.

## Risks / Trade-offs

- [`PROC_GRABAR_ORDEN_SERVICIO` cambia la numeración de `CODIGO` en DESARROLLO (prefijo de sucursal en vez de
  `COD_SUCURSAL`)] → solo lo usa este SP. Se prueba una conversión en DESARROLLO y se compara el `CODIGO` generado con el
  último existente.
- [`abm/llamada_art` y `abm/llamada_cob_paq` heredan la baja automática y el -17, y probablemente tampoco miran
  `COD_ERROR`] → task de revisión. Si no lo muestran, se agrega el mismo chequeo o se documenta como pendiente, con
  decisión del desarrollador al aplicar.
- [El SP principal en DESARROLLO pasa a tener lógica de Plenitud (protegidos, `PRJ_TEPIC`) que otros clientes reciben al
  migrar] → es la nivelación elegida. Queda en el Impact del proposal y se revisa al subir la migración.
- [`ALTER TABLE ADD` no es idempotente] → se aplica una sola vez, y el script tiene el `DROP` inverso en el encabezado.

## Migration Plan

1. Extraer el rollback de los 4 SPs a `db-scripts/consulta_llamadas_cc/rollback/`.
2. Aplicar en DESARROLLO, en orden: columnas → `PROC_ALTA_BASICA_EXTINTO` → `PROC_GRABAR_ORDEN_SERVICIO` →
   `PROC_INGRESO_ARTS_SERVICIO_SEP` → `PROC_CREAR_ACCIONES_X_SERV_SEP` → macro → `PROC_LLAMADA_A_SERVICIO_SEP`.
3. JS del formulario, compilar y probar.
4. En Plenitud: el SP principal y `PROC_CREAR_ACCIONES_X_SERV_SEP` (que suma `OUTPUT_PARAM`) se llevan por el
   repositorio de migraciones. Los otros 3 SPs nivelados y las columnas ya existen allí. Configurar `SOLEDOBAJA = 5000`.

**Rollback:** recrear los SPs desde `rollback/`, `DELETE` de la macro y `DROP` de las 3 columnas (en ese orden, después
de restaurar `PROC_INGRESO_ARTS_SERVICIO_SEP`).
