## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_SALIDAS_FUN_DIA_INST` en
  `db-scripts/salidasFunerariaInstalacion/pendientes/corregir-observaciones-usa-observa-inst-serv.sql`
  (mismo `CREATE OR ALTER PROCEDURE` completo, reemplazando `S.OBSERVACIONES_DEST_FINAL` por
  `S.OBSERVA_INST_SERV` en los dos `SELECT` del `UNION ALL` — bloque "Instalación" y bloque "Sin
  coordinación —, sin tocar el resto de las columnas ni el `RETURNS`).
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Si el agente
  puede ejecutarlo (`query_database`), hacerlo tras la confirmación y mover el archivo a
  `db-scripts/salidasFunerariaInstalacion/aplicados/` con prefijo `AAAAMMDD-`. Si no puede, esperar
  a que el desarrollador confirme que lo aplicó manualmente y recién entonces mover el archivo con
  el mismo prefijo.

## 2. Verificación funcional

- [x] 2.1 Tras aplicar el script, verificar con `query_database` (SELECT de solo lectura) que
  `PROC_GET_SALIDAS_FUN_DIA_INST` devuelve el valor de `OBSERVA_INST_SERV` (no el de
  `OBSERVACIONES_DEST_FINAL`) para al menos un servicio de prueba con ambos campos cargados y con
  valores distintos entre sí.
- [x] 2.2 Verificar que un servicio con `OBSERVA_INST_SERV` vacío/nulo pero `OBSERVACIONES_DEST_FINAL`
  cargado no devuelve ninguna observación (no se filtra el dato de destino final).

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/salidas_funeraria_instalacion.spec.js`, agregar un caso que verifique
  que la fila adicional de observaciones del listado muestra el texto de `OBSERVA_INST_SERV` del
  servicio (no el de `OBSERVACIONES_DEST_FINAL`) cuando ambos campos están cargados con valores
  distintos.
- [x] 3.2 Agregar un caso que verifique que un servicio sin `OBSERVA_INST_SERV` no muestra fila
  adicional de observaciones, aunque tenga `OBSERVACIONES_DEST_FINAL` cargado.
