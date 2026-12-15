## 1. Base de datos — PROC_GET_SALIDAS_FUN_DIA_INST

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST` actualizado en `db-scripts/salidasFunerariaInstalacion/pendientes/<nombre>.sql` (no ejecutar directo) con estos cambios sobre la rama coordinada del `UNION ALL`:
  - `TIPO_SALIDA = 'Instalación'` (en vez de `'Cierre'`), incluyendo el `ORDER BY` que hoy prioriza `'Cierre'`.
  - `HORA_SALIDA` calculado desde `S.FECHA_HORA_RETIRO_INSTAL` (en vez de `S.FECHA_HORA_SALIDA_SALA`).
  - Filtro de fecha de esa rama sobre `CAST(S.FECHA_HORA_RETIRO_INSTAL AS DATE) = COALESCE(:PFECHA, CURRENT_DATE)` (en vez de `FECHA_HORA_SALIDA_SALA`).
  - Filtro de la subconsulta de `VEHICULO_EMPLEADO`: `SSO.OPERACION = 'Traslado Instalacion'` (en vez de `'Traslado Destino Final'`).
  - Sin cambios en la firma (`PFECHA` de entrada, columnas de retorno) ni en la rama "Sin coordinación" ni en la resolución de `DESTINO`.

## 2. Evento FORM_SCRIPTS — wording "instalaciones"

- [x] 2.1 Editar `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/eventos/1125813954-FORM_SCRIPTS.js`, función `sfPintarFecha` (línea ~33, elemento `#sfTitulo`): "Salidas de hoy" → "Instalaciones de hoy", "Salidas del día" → "Instalaciones del día".
- [x] 2.2 En la misma función `sfPintarFilas` (línea ~99, placeholder de listado vacío): "Sin salidas programadas para hoy" → "Sin instalaciones programadas para hoy", "Sin salidas programadas para este día" → "Sin instalaciones programadas para este día".
- [x] 2.3 En `sfPintarFilas`, contador `#sfConteo` sin filas (línea ~101): "0 salidas programadas" → "0 instalaciones programadas".
- [x] 2.4 En `sfPintarFilas`, contador `#sfConteo` con filas (línea ~119): "1 salida programada" → "1 instalación programada"; "N salidas programadas" → "N instalaciones programadas".
- [x] 2.4b (fuera de alcance original, confirmado con el desarrollador) `sfActualizarResaltados` (línea ~50): comparación `tipoSalida !== "Cierre"` → `tipoSalida !== "Instalación"`, para que el resaltado de fila próxima a salir siga funcionando tras el cambio de `TIPO_SALIDA`.
- [x] 2.5 Correr `compilar_y_previsualizar` y verificar en frío (releer `form.json`/`form.html` buscando el ID del evento `FORM_SCRIPTS`, no confiar en el estado previo) que el JS actualizado quedó publicado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/salidas_funeraria_instalacion.spec.js` para cubrir: título "Instalaciones de hoy"/"Instalaciones del día" al navegar de día, placeholder "Sin instalaciones programadas para hoy/este día" cuando no hay filas, contador "0/1/N instalaciones programadas", y badge/`TIPO_SALIDA` "Instalación" (no "Cierre") en filas coordinadas.
- [x] 3.2 No aplica: el spec mockea la respuesta ya computada del webservice (`HORA_SALIDA`/`TIPO_SALIDA`), no usa `FECHA_HORA_SALIDA_SALA` ni ninguna columna cruda de `SERVICIO_SEPELIO` en su dataset de prueba (confirmado con grep sobre `playwright/`).

## 4. Verificación manual

- [x] 4.1 Tras aplicar el script de BD (tarea 1.1) en la instancia de pruebas, confirmar con el desarrollador que un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` asignada aparece en el listado con la hora y el orden correctos y `TIPO_SALIDA = 'Instalación'` — captura de pantalla o descripción explícita de lo visto. Verificado navegando `abm/salidasFunerariaInstalacion` (vía Claude in Chrome, a pedido del desarrollador que no contaba con instalaciones programadas para probar a mano) al 18/03/2026 (`COD_SERVICIO_SEPELIO 60633`): título "INSTALACIONES DEL DÍA", fila HORA 15:00, extinto "NOLASCO DEMO FUNERARIA", badge/TIPO_SALIDA "Instalación", contador "1 instalación programada" — coincide con el resultado de `PROC_GET_SALIDAS_FUN_DIA_INST('2026-03-18')` consultado directo.
