## Context

`PROC_INSERT_CONFIG_MANT` en DESARROLLO ya es la versión del change
`ap-alta-cuotas-periodicas-mant-flujo-completo` (encabezado del SP: "Ultima modificacion:
2026-09-21"). Tiene 11 parámetros de entrada, las salidas `COD_CONFIGURACION` / `RESULTADO` /
`MENSAJE_ERROR` y las validaciones V1 a V14, todas antes de `GEN_ID` y de cualquier INSERT. El
webservice 111741576 ya pasa los 11 parámetros, y `BTN_GENERAR_CLICK` ya muestra `MENSAJE_ERROR`
cuando `RESULTADO <> 1`.

El fragmento que cambia es la V11 actual:

```sql
ZONA_COBRANZA_A_USAR = COALESCE(:COD_ZONA_COBRANZA_X_DEFECTO, 10);
IF ((:COD_MEDIO_COBRO IS NULL) AND
    (NOT EXISTS (SELECT 1 FROM ZONA_COBRANZA Z WHERE Z.COD_ZONA_COBRANZA = :ZONA_COBRANZA_A_USAR))) THEN
  ... MENSAJE_ERROR = '... (se intentaria usar la zona ' || :ZONA_COBRANZA_A_USAR || ', que no existe) ...'
...
SELECT * FROM PROC_INSERT_MEDIOS_COBROS_API (:COD_CLIENTE, :ZONA_COBRANZA_A_USAR, '') INTO :COD_MEDIO_COBRO;
```

## Goals / Non-Goals

**Goals:**
- Que V11 valide la configuración de la categoría (zona por defecto NULL) en vez de la existencia
  de un valor de reemplazo.
- Tocar solo V11 y la llamada a `PROC_INSERT_MEDIOS_COBROS_API`. El resto del SP queda idéntico a la
  versión de Honduras.

**Non-Goals:**
- Cambiar la firma del SP, el webservice o el JS del formulario.
- Revisar otras validaciones (V1 a V10, V12 a V14) o la lógica de cuotas y precompiladores.

## Decisions

**1. Rechazar el alta con `RESULTADO = 0` en vez de usar una zona de reemplazo.**
El SP lo invoca directamente el webservice, así que corresponde el contrato
`RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`, y V11 ya lo usa. Alternativas descartadas:
- Una zona de reemplazo configurable (parámetro o tabla): es otro "10" disfrazado y hay que
  mantenerla en cada instancia.
- Reusar un medio de cobro existente del cliente: cambia la semántica y puede elegir un medio
  incorrecto.
- Una `EXCEPTION`: la convención reserva las excepciones para SPs invocados por otros SPs, no para
  los que llama la app.

**2. Controlar `IS NULL`, sin `EXISTS` contra `ZONA_COBRANZA`.**
`FK_CAT_CUOTAS_PERIODICAS12` (`CAT_CUOTAS_PERIODICAS.COD_ZONA_COBRANZA_X_DEFECTO` →
`ZONA_COBRANZA`) garantiza que una zona informada existe. El `EXISTS` sería redundante y, además,
la inserción en `MEDIOS_COBROS` también está protegida por `FK_MEDIOS_COBROS2`. Queda:

```sql
IF ((:COD_MEDIO_COBRO IS NULL) AND (:COD_ZONA_COBRANZA_X_DEFECTO IS NULL)) THEN
BEGIN
  MENSAJE_ERROR = 'No se indico un medio de cobro y la categoria ' || :COD_CAT_EFECTIVA ||
                  ' no tiene configurada una zona de cobranza por defecto. Seleccione o cree un ' ||
                  'medio de cobro para el cliente.';
  SUSPEND;
  EXIT;
END
...
SELECT * FROM PROC_INSERT_MEDIOS_COBROS_API (:COD_CLIENTE, :COD_ZONA_COBRANZA_X_DEFECTO, '') INTO :COD_MEDIO_COBRO;
```

Se elimina el `DECLARE VARIABLE ZONA_COBRANZA_A_USAR`. `RESULTADO` ya vale 0 y `COD_CONFIGURACION`
ya vale NULL desde el inicio del SP, así que no hace falta volver a asignarlos.

**3. El script parte del DDL vigente en la base, no de una copia.**
El `CREATE OR ALTER` se arma con `extract_ddl` sobre la versión desplegada al momento de implementar,
con solo el diff de la Decisión 2. Así se evita pisar ajustes posteriores del change
`flujo-completo`.

## Risks / Trade-offs

- [Un redespliegue del script de `flujo-completo` pisa este cambio] → Coordinar con APELAEZ para que
  incorpore el diff a su script, o para que 6063 se aplique siempre después. Dejar el aviso en la
  tarea 6063.
- [Diferencias entre instancias: los datos de la tarea son de Honduras y el MCP está en
  DESARROLLO] → Antes de aplicar en Honduras, verificar con `extract_ddl` que el SP de esa instancia
  sea la misma versión `flujo-completo` y que exista `FK_CAT_CUOTAS_PERIODICAS12`. Si la FK no
  existe, mantener el `EXISTS` como validación adicional.
- [Camino no alcanzable desde el formulario actual: el JS bloquea el envío sin medio de cobro] →
  La validación se prueba invocando el SP directamente, no desde la UI. El SP escribe datos en los
  caminos exitosos, así que esas pruebas las corre el desarrollador en una transacción que después
  revierte (ver tasks.md), nunca el agente con `query_database`.

- [Limitación conocida, fuera de alcance: sin medio de cobro y con un cliente sin `COD_DOMICILIO`,
  `PROC_INSERT_MEDIOS_COBROS_API` corta con un error crudo de NOT NULL en
  `MEDIOS_COBROS_DOMICILIOS.COD_DOMICILIO`, en vez de devolver `RESULTADO = 0`. Ya pasaba antes de
  este cambio y apareció en la prueba 4.2 con el cliente 425211] → Queda anotado para APELAEZ en la
  tarea 6063 (23/09/2026), para una validación en el change `flujo-completo`. No se amplía 6063.

## Migration Plan

1. Escribir el script en `db-scripts/alta_cuotas_periodicas_mant/pendientes/`.
2. Con confirmación del desarrollador, aplicarlo en DESARROLLO, verificar y mover el script a
   `aplicados/`.
3. Aplicar en Honduras con el mismo script, después de verificar que la versión base coincide.

Rollback: volver a aplicar el DDL anterior (la versión `flujo-completo` sin este diff), que queda
guardado como referencia junto al script.
