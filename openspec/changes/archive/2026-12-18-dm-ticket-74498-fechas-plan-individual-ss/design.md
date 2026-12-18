## Context

Ver proposal.md (Why). Flujo actual del alta de un plan individual en el formulario `111161007`:

```
AgregarSolicitante() / editarServicio()        (JS general del formulario, CallWebService)
   └─ webservice PROC_SET_CONFIG_CLI_SERV_ADIC (111121370, fechas VarChar(15))
        └─ SP PROC_SET_CONFIG_CLI_SERV_ADIC    (fechas VARCHAR(15), UPDATE OR INSERT)
             └─ CONFIG_CLIENTE_SERV_ADIC_TEMP   (PK: COD_CLIENTE, COD_CONFIGURACION, ORDEN_DET_CFG, ORDEN)
[Guardar] PROC_GUARDAR_CUOPER_DE_TEMPO          copia TEMP → CONFIG_CLIENTE_SERV_ADIC sin completar nada
```

- El SP es idéntico en DESARROLLO y en plenitud-prod; las columnas de fecha de
  `CONFIG_CLIENTE_SERV_ADIC_TEMP` y `CONFIG_CUOTA_PER_CLI_TEMP` ya son `DATE`.
- El formulario no está montado en `JK3-ADA/Forms/`: se toma antes de editar.
- Precedente en el mismo formulario: `PROC_UPDATE_CONFIG_CUO_PER_CLI` tiene sus fechas como `Date`
  y el JS le pasa `moment(...).format("YYYY-MM-DD")`.

## Goals / Non-Goals

**Goals:**
- Que ningún plan individual agregado o editado desde el formulario quede sin `FECHA_ALTA` /
  `FECHA_HABILITACION`, aunque el llamador no las envíe.
- Que editar el importe no altere las fechas del plan.

**Non-Goals:**
- Corregir las filas históricas sin fecha (sin script de corrección, decisión del desarrollador).
- `editarServicio()` tampoco envía `COD_MOTIVO_SALIDA` ni `ORDEN_FILA_REMPLAZA`, que el
  `UPDATE OR INSERT` también pisa con NULL: comportamiento previo, fuera de este ticket.
- Renombrar los parámetros con prefijo `P_` (convención de SPs nuevos): cambiaría la firma del
  webservice sin beneficio para el ticket.
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR`: el SP no suma validaciones de negocio.

## Decisions

1. **Defaults en el SP, no solo en el JS** (opción A + B de la exploración). El JS es el único
   consumidor hoy, pero el SP es el que garantiza la regla para cualquier llamador y evita repetir
   en JS la distinción integrante nuevo/existente, que requiere consultar la tabla definitiva.
   Alternativa descartada: solo JS (`moment()` en `AgregarSolicitante()`): no sabe si el integrante
   ya estaba guardado sin otra llamada al servidor.
2. **Integrante existente = existe en `CONFIG_CUOTA_PER_CLIENTES`** con la misma
   `COD_CONFIGURACION`, `COD_CLIENTE` y `ORDEN`. Existente → `CURRENT_DATE` (evita el alta
   retroactiva de un plan contratado hoy); nuevo → `FECHA_INGRESO` de `CONFIG_CUOTA_PER_CLI_TEMP`
   (el plan nace con el integrante). Si esa `FECHA_INGRESO` fuera nula, `CURRENT_DATE`.
   Alternativas descartadas: siempre fecha del día; siempre `FECHA_INGRESO` (alta retroactiva para
   integrantes existentes, afecta reportes de ventas nuevas y cobertura).
3. **Conservar la fecha previa de la fila TEMP** antes de aplicar defaults: un `SELECT` por PK sobre
   `CONFIG_CLIENTE_SERV_ADIC_TEMP` antes del `UPDATE OR INSERT`, porque el `UPDATE OR INSERT` no puede
   leer la fila existente. `FECHA_HABILITACION` cae a la `FECHA_ALTA` resultante, como en todos los
   demás caminos que cargan planes (100 % de las filas con fecha en 2026 tienen habilitación = alta).
4. **Parámetros de fecha a `DATE` / `Date`**: tipo nativo para fecha sin hora (convención
   firebird/jk3-js). `FECHA_BAJA` y `FECHA_VENCIMIENTO_PLAN` sin default: una baja nula puede ser una
   reactivación intencional.
5. **JS**: `editarServicio()` envía las 4 fechas de la fila (`moment(valor).format("YYYY-MM-DD")`
   cuando hay valor; `undefined` cuando no, nunca `null` ni `""`). `AgregarSolicitante()` no envía
   fechas: se agrega un comentario que indica que las resuelve el SP; el código comentado existente
   no se borra (convención JS).
6. **Sin `WHEN ... DO`** ni transacción autónoma en el SP: los errores se propagan al webservice.
   Encabezado `Nombre / Descripción / Última modificación` con referencia al ticket.

## Risks / Trade-offs

- [Cambio de tipo de 4 parámetros (riesgo ALTO por la tabla de impacto)] → único consumidor es este
  formulario, que se adapta en el mismo change; ningún SP depende del procedure.
- [Un llamador que envíe `""` como fecha haría fallar la conversión a `DATE`] → el JS nunca envía
  `""`: usa `undefined`; verificado en las tasks.
- [El criterio "existente" depende de que el contrato esté guardado] → un integrante agregado y
  guardado en una edición anterior cuenta como existente: es el comportamiento buscado.
- [`COD_CLIENTE` de la fila TEMP distinto del de la definitiva (contratos con cliente plantilla, ver
  `PROC_INSERT_ADIC`)] → en ese caso el integrante se trata como nuevo y toma su `FECHA_INGRESO`;
  aceptable, es la misma fecha que ya muestra el formulario.

## Migration Plan

1. DESARROLLO: aplicar el script del SP (con su rollback extraído), cambiar los parámetros del
   webservice, editar el JS, compilar y probar.
2. Plenitud: desplegar SP + webservice + formulario en la misma ventana. Firebird convierte un
   texto `YYYY-MM-DD` a `DATE`, así que si una pieza llega antes no rompe el alta; aun así van
   juntas para que la edición deje de pisar la baja.
3. Rollback: `rollback/alter-proc-set-config-cli-serv-adic-fechas-rollback.sql` (firma y cuerpo
   actuales) + volver los 4 parámetros del webservice a `VarChar(15)` + versión previa del JS.
