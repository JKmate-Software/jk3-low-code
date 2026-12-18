# Design

## Context

- `cargarDatos()` (`FORM_SCRIPTS`) carga el servicio con `Get_Serv_Sep_Fecha`, que ya devuelve
  `FECHA_HORA_FINALIZO` (`SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV`).
- `CONSULTA_SERV_SEPELIOS_JK3` calcula "Terminada" con esa misma fecha (y sin anulación).
- `PROC_FINALIZAR_SERVICIO` graba usuario y fecha; `PROC_REVERT_FINALIZ_SERV_SEP` solo borra el usuario.
- DESARROLLO (2026-12-16): 4356 servicios con fecha; 379 tienen fecha sin usuario, y solo 2 de ellos
  tienen una reversión como último movimiento.

## Goals / Non-Goals

**Goals:** que el bloqueo coincida con el "Terminada" de la grilla y que revertir lo levante.

**Non-Goals:**
- Validar el estado dentro de `UPD_DATOS_GENERALES_SERV_SEP` y los SPs de entidades: el bloqueo es del
  formulario.
- Bloquear los demás pasos de la configuración del servicio (Retiro, Destino Final, etc.).
- Cambiar el comportamiento de los servicios anulados.

## Decisions

- **Criterio: `FECHA_HORA_FINALIZO` con valor** (decidido por el desarrollador). Alternativa descartada:
  `USUARIO_FINALIZO`, que dejaría editables servicios que la grilla muestra "Terminada".
- **Corregir `PROC_REVERT_FINALIZ_SERV_SEP`** en vez de distinguir los revertidos en el formulario: el
  dato inconsistente nace ahí y afecta también a la grilla.
- **Aplicar el bloqueo dentro del callback de `cargarDatos()`**, después de los `selectItem`: recién ahí
  se conoce el estado. En `FORM_ONLOAD` todavía no está disponible.
- **`JKSelectInstances[...].disabled()`** para los tres SELECT AJAX: es la API que bloquea los botones de
  abrir y limpiar y conserva el valor. No se llama a `enabled()`, porque borra el valor cargado.
- **`obsservsep` con `readonly`**, no `disabled`, para poder leer y copiar textos largos.
- **Doble barrera**: además de la UI, las funciones que graban verifican el estado y avisan con
  `BSAlert`.

## Risks / Trade-offs

- [El SP cambia para todas las instalaciones] → misma firma, un solo formulario consumidor y respaldo en
  `rollback/`.
- [Al revertir se pierde la fecha de la finalización anterior en `SERVICIO_SEPELIO`] → queda en
  `SERVICIO_SEP_HIST_FINAL`.
- [Servicios revertidos antes del cambio conservan la fecha y quedarían bloqueados] → volver a revertir
  limpia la fecha, si la pantalla lo permite. No se incluye corrección masiva de datos.
- [Si otro usuario termina el servicio con el formulario ya abierto, se puede grabar hasta recargar] →
  aceptado.
