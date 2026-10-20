## 1. Base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/salidas_funeraria_instalacion/pendientes/agregar-cobertura-tipo-servicio-salidas-fun-dia-inst.sql`
      con un `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST` que agrega al `RETURNS` dos
      columnas nuevas — `NOMBRE_COBERTURA VARCHAR(200)` y `NOMBRE_TIPO_SERVICIO VARCHAR(200)` (o el
      largo real de `COBERTURA.DESCRIPCION`/`TIPO_SERVICIO.DESCRIPCION`) — y las resuelve en ambos
      branches del `UNION ALL` (Instalación y Sin coordinación):
      - `NOMBRE_COBERTURA`: `SELECT FIRST 1 COV.DESCRIPCION FROM SERVICIO_SEPELIO_ARTICULOS SSA
        INNER JOIN COBERTURA COV ON COV.COD_COBERTURA = SSA.COD_COBERTURA WHERE
        SSA.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO AND COALESCE(SSA.ANULADO, 0) = 0 AND
        SSA.COD_COBERTURA IS NOT NULL`.
      - `NOMBRE_TIPO_SERVICIO`: join de `S.COD_TIPO_SERVICIO` contra
        `TIPO_SERVICIO.COD_TIPO_SERVICIO`, trayendo `TIPO_SERVICIO.DESCRIPCION`.
      No se modifica ninguna columna existente del `RETURNS`. No ejecutar contra la base: queda
      pendiente de confirmación explícita del desarrollador (ver `db-scripts/README.md`). Cuando el
      desarrollador confirme que lo aplicó (o el agente lo ejecute vía `query_database` tras la
      confirmación), mover el archivo a `db-scripts/salidas_funeraria_instalacion/aplicados/` con
      prefijo `AAAAMMDD-`.

## 2. Formulario — evento y layout

- [x] 2.1 Editar directamente `eventos/1125813954-FORM_SCRIPTS.js` (evento ya existente) en
      `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/`: en `sfPintarFilas`, agregar dos
      `<div>` nuevos por fila con `fila.NOMBRE_COBERTURA` y `fila.NOMBRE_TIPO_SERVICIO` (con
      fallback `"-"` si vienen vacíos, igual que el resto de los campos de la fila).
- [x] 2.2 Usar la tool MCP `modificar_control` sobre `CONTROL_FORM_11258217` (HTMLBOX que contiene
      el CSS `.sf-fila-grid`/`--sf-grid-cols` del listado) para ajustar `grid-template-columns` a 7
      columnas (agregando espacio para cobertura y tipo de servicio), tanto en la regla de escritorio
      como en el breakpoint responsive existente. No editar `form.html` a mano.
- [x] 2.3 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`. Recién con eso confirmado,
      releer en frío `form.json`/`form.html` (búsqueda puntual de `CONTROL_FORM_11258217` y del
      contenido de `sfPintarFilas`) para confirmar que el CSS y el JS quedaron como se esperaba.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/salidas_funeraria_instalacion.spec.js`: ajustar cualquier
      assertion existente sobre la estructura de la fila del listado para contemplar las dos
      columnas nuevas.
- [x] 3.2 Agregar un caso con un servicio que tenga cobertura y tipo de servicio asignados, y
      verificar que la fila muestra el nombre de cobertura y el nombre de tipo de servicio
      esperados.
- [x] 3.3 Agregar un caso con un servicio sin cobertura ni tipo de servicio asignados, y verificar
      que la fila se sigue renderizando correctamente con esos dos campos vacíos/"-", sin romper el
      resto de las columnas.

## 4. Verificación manual

- [x] 4.1 Con Claude in Chrome (o el desarrollador), abrir `abm/salidasFunerariaInstalacion` contra
      la instancia real, ubicar un servicio con cobertura y tipo de servicio cargados, y confirmar
      visualmente que el listado muestra ambos valores sin romper el layout responsive existente
      (horizontal y vertical).
