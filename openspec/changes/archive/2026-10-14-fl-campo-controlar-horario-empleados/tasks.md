## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER TABLE EMPLEADOS ADD CONTROLAR_HORARIO SMALLINT DEFAULT 1 NOT NULL;`
      en `db-scripts/empleados/pendientes/20261013-agregar-controlar-horario-empleados.sql` (no
      ejecutar contra la base).
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmacion explicita antes de
      aplicarlo. Si el agente puede ejecutarlo (`query_database`), hacerlo recien tras la
      confirmacion y mover el archivo a `db-scripts/empleados/aplicados/` con prefijo de fecha
      (`AAAAMMDD-...`). Si no puede, pedirle al desarrollador que lo corra manualmente y mover el
      archivo a `aplicados/` recien cuando confirme que lo aplico.

## 2. Formulario Empleados (100924739-empleados)

- [x] 2.1 Con `crear_control`, agregar el checkbox bindeado a `CAMPO: CONTROLAR_HORARIO`,
      `TITULO: "Controlar Horario"`, `COD_TIPO_CONTROL: 2`, mismo
      `COD_PROCESO_SIST_CONTROL_PADRE: 10092135` y `RESPONSIVE: col-md-2` que los controles
      existentes `ES_OPERADOR_FUN` ("Operador Funeraria") y `ES_CREMADOR` ("Es Cremador"),
      ubicandolo al lado de esos dos.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 2.3 Releer en frio `form.json` y `form.html` (buscar el `ID` puntual del control nuevo, no
      listar el arbol completo) y confirmar que el checkbox aparece bindeado a
      `CONTROLAR_HORARIO` con el titulo y la posicion esperados.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/empleados.spec.js` (no existe spec previo para este formulario)
      cubriendo: abrir un empleado existente y verificar que el check "Controlar Horario" aparece
      tildado por default; destildarlo, guardar, y verificar que la UI refleja el nuevo estado al
      reabrir el registro.

## 4. Verificacion manual

- [x] 4.1 Con el desarrollador: confirmar visualmente la posicion/estilo del check nuevo junto a
      "Operador Funeraria" y "Es Cremador" en el formulario compilado (layout), ya que es un
      aspecto visual que el test automatizado no cubre en detalle.
