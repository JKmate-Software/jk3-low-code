## Context

Motivación: ver proposal.md, "Why". Estado actual relevante:

- El circuito del anticipo en `100841368-ingreso_contratos`:
  - `FORMA_DE_PAGO` (SELECTDATASET 17, onSelectItem) llama a `PROC_GET_CONDICIONES_VENTAS_IV`. Ese
    webservice filtra por `@COD_CONDICION_VENTA`, y el SP ya devuelve `MONTO_MIN_ANTICIPO` (el dev lo
    alineó con el cliente el 2026-12-11). El evento precarga `ENGANCHE_PESOS` con ese valor y después
    llama a `PROC_CALC_FINANCIAMIENTO_IV`.
  - `ENGANCHE_PESOS` (INPUT INT 24, clase `deshab`) y `NRO_DE_PAGOS` tienen evento BLUR (16), y cada
    uno trae su propia copia de la llamada a `PROC_CALC_FINANCIAMIENTO_IV`.
  - `BTN_ASIGNAR` llama a `PROC_INS_CONTRATOS_ARTICULOS_IV`, que llama al cálculo y corta si da
    `RESULTADO = 0`.
- `PROC_CALC_FINANCIAMIENTO_IV` (DDL actual extraído por `extract_ddl` el 2026-12-11):
  - recibe `ANTICIPO NUMERIC(18,4)` y devuelve `MENSAJE_ERROR VARCHAR(100)`;
  - calcula `NETO = (PRECIO_LISTA + PRECIO_PAQUETE) * CANTIDAD_CONTRATOS` y
    `ANTICIPO_CALC = ROUND(NETO * PORC_ANTICIPO / 100, 2)`;
  - rechaza con `ANTICIPO < ANTICIPO_CALC` y con `ANTICIPO > NETO`.
- Consumidores del SP: solo este formulario y `PROC_INS_CONTRATOS_ARTICULOS_IV`, que lee columnas
  por nombre (ver proposal.md, "Impact").

## Goals / Non-Goals

**Goals:**
- Que la regla de negocio viva en el SP (BD-01), así ni el JS ni un webservice la pueden saltear.
- Que el formulario nunca pise el financiamiento con ceros ante un rechazo.

**Non-Goals:**
- No se tocan `PROC_INS_CONTRATOS_ARTICULOS_IV` ni `PROC_GUARDAR_CONTRATO_IV`: el primero hereda la
  validación, y el segundo trabaja sobre productos ya validados al agregarlos.
- No se cambia el texto del mensaje del porcentaje ni la validación "mayor al importe".
- No se marca `ENGANCHE_PESOS` como `REQUERIDO`: un anticipo vacío cuenta como 0 y lo rechaza el
  mínimo; si no hay mínimo configurado, 0 es un anticipo válido.

## Decisions

### D1. Validar en `PROC_CALC_FINANCIAMIENTO_IV`, no en `PROC_INS_CONTRATOS_ARTICULOS_IV`
El cálculo es el único punto por el que pasan los tres eventos y "Agregar producto". Validar solo en
el INS dejaba el aviso para el final. Como `JKMT_DONDE_SE_USA` confirma que no hay consumidores
ajenos, tocar el SP compartido no tiene impacto fuera del formulario.
*Alternativa descartada:* validar solo en el JS con el mínimo precargado. Se puede saltear y duplica
la regla (BD-01).

### D2. Mínimo efectivo = el mayor entre el monto × cantidad y el porcentaje
Decisión del desarrollador: se mantiene el %. Se hace una sola comparación contra el mayor, y el
mensaje se elige según cuál de los dos manda. La tabla del monto sigue el mismo criterio que
`PROC_GET_CONDICIONES_VENTAS_IV` (Básico → `PLANES_MODELOS_COND_VENTAS`; si no →
`LISTA_PRECIO_COND_VENTAS`), para que la precarga y la validación usen la misma fuente. Se lee con
`SELECT` directo sobre la tabla, igual que el SP ya hace con `PLANES_MODELOS_COND_VENTAS.PRECIO`.

