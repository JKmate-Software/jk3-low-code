## 1. Implementación en `visorHistorial()`

- [x] 1.1 Editar `visorHistorial()` en
      `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` (líneas ~2306-2366)
      para generar, por cada registro de `GET_HORARIOS_ASIGNACION`, un card individual dentro de
      `#contenedor-historial` (reemplazando el bloque separado por `border-bottom`). Verificar
      inspeccionando el HTML generado (vía DevTools) que cada registro produce un `<div>` de card
      independiente.
- [x] 1.2 Calcular el color del borde izquierdo del card reutilizando
      `getEstiloEstado()`/`ESTILOS_ESTADO` de `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`
      para `ESTADO_ASIGNACION`, forzando gris `#888888` cuando el estado sea `POR INICIAR` o
      `ARCHIVADO` (casos que caen en `_default`). Verificar comparando el color aplicado contra
      la tabla de la tarea #6501 para cada estado disponible.
- [x] 1.3 Armar el layout de 2 columnas separadas por línea vertical: columna izquierda con
      ícono de calendario + fecha en negrita + hora en `text-muted small`; columna derecha con
      las 3 filas (tipo + badge de estado / usuario + avance `PORCENTAJE_INI% -> PORCENTAJE_FIN%`
      / ícono de inicio (verde) + `NOTA` y/o ícono de cierre (rojo) + `NOTA_FIN`, sin badges para
      no sobrecargar el card). Verificar que la fila 3 no se renderiza (ni vacía ni con contenido
      suelto) cuando `NOTA` y `NOTA_FIN` están ambos vacíos.
- [x] 1.4 Agregar el badge de horas en la esquina superior derecha del card: clase `badge-verde`
      con ícono de reloj y `HORAS_TRABAJADAS`, usando solo la clase `badge` (sin color) cuando el
      valor sea exactamente `"0:00"`. Verificar ambos casos con datos reales.
- [x] 1.5 Compilar y previsualizar: correr `compilar_y_previsualizar` sobre el formulario
      `170421183-misTareas` y confirmar `exitoso: true` (edición de evento ya existente igual
      requiere recompilar).

## 2. Verificación

- [x] 2.1 Verificación manual: abrir el detalle de una tarea con historial de horarios en
      `misTareas` y confirmar visualmente, con al menos un registro de cada
      `ESTADO_ASIGNACION` disponible en los datos reales (incluyendo `POR INICIAR`/`ARCHIVADO`
      con borde gris), que el color de borde, las 2 columnas y el badge de horas coinciden con lo
      especificado en `specs/misTareas/visor-historial-horarios-card/spec.md`. Requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto). Confirmado
      por el desarrollador ("perfecto ya quedo") tras ver el resultado + el ajuste de
      `rounded`/padding del card.
- [x] 2.2 Testing automatizado (Playwright): agregado en
      `playwright/specs/misTareas.spec.js` (describe "panel \"Control de horarios\": cards
      individuales por registro"), con un fixture propio (`mockearHistorialHorarios`,
      `REGISTROS_HISTORIAL_FIXTURE`) que mockea `GET_ASIGNACION_DESARROLLADORES` y
      `GET_HORARIOS_ASIGNACION` en vez de depender de datos de la instancia real. Casos
      verificados: (a) cada registro se renderiza como card independiente, (b) el borde izquierdo
      usa el color esperado para un estado con badge propio (`INICIADA` → `rgb(179, 212, 255)` /
      `#B3D4FF`) y para estados sin badge propio (`POR INICIAR`/`ARCHIVADO` → `rgb(136, 136, 136)`
      / `#888888`, nunca el `_default` de `ESTILOS_ESTADO`), (c) el badge de horas usa
      `badge-verde` cuando `HORAS_TRABAJADAS` ≠ `"0:00"` y sin esa clase cuando es `"0:00"`, (d) los
      íconos de inicio/cierre (reemplazaron a los badges "INICIO"/"CIERRE", ver spec actualizado)
      solo aparecen cuando `NOTA`/`NOTA_FIN` tienen valor. Corridos con
      `npm test -- specs/misTareas.spec.js -g "Control de horarios"` (acotado a este spec, no la
      suite completa): 3/3 passed.
