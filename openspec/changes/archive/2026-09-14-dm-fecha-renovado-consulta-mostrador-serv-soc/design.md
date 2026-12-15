## Context

Ver `proposal.md` (Why) para la motivación. Puntos técnicos relevantes que no están ahí:

- `CONS_CERTIFICADO_EXT` ya resuelve `FECHA_ULTIMA_RENOVACION`/`FECHA_PROXIMA_RENOVACION` con un
  `SELECT ... INTO` directo contra `CONFIG_CUOTAS_PERIODICAS` (tabla maestra, un snapshot). El dato
  pedido en este change vive en otra tabla, `CONFIG_CUOTA_PER_RENOVA` (historial, una fila por
  renovación ejecutada, sin ID propio — PK compuesta `COD_CONFIGURACION, FECHA_RENOVACION,
  FECHA_PROXIMA_RENOVACION`), y no tiene garantía de una sola fila por `COD_CONFIGURACION`.
- `CONS_CERTIFICADO_EXT` ya devuelve `RESULTADO INTEGER` / `MENSAJE VARCHAR(9999)` — el contrato de
  retorno existente de este procedure puntual. No se toca ni se agrega nada de ese contrato: solo se
  suma una columna de datos más al `RETURNS`.

## Goals / Non-Goals

**Goals:**
- Traer `FECHA_HORA_REALIZO` de la fila más reciente de `CONFIG_CUOTA_PER_RENOVA` para el
  `COD_CONFIGURACION` consultado, en la misma llamada a `CONS_CERTIFICADO_EXT` que ya hace la ficha.
- No alterar ningún campo de salida existente de `CONS_CERTIFICADO_EXT` (solo agregar uno).

**Non-Goals:**
- No se toca el reporte `Cr_Ficha_Cliente` (otro consumidor de `CONS_CERTIFICADO_EXT`) — confirmado
  con el desarrollador que la columna nueva no le hace falta y que agregarla al final del `RETURNS`
  no le afecta.
- No se modifica `txtFechaUltimaRenovacion` ni la lógica que ya lo puebla desde
  `CONFIG_CUOTAS_PERIODICAS`.
- No se crea un procedure/webservice nuevo (alternativa evaluada y descartada, ver Decisiones).

## Decisions

### Extender `CONS_CERTIFICADO_EXT` en vez de crear un webservice dedicado
Se agrega una columna de salida nueva al `RETURNS` de `CONS_CERTIFICADO_EXT`, calculada con un
subselect ordenado por `FECHA_HORA_REALIZO DESC`:

```sql
(SELECT FIRST 1 R.FECHA_HORA_REALIZO
 FROM CONFIG_CUOTA_PER_RENOVA R
 WHERE R.COD_CONFIGURACION = :COD_CONFIGURACION
 ORDER BY R.FECHA_HORA_REALIZO DESC)
```

**Nombre de la columna nueva**: `FECHA_HORA_ULTIMA_RENOVACION` (28 caracteres, dentro del límite de
31 de Firebird 3; sigue el mismo patrón `FECHA_[HORA_]<CONCEPTO>` que las columnas vecinas del mismo
`RETURNS`, `FECHA_ULTIMA_RENOVACION`/`FECHA_PROXIMA_RENOVACION`, agregando `HORA` para distinguir que
es un `TIMESTAMP` de auditoría y no un `DATE` de negocio).

**Alternativa considerada — webservice/procedure nuevo y dedicado**: evita tocar un objeto
compartido, pero: (a) `JKMT_DONDE_SE_USA` solo encontró dos consumidores de `CONS_CERTIFICADO_EXT`,
uno de los cuales es este mismo change y el otro (`Cr_Ficha_Cliente`) no se ve afectado por agregar
una columna al final; (b) sumaría un round-trip de red más en cada carga de la ficha, cuando el dato
que falta encaja en el mismo patrón que ya usan los dos campos de fecha vecinos. Se descartó por ese
balance riesgo/costo: el riesgo de extender es BAJO (columna aditiva) y el beneficio de aislar no
compensa el round-trip extra.

### Formato de presentación: `DD/MM/YYYY HH:mm`
`FECHA_HORA_REALIZO` es `TIMESTAMP`, no `DATE` — a diferencia de `txtFechaUltimaRenovacion`
(`DD/MM/YYYY`), `txtFechaRenovado` conserva la hora con `moment(...).format('DD/MM/YYYY HH:mm')`,
mismo mecanismo (`moment()`) ya usado en toda la función `llenarcamposdet`, sin convención adicional
específica para `TIMESTAMP` más allá de incluir el bloque `HH:mm` en el formato.

### Manejo de "sin renovaciones registradas"
El subselect con `FIRST 1` devuelve `NULL` cuando no hay ninguna fila en `CONFIG_CUOTA_PER_RENOVA`
para ese `COD_CONFIGURACION` (configuración que nunca se renovó). El JS ya maneja ese caso: igual que
hoy pasa con `FECHA_ULTIMA_RENOVACION`/`FECHA_PROXIMA_RENOVACION` cuando vienen `NULL`, `moment(null)`
produce una fecha inválida — se sigue el mismo patrón ya presente en el archivo (no se introduce un
manejo de `NULL` distinto al que ya conviven los dos controles vecinos).

## Risks / Trade-offs

- **[Riesgo] `ALTER PROCEDURE` sobre un objeto compartido** → Mitigación: impacto ya relevado con
  `JKMT_DONDE_SE_USA` (dos consumidores, riesgo BAJO por ser cambio aditivo); el script queda en
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/` y no se aplica sin confirmación
  explícita del desarrollador.
- **[Riesgo] Subselect por fila (no por lote)** → Mitigación: `CONS_CERTIFICADO_EXT` ya resuelve un
  único `COD_CONFIGURACION` por llamada (no es una consulta masiva/listado), así que el costo del
  subselect adicional es marginal frente al resto del procedure.
- **[Trade-off] `JKMT_DONDE_SE_USA` es búsqueda de texto, no dependencia estructural garantizada** →
  Aceptado: es evidencia fuerte, no prueba absoluta: si aparece un tercer consumidor no detectado al
  aplicar el change, el cambio sigue siendo aditivo y de bajo riesgo para cualquier consumidor que
  ignore columnas nuevas.

## Migration Plan

1. Redactar el script `ALTER PROCEDURE CONS_CERTIFICADO_EXT` en
   `db-scripts/ConsultaMostradorServiciosSociales/pendientes/` y esperar confirmación explícita del
   desarrollador antes de aplicarlo (ver `db-scripts/README.md`).
2. Una vez aplicado el `ALTER PROCEDURE`, crear el control `txtFechaRenovado` (tools MCP) y editar
   `llenarcamposdet` en el JS de eventos.
3. `compilar_y_previsualizar` y verificación fresca de `form.json`/`form.html` (protocolo obligatorio
   del formulario).
4. Rollback: si algo falla, el `ALTER PROCEDURE` es reversible con otro `ALTER PROCEDURE` que quite
   la columna agregada (no hay backfill de datos, no hay pérdida de información existente); el
   control nuevo se elimina con `eliminar_control` si hace falta revertir el lado formulario.