Fragmento a insertar después de calcular `ANTICIPO_CALC`, **antes** de las dos validaciones del
anticipo, para que `MONTO_MIN_ANTICIPO` salga también cuando el rechazo es por "mayor al importe":

```sql
MONTO_MIN_CONF = 0;
IF (:ES_BASICO = 1) THEN
  SELECT COALESCE(PM.MONTO_MIN_ANTICIPO, 0) FROM PLANES_MODELOS_COND_VENTAS PM
  WHERE PM.COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO
    AND PM.COD_CONDICION_VENTA = :COD_CONDICION_VENTA
  INTO :MONTO_MIN_CONF;
ELSE
  SELECT COALESCE(LC.MONTO_MIN_ANTICIPO, 0) FROM LISTA_PRECIO_COND_VENTAS LC
  WHERE LC.COD_LISTA_PRECIO = :COD_LISTA_PRECIO
    AND LC.COD_CONDICION_VENTA = :COD_CONDICION_VENTA
  INTO :MONTO_MIN_CONF;
MONTO_MIN_CONF = ROUND(COALESCE(:MONTO_MIN_CONF, 0) * :CANTIDAD_CONTRATOS, 2);
MONTO_MIN_ANTICIPO = MAXVALUE(:MONTO_MIN_CONF, COALESCE(:ANTICIPO_CALC, 0));

IF (:ANTICIPO < :MONTO_MIN_ANTICIPO) THEN
BEGIN
  IF (:MONTO_MIN_CONF > COALESCE(:ANTICIPO_CALC, 0)) THEN
    MENSAJE_ERROR = 'El anticipo no puede ser menor a ' || CAST(:MONTO_MIN_ANTICIPO AS NUMERIC(18,2));
  ELSE
    MENSAJE_ERROR = 'El anticipo es menor al configurado en la condición de venta';
  SUSPEND;
  EXIT;
END
```

Este bloque reemplaza el `IF (:ANTICIPO < :ANTICIPO_CALC)` actual. El caso del porcentaje queda
cubierto por el `MAXVALUE`.

`COALESCE(:ANTICIPO_CALC, 0)` cierra un hueco de hoy: con `PORC_ANTICIPO` nulo, `ANTICIPO_CALC` da
nulo y la comparación no rechazaba nunca.
- Variable nueva `MONTO_MIN_CONF NUMERIC(18,4)`.
- Columna de salida nueva `MONTO_MIN_ANTICIPO NUMERIC(18,4)`, al final de `RETURNS` (mismo tipo que
  `ANTICIPO`).
- Sin `WHEN ANY` (convención de la casa).
- Se agrega el encabezado de comentario Nombre / Descripción / Última modificación (convención Firebird).

### D3. Funciones compartidas en `FORM_SCRIPTS` para el cálculo
Los eventos solo llaman funciones (convención JS). En `FORM_SCRIPTS` se agrega:
- `parametrosFinanciamiento(cantCuotas, anticipo)`: arma un objeto **nuevo** en cada llamada
  (EVT-02) con los mismos parámetros que hoy (fecha en `YYYY-MM-DD`, EVT-03). Cada evento conserva su
  semántica actual de `CANT_CUOTAS_ING`: `ENGANCHE_PESOS` y `NRO_DE_PAGOS` envían `|| 0` y
  `FORMA_DE_PAGO` envía `|| undefined`.
- `aplicarFinanciamiento(fila)`: vuelca a los controles, como hoy.
- `recotizarFinanciamiento(parametros, alRechazar)`: llama a `PROC_CALC_FINANCIAMIENTO_IV`.
  - Si la respuesta está vacía o trae `RESULTADO = 0`: muestra `BSAlert(MENSAJE_ERROR)`, no aplica
    los valores y llama a `alRechazar(fila)` si se pasó.
  - Si no, llama a `aplicarFinanciamiento`.
  - El error de transporte va con `BSAlert`, no con `alert`.
