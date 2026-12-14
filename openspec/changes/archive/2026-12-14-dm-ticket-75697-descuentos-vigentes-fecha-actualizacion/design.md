## Context

Motivo y alcance: ver `proposal.md`. Hay tres cálculos del descuento de una solicitud y solo uno
respeta la vigencia de `DESCUENTOS_FIJOS_CUOTAS_PERIOD`:

```
DESCUENTOS_FIJOS_CUOTAS_PERIOD (DESDE_FECHA / HASTA_FECHA)
 ├─ ActualizarRegistroSolicitud (FORM_SCRIPTS) → suma toda GRID_CUOTAS          ✘ (pantalla)
 ├─ PROC_RENOVAR_CONFIG_USU → IMPORTE_DESCUENTO en CONFIG_CUOTA_PER_RENOVA      ✘ (auditoría)
 └─ PROC_GENERAR_GASTO_DESCUENTO_CP(FECHA_CUOTA BETWEEN DESDE AND HASTA)        ✔ (cuotas)
      ↑ lo llama ACTUALIZAR_PRECIOS_SERV_SOC con FECHA_ACT = fecha_actualizacion
```

`fecha_actualizacion` (control 111748707) se inicializa en `CargarDatosSistemaActual` con el
primer día del mes (`DD/MM/YYYY`) y hoy solo se lee en `GenerarCertificado`. Las fechas de
`GRID_CUOTAS` llegan ISO desde el webservice (`PROC_GET_DESC_FIJOS_CUOPER`) o `YYYY-MM-DD` desde
los inputs `DESDE_FECHA`/`HASTA_FECHA` al agregar una fila con "Guardar" (`getDtsDescuento`).

## Goals / Non-Goals

**Goals:** que la pantalla y `IMPORTE_DESCUENTO` usen el mismo criterio por fecha que las cuotas.

**Non-Goals:** cambiar el criterio de las cuotas, recalcular filas históricas, retrofit del contrato
`RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU` (no-goal de toda la cadena de changes de
este SP).

## Decisions

1. **Fecha de referencia en pantalla: `fecha_actualizacion`.** Es la fecha "a partir de" del
   usuario y la misma que `GenerarCertificado` pasa a `ACTUALIZAR_PRECIOS_SERV_SOC`, así que la
   pantalla anticipa lo que se va a grabar. Alternativas descartadas: hoy (al renovar por adelantado
   mostraría el período que termina) y `FECHA_PROXIMA_RENOVACION` (no es la fecha que eligió el
   usuario).
2. **Comparación en JS con `moment` por día:** `fecha_actualizacion` se parsea con
   `moment(val, "DD/MM/YYYY")`; `DESDE_FECHA`/`HASTA_FECHA` con `moment(valor)`, que acepta ISO y
   `YYYY-MM-DD`. Se compara con `isBetween(desde, hasta, "day", "[]")`, inclusivo y sin hora, igual
   que el `BETWEEN` sobre `DATE` del SP. Sin fecha en la fila, o con un valor que no es una fecha
   válida, la fila no suma. Si `fecha_actualizacion` está vacía o no es una fecha válida, no se suma
   ningún descuento, igual que con una fecha fuera de todos los rangos. No se agrega una validación
   nueva: el control siempre arranca con valor.
   El filtro va en una función propia del `SCRIPT` (`descuentoVigenteEnFecha(fila, fecha)`), llamada
   desde el loop de `ActualizarRegistroSolicitud`. El resto de la función no cambia y no se borra
   código.
3. **Fecha de referencia en el SP: `FECHA_ULTIMA_RENOV_AUX`**, el inicio del período renovado ya
   calculado por el loop. El SP no recibe `fecha_actualizacion`, y agregar un parámetro sería riesgo
   ALTO para `PROC_GRABAR_ACTPREMAS_SS`. Por eso el filtro se arma con lo que ya tiene. Es la misma
   forma de filtro (`BETWEEN DESDE_FECHA AND HASTA_FECHA`) que `PROC_GENERAR_GASTO_DESCUENTO_CP`.
4. **Semántica de `IMPORTE_DESCUENTO`: suma de descuentos (lo que hace el SP vivo).** La spec
   principal quedó describiendo "neto menos descuento" (change `dm-invertir-formula-importe-descuento`),
   pero el SP en DESARROLLO y en `plenitud-test` guarda la suma. Se toma el SP vivo como verdad y el
   delta corrige la spec; cambiar la fórmula queda fuera de este ticket.

## Risks / Trade-offs

- [El `IMPORTE` que usa el SP es el previo al reprecio, porque `ACTUALIZAR_PRECIOS_SERV_SOC` corre
  después en `GenerarCertificado`] → Ya pasa hoy. El change no lo empeora y solo corrige qué filas
  suman.
- [`FECHA_ULTIMA_RENOV_AUX` puede diferir de `fecha_actualizacion`: en la captura, 29/01/2027 contra
  01/01/2027] → Para descuentos anuales por año calendario dan el mismo resultado. Una diferencia en
  el borde solo afecta la auditoría, no lo que se cobra.
- [Fechas de la grilla en un formato que `moment` no reconoce] → La fila no suma. En la prueba con el
  caso del ticket se verifica una fila de la base (ISO) y una recién cargada (`YYYY-MM-DD`).
- [En Plenitud, la renovación masiva también pasa a guardar el valor filtrado] → Es el comportamiento
  buscado. No lee el valor, así que no cambia su flujo.

## Migration Plan

1. Rollback del SP extraído de DESARROLLO a `rollback/` antes de aplicar.
2. Aplicar el script en DESARROLLO (con `jkmate-apply` y el ok del desarrollador).
3. Tomar el formulario 111161007, editar `FORM_SCRIPTS`, compilar y probar.
4. Plenitud: subir el SP (migración) y el formulario. Son independientes; el orden no importa.
   Rollback: recompilar el SP desde `rollback/` y revertir el evento a su versión anterior.
