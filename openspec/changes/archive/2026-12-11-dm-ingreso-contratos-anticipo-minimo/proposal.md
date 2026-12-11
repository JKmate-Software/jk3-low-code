**Tarea JKmate:** #7187 -- Validar anticipo mínimo en Ingreso de Contratos

## Why

En Ingreso de Contratos (`abm/ingreso_contratos`) el anticipo (`ENGANCHE_PESOS`) debe cargarse y no
se puede continuar con un valor menor al configurado. Hoy `PROC_CALC_FINANCIAMIENTO_IV` solo lo
valida contra el porcentaje de la condición de venta (`CONDICIONES_VENTAS.ANTICIPO`, cargado en 3 de
54 condiciones en DESARROLLO). El monto mínimo por plan o tarifa × condición (`MONTO_MIN_ANTICIPO`,
cargado en 69 de 145 filas de `PLANES_MODELOS_COND_VENTAS` y en 370 de 418 de
`LISTA_PRECIO_COND_VENTAS`) no se valida en ningún lado. Además, cuando el cálculo rechaza el
anticipo, el formulario no muestra el `MENSAJE_ERROR` y pisa precio, cuota y saldo con ceros: el
usuario se entera recién al hacer click en "Agregar producto".

## What Changes

- `PROC_CALC_FINANCIAMIENTO_IV` valida el anticipo contra un **mínimo efectivo**: el mayor entre el
  monto mínimo configurado × `CANTIDAD_CONTRATOS` (igual que el neto) y el porcentaje de la condición
  de venta que ya se valida hoy. El monto sale de `PLANES_MODELOS_COND_VENTAS` si el tipo de contrato
  es "Básico" y de `LISTA_PRECIO_COND_VENTAS` en los demás casos, con el mismo criterio que la
  precarga (`PROC_GET_CONDICIONES_VENTAS_IV`). Con un anticipo vacío o menor, devuelve
  `RESULTADO = 0`. Como `PROC_INS_CONTRATOS_ARTICULOS_IV` llama a este cálculo, "Agregar producto"
  (`BTN_ASIGNAR`) queda bloqueado.
- `PROC_CALC_FINANCIAMIENTO_IV` agrega la columna de salida `MONTO_MIN_ANTICIPO` con el mínimo
  efectivo, para que el formulario pueda restaurarlo.
- Al editar el anticipo (`ENGANCHE_PESOS`, evento BLUR), si el cálculo lo rechaza: se muestra el
  `MENSAJE_ERROR`, no se pisan los controles del financiamiento y el anticipo vuelve al mínimo
  efectivo, recalculando una sola vez.
- Al elegir la forma de pago (`FORMA_DE_PAGO`, onSelectItem): mismo manejo del rechazo.
- Al editar la cantidad de pagos (`NRO_DE_PAGOS`, evento BLUR): si el cálculo devuelve error, se
  muestra el aviso y **ya no** se aplican los valores devueltos.
- `ENGANCHE_PESOS` pasa de INPUT INT (24) a INPUT TEXT (1) con la clase `jk_Moneda` (regla CTRL-03),
  y su validación acepta hasta 2 decimales.
- La llamada a `PROC_CALC_FINANCIAMIENTO_IV`, hoy repetida en tres eventos, se centraliza en
  funciones de `FORM_SCRIPTS`.

## Capabilities

### New Capabilities
- `ingreso_contratos/anticipo-minimo-contrato`: validación del anticipo contra el mínimo efectivo
  configurado, aviso al usuario y restauración del mínimo en el formulario.

### Modified Capabilities
- `ingreso_contratos/recalculo-financiamiento-cuotas`: ante un error de negocio del SP al recotizar
  por `NRO_DE_PAGOS`, se muestra el aviso y no se aplican los valores devueltos (hoy se aplican).

## Impact

**Formulario afectado:** `JK3-ADA/Forms/100841368-ingreso_contratos/` (hoy no está tomado: está en
SOLICITUD APROBADA; hay que tomarlo antes de implementar).
- Control `ENGANCHE_PESOS` (1007062): tipo y `CLASE`.
- Eventos: `ENGANCHE_PESOS` BLUR (16), `FORMA_DE_PAGO` onSelectItem (24), `NRO_DE_PAGOS` BLUR (16) y
  `FORM_SCRIPTS` (funciones nuevas).

**Tools MCP:** `modificar_control` (tipo y clase de `ENGANCHE_PESOS`). Los eventos existentes se
editan en `eventos/`. Después, `compilar_y_previsualizar`.

**Base de datos:** `ALTER` de `PROC_CALC_FINANCIAMIENTO_IV`. Es lógica interna más una columna de
salida nueva; los parámetros de entrada no cambian. Script:
`db-scripts/ingreso_contratos/pendientes/proc-calc-financiamiento-iv-anticipo-minimo.sql`; respaldo
en `rollback/`. Sin cambios de esquema en tablas.

**Consumidores** (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`):
- `abm/ingreso_contratos`, eventos `ENGANCHE_PESOS_BLUR`, `FORMA_DE_PAGO_ONSELECTITEM` y
  `NRO_DE_PAGOS_BLUR`, vía el webservice `PROC_CALC_FINANCIAMIENTO_IV` (riesgo MEDIO: cambia la
  lógica y rechaza anticipos que hoy se aceptan; columna nueva de riesgo BAJO). Se adaptan en este
  mismo change.
- SP `PROC_INS_CONTRATOS_ARTICULOS_IV` (riesgo MEDIO: hereda el rechazo nuevo). Lee las columnas por
  nombre, así que la columna nueva no lo afecta. Solo lo usa `BTN_ASIGNAR` del mismo formulario.
- No hay otros formularios, SPs ni reportes que lo usen. No hay código Delphi configurado
  (`DELPHI_SRC_PATH`) para revisar.

**Dependencias:** sin webservices nuevos. El webservice `PROC_CALC_FINANCIAMIENTO_IV` usa
`SELECT *`, así que expone la columna nueva sin cambios.

**Comportamiento:** contratos con un anticipo menor al monto mínimo configurado, que hoy se aceptan,
pasan a rechazarse.

**Fuera de alcance:** recalcular el anticipo o el financiamiento cuando cambia `CANTIDAD_CONTRATOS`.