- `recotizarAnticipo(anticipo, esReintento)`: llama a `recotizarFinanciamiento`.
  - Si se rechaza, no es reintento y la fila trae `MONTO_MIN_ANTICIPO` no nulo: pone ese valor en
    `ENGANCHE_PESOS` y se llama a sí misma con `esReintento = true`.
  - El flag `esReintento` es la guarda anti-loop: como mucho se hace un segundo cálculo.
  - `.val()` no dispara el BLUR, así que el recálculo se invoca de forma explícita y no con
    `.trigger`.

*Alternativa descartada:* corregir cada uno de los tres bloques duplicados en su lugar. Habría que
mantener seis copias de la misma lógica de rechazo.

### D4. `ENGANCHE_PESOS` pasa a INPUT TEXT (1) con `jk_Moneda`
Aplica CTRL-03 y CTRL-02, y habilita los decimales.
- Se hace con `modificar_control` (`COD_TIPO_CONTROL: 1`, `CLASE: "deshab jk_Moneda"`): se conserva
  `deshab`, que usan `FORM_ONLOAD` y los botones de nuevo, buscar contrato y buscar propuesta.
- El evento BLUR (16) es válido para el tipo 1 según `relaciones_controles` de `esquema-eventos.json`,
  y queda asociado al mismo `COD_PROCESO_SISTEMA_CONTROL`.
- Con `jk_Moneda`, `.val()` devuelve el número sin formato (EVT-01).
- La validación del JS pasa de `/^\d+$/` a `/^\d+(\.\d{1,2})?$/`.

### D5. El código reemplazado se comenta, no se borra
Convención JS. Los bloques viejos de los tres eventos quedan comentados con la fecha y el nombre del
change, sin firmas personales.

## Risks / Trade-offs

- [Contratos en curso con un anticipo menor al mínimo, cargados antes del cambio] → Al volver a
  "Agregar producto" los va a rechazar. Es el comportamiento pedido; se avisa en el mensaje al
  cliente.
- [Mínimo configurado mayor que el neto, por un error de configuración] → El anticipo nunca puede
  cumplir las dos reglas: el reintento con el mínimo da "mayor al importe" y el usuario ve el aviso.
  Se acepta: es un problema de datos, visible en el mensaje.
- [`modificar_control` no permite cambiar `COD_TIPO_CONTROL`] → Plan B: crear un INPUT TEXT nuevo con
  el mismo `ID` y posición, recrear su BLUR con `crear_evento_control` y eliminar el viejo. Pedir ok al
  desarrollador antes, porque cambia el `COD_PROCESO_SISTEMA_CONTROL`.
- [El webservice `PROC_GET_CONDICIONES_VENTAS_IV` o la precarga de otros clientes no traen
  `MONTO_MIN_ANTICIPO`] → La precarga queda vacía, pero el SP igual valida y restaura el mínimo
  efectivo después del rechazo.
- [Dos avisos seguidos si se carga un anticipo no numérico con mínimo mayor a 0 ("valor válido" y
  después el del mínimo)] → Se acepta: es poco frecuente y los dos mensajes son correctos.

## Migration Plan

1. Antes de modificar nada, extraer el rollback de `PROC_CALC_FINANCIAMIENTO_IV`.
2. Aplicar el ALTER, con confirmación del desarrollador (`jkmate-apply`).
3. Cambiar el control y los eventos, y después `compilar_y_previsualizar`.
4. Despliegue al cliente: el SP y el formulario van juntos. Con el SP sin el formulario, el rechazo
   ya bloquea en "Agregar producto", pero el BLUR sigue pisando los campos. Con el formulario sin el
   SP, no hay `MONTO_MIN_ANTICIPO` y el mínimo no se valida.

Rollback: aplicar `rollback/proc-calc-financiamiento-iv-anticipo-minimo-rollback.sql` y volver a
las versiones anteriores de los eventos (quedan comentadas en el código, y como versiones anteriores
en `PROCESOS_SIS_CONTROL_EVENTOS`).
