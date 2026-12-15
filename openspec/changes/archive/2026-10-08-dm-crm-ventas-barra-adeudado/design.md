## Context

- `PROC_GET_CONTRATOS_VENDEDOR_CRM` tiene dos bloques. El de `CONTRATOS`/`CREDITOS`/`CUOTAS` está
  comentado (código muerto). El activo recorre `CONFIG_CUOTAS_PERIODICAS` y devuelve siempre
  `COD_CREDITO = NULL`. Por eso `cargarVentas()` usa en todas las filas `plantillaCotizacionSS`, la
  plantilla que tiene la barra "Adeudado".
- El webservice homónimo es `DATASET_SQL` con `select * from PROC_GET_CONTRATOS_VENDEDOR_CRM(...)`,
  así que una columna de salida nueva llega al JS sin tocar el webservice.
- La última versión aplicada del SP está en
  `db-scripts/crm_ventas/aplicados/20260907-agregar-filtro-fechas-contratos-vendedor.sql`. El nuevo
  script parte del DDL vigente (`extract_ddl`), no de ese archivo, por si hubo cambios posteriores.
- En el bloque activo hoy pasa esto:
  - El primer `SUM/COUNT` filtra `CU.COD_CONFIGURACION = :COD_CREDITO`, que vale `NULL`, así que no
    trae filas.
  - El segundo `SUM/count` (pagadas) pisa `TOTAL_CUOTAS` con la cantidad de cuotas pagadas.
  - `PORCENTAJE_PAGADO = TOTAL_CUOTAS * 100 / 3`.
  - El cursor hace `INTO ... :COD_VENDEDOR`, que pisa el parámetro de entrada.

## Goals / Non-Goals

**Goals:**
- Que el valor de la barra salga de una columna con nombre propio (`PORCENTAJE_ADEUDADO`), sin
  cambiar el significado de una columna existente.
- Que el script de BD sea un `CREATE OR ALTER` completo, idempotente y revisable en un solo archivo.

**Non-Goals:**
- Corregir o eliminar `PORCENTAJE_PAGADO` / `PORCENTAJE_COMISION`. Se dejan con su cálculo actual
  porque no hay otro consumidor que los lea en el bloque activo, y corregirlos requiere definir qué
  significan para abonos periódicos. Queda anotado como deuda técnica.
- Agregar al SP el contrato `RESULTADO`/`MENSAJE_ERROR`. Es un SP de consulta `SELECT`able ya en
  producción, y agregar columnas de error cambiaría su forma de uso sin que lo pida este change.

## Decisions

**1. Columnas nuevas en vez de redefinir `PORCENTAJE_PAGADO`.**
Reusar `PORCENTAJE_PAGADO` para guardar la deuda haría que el nombre diga lo contrario del valor.
Agregar columnas al final de `RETURNS` es el cambio de firma de menor riesgo: es aditivo, y
`select *` no depende de su posición.

**2. Base del porcentaje: solo cuotas vencidas, por importe (`TOTAL`), no por cantidad.**
- Los abonos periódicos no tienen un total cerrado; las cuotas se emiten mes a mes. Si se divide por
  todas las cuotas emitidas, una cuota recién emitida y todavía no vencida contaría como deuda.
- Se usa importe y no cantidad para que punitorios, descuentos o cuotas de distinto monto pesen lo
  que valen. `TOTAL` es el mismo campo que ya usa el SP.
- Se consideró como alternativa la cantidad de cuotas vencidas impagas sobre las vencidas. Se
  descartó porque una cuota chica y una grande valdrían lo mismo.

**3. Una sola consulta agregada con `IIF` para las dos sumas.**
`SUM(CU.TOTAL)` y `SUM(IIF(CU.FECHA_PAGO IS NULL, CU.TOTAL, 0))` sobre el mismo `WHERE` (vencidas,
no anuladas): un solo recorrido de `CUOTAS_PERIODICAS` por fila, en estilo set-based.

**4. Tipos.**
- `PORCENTAJE_ADEUDADO INTEGER`, igual que los otros porcentajes del SP. Firebird redondea al asignar
  un `NUMERIC` a un `INTEGER`.
- `IMPORTE_ADEUDADO DECIMAL(18,3)`, el tipo de montos de `firebird-conventions`. Las columnas de
  monto existentes (`NUMERIC(12,3)`) no se migran.

**5. Fixes en el mismo `ALTER`.**
- Las dos consultas del bloque activo pasan a filtrar por `:COD_CONTRATO`, de modo que `CUOTAS` y
  `TOTAL_CUOTAS` = cantidad de cuotas no anuladas.
- La consulta de pagadas usa una variable propia (`CANT_PAGADAS`) para no pisar `TOTAL_CUOTAS`.
  `PORCENTAJE_PAGADO` mantiene su resultado actual: `CANT_PAGADAS * 100 / 3`. Se reescribe solo la
  variable, no el valor.
- `INTO ... :COD_VEND` en vez de `:COD_VENDEDOR`.
- `COALESCE` en `TOTAL_PAGADO`.

Se incluyen porque viven en las mismas líneas que hay que tocar, y separarlos obligaría a dos
`ALTER` seguidos del mismo SP.

**6. JS: cambio mínimo dentro de `plantillaCotizacionSS` y del `replaceAll`.**
- Los marcadores `[PORCENTAJE_PAGADO]` de la barra "Adeudado" (ancho, `aria-valuenow` y texto) se
  reemplazan por `[PORCENTAJE_ADEUDADO]`.
