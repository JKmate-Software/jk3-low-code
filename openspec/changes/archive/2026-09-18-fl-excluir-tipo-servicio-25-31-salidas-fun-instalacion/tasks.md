## 1. Base de datos

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST` con la
  exclusión `AND S.COD_TIPO_SERVICIO NOT IN (25, 31)` agregada a la condición `WHERE` de cada una de
  las dos ramas (`UNION ALL`) del procedure, en
  `db-scripts/salidasFunerariaInstalacion/pendientes/20260918-excluir-tipo-servicio-25-31-salidas-fun-dia-inst.sql`.
  No ejecutar contra la base — dejar el script pendiente de confirmación explícita del desarrollador.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/salidas_funeraria_instalacion.spec.js`, agregar un caso que verifique
  que un `SERVICIO_SEPELIO` con `COD_TIPO_SERVICIO` 25 o 31 no aparece en el listado del día (rama
  Instalación).
- [x] 2.2 Agregar un caso equivalente para la rama "Sin coordinación": un servicio sin sala/entidad de
  retiro asignada con `COD_TIPO_SERVICIO` 25 o 31 tampoco debe listarse.
- [x] 2.3 Verificar que un servicio con un `COD_TIPO_SERVICIO` distinto de 25/31 sigue apareciendo sin
  cambios (caso de no regresión).
