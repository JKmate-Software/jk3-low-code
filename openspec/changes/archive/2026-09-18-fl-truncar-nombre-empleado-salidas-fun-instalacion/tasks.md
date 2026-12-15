## 1. Base de datos

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST` que reemplaza
  el uso de `EMP.APELLIDO_NOMBRE` en la subquery de `VEHICULO_EMPLEADO` por una expresión que arme
  "primer apellido + primer nombre" (primera palabra de `EMP.APELLIDO` + primera palabra de
  `EMP.NOMBRE`), manteniendo el fallback `'Sin empleado'` cuando no hay empleado asociado, en
  `db-scripts/salidasFunerariaInstalacion/pendientes/20260918-truncar-nombre-empleado-salidas-fun-dia-inst.sql`.
  No ejecutar contra la base — dejar el script pendiente de confirmación explícita del desarrollador.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/salidas_funeraria_instalacion.spec.js`, agregar un caso que verifique
  que un operador con empleado de apellido y nombre compuestos (ej. "DELGADO GONZALEZ" / "CRISTHIAN
  NICOLAS") se muestra en la columna vehículo/empleado como "DELGADO CRISTHIAN".
- [x] 2.2 Agregar un caso de no regresión con un empleado de apellido y nombre de una sola palabra
  cada uno, verificando que se muestra igual que antes (sin truncar nada distinto).
- [x] 2.3 Verificar que un operador sin empleado asociado sigue mostrando `'Sin empleado'`.
