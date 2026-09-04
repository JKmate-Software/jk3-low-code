## 1. Corrección del evento

- [x] 1.1 Editar directamente `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-10079317-GRDDOCUMENTOS_ONPINTARCELDA.js`
      para que el `return valor;` final quede **fuera** del `if (existePrecompilador('PRJ_ODONTOS'))`,
      como cierre incondicional de la función (agregando un `else { return valor; }` equivalente, o
      moviendo el `return valor;` existente después del bloque `if`). No es un evento nuevo — se edita
      el `.js` directamente, sin usar `crear_evento_columna_grilla` ni ninguna tool de estructura.
      Verificación: releer el archivo tras la edición y confirmar que toda ruta de ejecución
      (`PRJ_ODONTOS` activo/columna ACCION, `PRJ_ODONTOS` activo/otra columna, `PRJ_ODONTOS` inactivo)
      termina en un `return` explícito, sin ninguna rama que caiga al final de la función sin retornar.
- [x] 1.2 Compilar el formulario con `compilar_y_previsualizar` (`formId 1000010134`) para que el
      servidor tome el código actualizado del evento — aplica también a cambios de eventos, no solo a
      cambios estructurales que regeneran `form.json`/`form.html` (confirmado en esta misma
      implementación: sin este paso, el spec de Playwright de la sección 2 seguía viendo el bug).
      Verificación: la respuesta de la tool trae `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear `playwright/specs/consulta_mostrador_servicios_sociales.spec.js` (no existe spec para
      este formulario todavía) con un caso que loguea contra la instancia local, abre
      `abm/ConsultaMostradorServiciosSociales`, busca un cliente con al menos un documento escaneado
      cargado (`PROC_ESCANEOS_CLIENTES` con filas), entra a la solapa "Documentos" y verifica que las
      celdas de la grilla `grddocumentos` (`RUTA`, `DESCRIPCION`, `ACCION`) no muestren el texto
      `"undefined"` en ninguna fila.
- [x] 2.2 Correr el spec nuevo contra la instancia local y verificar que pasa en verde antes de dar la
      tarea por terminada.
