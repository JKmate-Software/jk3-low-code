## 1. Base de datos

- [x] 1.1 (2026-11-19: el desarrollador confirma `FECHA_HORA_COMPROM_RETIRO`, el criterio vigente en
      DESARROLLO; el script de 1.3 queda como está) Confirmar con el desarrollador el criterio de día del SP: DESARROLLO filtra por
      `S.FECHA_HORA_COMPROM_RETIRO` y lo registrado (`aplicados/20261116-...`, spec,
      `instalacion-cliente.sql`) por `S.FECHA_HORA_RETIRO`. Si corresponde `FECHA_HORA_RETIRO`,
      ajustar el script de 1.3 antes de aplicarlo.
- [x] 1.2 Extraer el código actual de `PROC_GET_RETIROS_EMPLEADO` en DESARROLLO (`RDB$PROCEDURE_SOURCE`
      vía `firebird-desarrollo`) a
      `db-scripts/retirosFuneraria/rollback/proc-get-retiros-empleado-solo-acompanante-rollback.sql`
      como `CREATE OR ALTER PROCEDURE` completo con la misma firma.
- [x] 1.3 Aplicar `db-scripts/retirosFuneraria/pendientes/proc-get-retiros-empleado-solo-acompanante.sql`
      (filtro `FUNCIONES_OPERACIONES_SERV_SEP.TIPO_FUNCION = 'ACOMPAÑANTE'` en el `EXISTS`), según el
      flujo de `jkmate-apply` (confirmación explícita, DESARROLLO, pasa a `aplicados/`).
- [x] 1.4 (2026-11-19, retiro 60652, empleado 2604 GARRO: como CONDUCTOR -> 0 filas; pasado a ACOMPAÑANTE con `datos-prueba/20261119-garro-acompanante-retiro-60652.sql` -> devuelve el retiro) Verificar con `SELECT * FROM PROC_GET_RETIROS_EMPLEADO(<cod>)` en DESARROLLO: un empleado
      asignado hoy con `COD_FUNCION_OPERACION_SERV_SEP` 3 (ACOMPAÑANTE) ve el retiro; uno asignado
      solo con 2 (CONDUCTOR) no lo ve.
- [x] 1.5 Actualizar `db-scripts/retirosFuneraria/instalacion-cliente.sql` con el SP final aplicado
      (y su encabezado de fuente/verificación).

## 2. Testing

- [x] 2.1 (2026-11-19, `npm test -- -g "retirosFuneraria" --project=PLENITEST` desde la carpeta real: falla "La grilla #2 está visible pero no renderizó ninguna columna". Diagnosticado como falso positivo del smoke: la #2 es el clon `div.dataTables_scrollFoot` que DataTables genera para la grilla con scroll (1px, sin `thead th`); la grilla real `gridRetirosAsignados` renderiza sus 6 columnas. Ajeno a este change, el fix del smoke va aparte.) Testing automatizado (Playwright): `retirosFuneraria` está cubierto por el smoke genérico
      (`playwright/specs/_smoke.spec.js`) si figura en `playwright/formularios.json`; sin spec nuevo
      (no hay cambios de controles). Correr `npm test -- -g "retirosFuneraria"` desde la carpeta real,
      no desde `Z:`.
- [x] 2.2 (2026-11-19, script playwright-core fuera del repo, PLENITEST, usuario JAKEMATE = COD_EMPLEADO 2604: como ACOMPAÑANTE la grilla muestra el retiro 60652 "GARRO SANDRA [ACOMPAÑANTE]"; revertido a CONDUCTOR, "Ningún dato disponible en esta tabla", sin error. Solo el "google is not defined" preexistente. Fixture revertido.) Testing con Claude in Chrome (complemento): abrir `abm/retirosFuneraria` con un usuario
      cuyo `COD_EMPLEADO` es acompañante en un retiro de hoy y otro que es solo conductor; confirmar
      que el primero ve el retiro y el segundo ve la grilla vacía sin error.
