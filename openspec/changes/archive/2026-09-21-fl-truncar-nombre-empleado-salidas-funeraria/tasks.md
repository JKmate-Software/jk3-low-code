## 1. Script de base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/truncar-nombre-empleado-proc-get-salidas-fun-dia.sql`
      con el `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` completo, reemplazando
      `COALESCE(EMP.APELLIDO_NOMBRE, 'Sin empleado')` en la subquery de `VEHICULO_EMPLEADO` (branch
      `'Cierre'`) por la misma expresión de truncamiento (primera palabra de `EMP.APELLIDO` + primera
      palabra de `EMP.NOMBRE`, con fallback `'Sin empleado'`) ya usada en
      `PROC_GET_SALIDAS_FUN_DIA_INST` (ver `db-scripts/salidasFunerariaInstalacion/aplicados/20260918-truncar-nombre-empleado-salidas-fun-dia-inst.sql`).
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script.
- [x] 1.3 Tras la confirmación, ejecutar el script vía `query_database` (o esperar que el desarrollador
      confirme haberlo aplicado manualmente) y mover el archivo a
      `db-scripts/salidas_funeraria/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar `playwright/specs/salidasFuneraria.spec.js`: agregar/ajustar un caso que verifique
      que la columna vehículo/empleado del listado de "Traslado Destino Final" muestra el nombre del
      empleado truncado (primer apellido + primer nombre, ej. "Delgado Cristhian") en vez del
      `APELLIDO_NOMBRE` completo, para un servicio con operador de apellido/nombre compuestos.
- [x] 2.2 Verificar que el caso "Sin empleado" y el caso de empleado con apellido/nombre de una sola
      palabra siguen cubiertos (agregar si no existen ya casos equivalentes en el spec).

## 3. Verificación manual

- [x] 3.1 Con el script aplicado, abrir `abm/salidasFuneraria` contra un día con al menos un servicio
      con operador de "Traslado Destino Final" cuyo empleado tenga apellido y/o nombre compuestos, y
      confirmar visualmente que la columna vehículo/empleado muestra el nombre truncado — pedir
      confirmación del desarrollador (captura o descripción explícita de lo visto).
