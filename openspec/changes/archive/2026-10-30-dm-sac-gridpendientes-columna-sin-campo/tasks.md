## 1. Columna "Acción" de gridPendientes

- [x] 1.1 Confirmar qué valor espera `ordenColumna` en `modificar_columna_grilla` para la columna
  `CONTROL_GRID_1003887_15` (ORDEN 15, POSICION 0) de la grilla 1003887. Verificación: el valor
  elegido queda anotado en la conversación del apply antes de llamar a la tool.
- [x] 1.2 Llamar a `modificar_columna_grilla` (`formId` 100384960, `idGrilla` 1003887) con
  `propiedades: { CAMPO: "ACCION" }`. Verificación: la tool responde `exitoso: true`.

## 2. Búsqueda de cliente sin cargar gridPendientes

- [x] 2.1 En `JK3-ADA/Forms/100384960-sac/eventos/100384960-1003834-BTNBUSCLI_CLICK.js`, comentar las 4
  llamadas `WebserviceJKMT.Ejecutar("Get_Mens_Pend_Cli", ...)` de las ramas `rdbDoc1`, `rdbCon`,
  `rdbTic` y `rdbPar`, con la línea
  `// 2026-10-29: comentado, gridPendientes se llena en seleccionarCliente ("Ver Gestiones")`.
  Escribir el archivo completo (nunca append). Verificación: relectura en frío contra el original,
  con el resto del código idéntico, las 5 ramas y sus validaciones intactas y
  `GrillasJKMT.llenarGrilla("gridBuscar", ...)` presente en las 5.

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json` y buscar `CONTROL_GRID_1003887_15`: debe tener `"CAMPO": "ACCION"`,
  y ninguna otra columna de 1003887 debe haber cambiado de `CAMPO`. En `form.html`, `GRID_COLUMNAS_1003887`
  y el header de la grilla deben mostrar `"CAMPO":"ACCION"` / `data-CAMPO="ACCION"` para esa columna.
- [x] 3.3 (Opcional) Si el desarrollador lo confirma, vaciar el `CAMPO` del control grilla 1003887 con
  `modificar_control`, recompilar y repetir 3.2. Descartado por el desarrollador (2026-10-29): el `CAMPO`
  del control grilla padre queda como está.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `100384960-sac` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y no
  hay spec que escribir. Correr `npm test -- -g "100384960-sac"` desde `playwright/` y verificar que pase. El smoke
  solo prueba que el formulario abre; no valida la grilla.

## 5. Verificación manual

Pendiente: el desarrollador la hace en otro entorno, con otra base.

- [x] 5.1 Confirmada por el desarrollador (2026-10-29), en otra base. En el SAC, buscar un cliente con pendientes por documento, contrato, ticket, parcela y nombre.
  En ningún caso debe aparecer el aviso de DataTables, y `gridBuscar` debe mostrar "Ver Gestiones".
  Confirmación del desarrollador, preferentemente con captura.
- [x] 5.2 Confirmada por el desarrollador (2026-10-29), en otra base. Hacer clic en "Ver Gestiones" y aplicar el filtro de pendientes (con y sin bandera):
  `gridPendientes` se llena sin aviso y con el botón de ticket de autogestión en "Acción".
  Confirmación del desarrollador, preferentemente con captura.
