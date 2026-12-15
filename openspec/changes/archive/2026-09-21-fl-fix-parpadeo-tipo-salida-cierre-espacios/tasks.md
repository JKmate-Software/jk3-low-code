## 1. Corrección de la stored procedure

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/corregir-padding-tipo-salida-proc-get-salidas-fun-dia.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA`, casteando explícitamente
      `CAST('Cierre' AS VARCHAR(20))` y `CAST('Sin coordinación' AS VARCHAR(20))` en las dos ramas
      del `UNION ALL` (ver `design.md` - Decisions). No ejecutar contra la base todavía.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de aplicar el script.
- [x] 1.3 Tras la confirmación, aplicar el script (vía `query_database` si el agente puede ejecutar
      DDL, o esperando que el desarrollador lo corra manualmente) y recién entonces mover el archivo
      a `db-scripts/salidas_funeraria/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`).
- [x] 1.4 Verificar con `SELECT CHAR_LENGTH(TIPO_SALIDA), TIPO_SALIDA FROM PROC_GET_SALIDAS_FUN_DIA(CURRENT_DATE)`
      que los valores devueltos ya no llevan padding: `Cierre` debe dar `CHAR_LENGTH = 6` y
      `Sin coordinación` debe dar `CHAR_LENGTH = 16`, ambos sin espacios finales.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): no se agrega ni modifica ningún spec de
      `playwright/specs/salidasFuneraria.spec.js` -- el test existente
      `resalta con parpadeo solo la fila Cierre próxima a partir (dentro de 30 minutos y no pasada)`
      ya cubre la lógica del front-end (`sfActualizarResaltados`) contra datos mockeados limpios, y
      ese mecanismo ya está correcto hoy (confirmado en la investigación de esta propuesta). El bug
      está exclusivamente en el tipado del SP, que Playwright no ejercita al mockear la respuesta del
      webservice -- por eso la verificación real va en 2.2, no acá.
- [x] 2.2 Testing con Claude in Chrome: contra la instancia PLENITEST, con el script ya aplicado,
      cargar o editar un servicio real (`SERVICIO_SEPELIO.FECHA_HORA_SALIDA_SALA`) para que caiga
      dentro de los próximos 30 minutos, abrir `salidasFuneraria` y confirmar visualmente que la fila
      correspondiente titila en rojo (antes del fix, esa misma condición no producía ningún cambio
      visual pese a existir un servicio en esa ventana -- ver diagnóstico en `proposal.md`).
- [x] 2.3 Verificación manual: repasar con el desarrollador la lista de consumidores de
      `PROC_GET_SALIDAS_FUN_DIA` en `proposal.md` - Impact y confirmar que ninguno queda afectado de
      forma no prevista por el cambio de padding.