- Se agrega `[IMPORTE_ADEUDADO]` debajo de la barra.
- En `cargarVentas()`, `[PORCENTAJE_ADEUDADO]` se completa con un valor ya normalizado:
  `let porcentajeAdeudado = Math.max(0, Math.min(100, Number(resultados[idx].PORCENTAJE_ADEUDADO) || 0));`.
  Así el ancho y el texto nunca quedan fuera de 0-100 ni muestran `undefined`/`null`.
- La plantilla con crédito (`plantillaCotizacion`) sigue usando `[PORCENTAJE_PAGADO]` y no se toca.
- Siguiendo `jk3-javascript-conventions`: `let`, jQuery, marcadores `[X]`, y el bloque de barra
  reemplazado se comenta con la fecha en vez de borrarlo.

**7. Indicador de carga con el control "Pantalla de cargando" (tipo 38), agregado a pedido.**
- Se crea con `crear_control` (`tipoControl` 38, ID `LOADINGVENTAS`, raíz del formulario). Es una
  capa fija que cubre la pantalla, así que su posición en el árbol no importa. Se usa el mismo patrón
  que `crm_adjuntar_archivos`: `$("#LOADINGVENTAS").show()` / `.hide()`.
- El ID es propio y no `LOADING`, para no chocar con IDs reservados por controles borrados (ya pasó
  con `FECHA_DESDE`/`FECHA_HASTA` en este formulario).
- **La llamada pasa a asincrónica** (`WebserviceJKMT.Ejecutar(..., true)`). Con XHR sincrónico el
  navegador no repinta, así que el indicador nunca se vería. El `$("#contenedor-ventas").html(...)` se
  mueve adentro de los callbacks.
- **Respuestas fuera de orden:** `BUSCARVENTA` dispara una carga por tecla (con debounce de 300 ms) y
  `selVendedores` también dispara una. Con la llamada asincrónica, una respuesta vieja podría pisar
  una nueva. Se descarta con un contador global `nroCargaVentas`: cada carga guarda su número y sus
  callbacks solo pintan y ocultan el indicador si siguen siendo la última. Se eligió esto en vez de
  abortar la petición porque `WebserviceJKMT` no expone el XHR.
- Alternativas descartadas: `BSNotify(..., "wait")` (el desarrollador pidió el control de la
  plataforma) y un spinner inline en `#contenedor-ventas`.

**8. Sin vendedor no se consulta (bug previo, agregado a pedido).**
- Causa: el `.val()` de un SELECT AJAX vacío es `""`, y el parámetro `COD_VENDEDOR` del
  webservice es `Integer`. .NET no convierte `""` a entero.
- Se corta antes de la llamada en `cargarVentas()`, no en cada evento, porque son tres los
  disparadores. Se reusa `nroCargaVentas` (se incrementa) para invalidar una respuesta en curso.
- Se descartó omitir el parámetro y dejar que el SP reciba `NULL` (lo que pide la convención para
  nulos): sería una llamada inútil que devuelve vacío y mostraría "No tiene ventas cerradas", un
  mensaje engañoso cuando lo que falta es elegir el vendedor.

## Risks / Trade-offs

- **[Cambio de comportamiento, aceptado] El fix del `INTO :COD_VENDEDOR` amplía lo que ve un jefe de
  equipo.** La suposición original ("el cursor externo se evalúa una sola vez, sin efecto visible")
  resultó falsa: Firebird reevalúa `E.COD_JEFE_EQUIPO = :COD_VENDEDOR` en cada fila de la rama del
  equipo, así que al pisar el parámetro con el primer vendedor procesado el resto del equipo se perdía.
  Medido en DESARROLLO con el jefe 1073742399 (42 vendedores en 6 equipos): 64 ventas de 5 vendedores
  antes, 963 ventas de 34 vendedores después. El desarrollador aceptó el fix el 2026-10-08 porque es el
  comportamiento que declara el SP ("contratos propios y de vendedores de su equipo"). → Un vendedor
  sin equipo no cambia. El volumen para un jefe se puede acotar con el filtro de fechas existente
  (`crm_ventas/filtro-fechas-contratos-vendedor`). Avisar al cliente del cambio al entregar.
- **[Riesgo] Muchas cuotas por configuración → la consulta extra suma costo por fila.** → Reemplaza
  una de las dos consultas existentes en vez de sumar una tercera. Verificar con `get_indices` que
  `CUOTAS_PERIODICAS` tenga un índice que empiece por `COD_CONFIGURACION`.
- **[Trade-off] `CURRENT_DATE` del servidor define qué está vencido.** Una cuota que vence hoy cuenta
  como vencida. Es aceptable para una barra informativa.
- **[Trade-off] `PORCENTAJE_PAGADO` sigue con el divisor fijo en 3.** No se ve en esta plantilla
  después del change, pero sigue en la salida del SP.

## Migration Plan

1. Escribir el script en `db-scripts/crm_ventas/pendientes/`.
2. El desarrollador confirma y lo ejecuta (o lo ejecuta el agente tras la confirmación). El script se
   mueve a `aplicados/` con prefijo de fecha.
3. Editar `FORM_SCRIPTS`, correr `compilar_y_previsualizar` y verificar.

**Orden:** primero el SP, porque el JS nuevo lee columnas que el SP viejo no devuelve. En el orden
inverso, la barra mostraría `undefined`, aunque el `|| 0` del ancho evita una barra rota.

**Rollback:** re-aplicar `aplicados/20260907-agregar-filtro-fechas-contratos-vendedor.sql` y
revertir el `.js` del evento con git.
