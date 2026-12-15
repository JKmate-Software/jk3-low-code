## 1. Corrección de la stored procedure

- [x] 1.1 Escribir el script en
      `db-scripts/salidasFunerariaInstalacion/pendientes/corregir-padding-tipo-salida-proc-get-salidas-fun-dia-inst.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST`, casteando explícitamente
      `CAST('Instalación' AS VARCHAR(20))` y `CAST('Sin coordinación' AS VARCHAR(20))` en las dos
      ramas del `UNION ALL` (ver `design.md` - Decisions). No ejecutar contra la base todavía.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de aplicar el script.
- [x] 1.3 Tras la confirmación, aplicar el script (vía `query_database` si el agente puede ejecutar
      DDL, o esperando que el desarrollador lo corra manualmente) y recién entonces mover el archivo
      a `db-scripts/salidasFunerariaInstalacion/aplicados/` con prefijo de fecha
      (`AAAAMMDD-nombre.sql`).
- [x] 1.4 Verificar con
      `SELECT CHAR_LENGTH(TIPO_SALIDA), TIPO_SALIDA FROM PROC_GET_SALIDAS_FUN_DIA_INST(CURRENT_DATE)`
      que los valores devueltos ya no llevan padding: `Instalación` debe dar `CHAR_LENGTH = 11` y
      `Sin coordinación` debe dar `CHAR_LENGTH = 16`, ambos sin espacios finales.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): no se agrega ni modifica ningún spec de
      `playwright/specs/salidas_funeraria_instalacion.spec.js` -- los tests existentes (ej. línea 121,
      badge con texto `'Instalación'`) mockean el webservice con `TIPO_SALIDA: 'Instalación'` ya
      limpio, sin padding, por lo que ya cubren la lógica del front-end (`sfBadgeClase`, resaltado de
      fila próxima) contra datos correctos. El bug está exclusivamente en el tipado del SP, que
      Playwright no ejercita al mockear la respuesta del webservice -- por eso la verificación real
      va en 2.2, no acá.
- [x] 2.2 Testing con Claude in Chrome: contra la instancia PLENITEST, con el script ya aplicado,
      cargar o editar un servicio real con instalación coordinada (`SERVICIO_SEPELIO.FECHA_HORA_RETIRO_INSTAL`
      y `COD_ENTIDAD_RET_INSTAL`) para que la hora caiga dentro de los próximos 30 minutos, abrir
      `salidasFunerariaInstalacion` y confirmar visualmente que: (a) el badge de esa fila muestra la
      clase `sf-badge--instalacion`, y (b) la fila titila en rojo (antes del fix, ninguna de las dos
      condiciones se cumplía pese a existir un servicio en esa ventana, por el padding de espacios en
      `TIPO_SALIDA` -- ver diagnóstico en `proposal.md`).
- [x] 2.3 Verificación manual: repasar con el desarrollador la lista de consumidores de
      `PROC_GET_SALIDAS_FUN_DIA_INST` en `proposal.md` - Impact y confirmar que ninguno queda
      afectado de forma no prevista por el cambio de padding.
