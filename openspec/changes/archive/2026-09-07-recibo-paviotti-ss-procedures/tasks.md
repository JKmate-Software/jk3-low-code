## 1. Definir ubicación de los scripts de BD

- [x] 1.1 Como el change no está ligado a ningún formulario JK3 existente (ver Open Questions en
      design.md), confirmar con el desarrollador la carpeta destino dentro de `db-scripts/` para
      los 5 scripts de esta tarea (ver `db-scripts/README.md` para el criterio de un change sin
      formulario claro) antes de escribir el primer script de las secciones 2-4. Confirmado:
      `db-scripts/recibo_cupon_paviotti_ss/`.

## 2. Modificar CONS_RECIBO_MOVIMIENTO_ENCAB

- [x] 2.1 Redactar el script `ALTER PROCEDURE CONS_RECIBO_MOVIMIENTO_ENCAB` que agrega los campos
      `COD_CONFIGURACION` (vía `LEFT JOIN` a `CUOTAS_PERIODICAS` por `COD_MOVIMIENTO_FONDO`, nunca
      `INNER JOIN`, ver Risks en design.md) y `DIRECCION_COBRO` (`LUGAR_COBRO_SEGUN_MEDIO` sobre el
      `COD_MEDIO_COBRO` de `COMPROBANTES` asociado al movimiento, con fallback a `PC.DIRECCION` y
      domicilio del cliente + nivel socioeconómico, ver design.md) y guardarlo en
      `db-scripts/recibo_cupon_paviotti_ss/pendientes/alter_cons_recibo_movimiento_encab_cod_configuracion.sql`
- [x] 2.2 Tras aplicar el script (con confirmación del desarrollador), verificar con
      `query_database` que devuelve `COD_CONFIGURACION = 91027` y `DIRECCION_COBRO = 'GARAY 43 C'`
      para el `COD_MOVIMIENTO_FONDO` del cupón `X-0025-00001526`, y `COD_CONFIGURACION = NULL`
      para un movimiento sin cuotas periódicas asociadas -- verificado por el desarrollador
      contra la base real, coincide
- [x] 2.3 Verificar con `query_database` que la cantidad de filas devueltas para al menos un
      movimiento de cada uno de los 4 reportes consumidores (`reporteFacturaHonduras`,
      `reporteReciboCaja`, `reporteReciboCaja_SepeliosCielo`, `reporteReciboDeCobroTepic`, ver
      Impact en proposal.md) no cambia respecto al comportamiento previo al ALTER -- verificado
      por el desarrollador contra la base real, sin regresión

## 3. Modificar CONS_RECIBO_MOVIMIENTO_COBROS

- [x] 3.1 Redactar el script `ALTER PROCEDURE CONS_RECIBO_MOVIMIENTO_COBROS` que agrega los campos
      `DET_FECHA_PERIODO` y `DET_FECHA_PERIODO_FMT` (formato `MM/AAAA`) tomados de
      `CUOTAS_PERIODICAS.FECHA_CUOTA` y guardarlo en
      `db-scripts/recibo_cupon_paviotti_ss/pendientes/alter_cons_recibo_movimiento_cobros_periodo.sql`
- [x] 3.2 Tras aplicar el script, verificar con `query_database` que `DET_FECHA_PERIODO_FMT` da
      `'06/2026'` para la cuota con `FECHA_CUOTA = 2026-06-01` del cupón `X-0025-00001526` --
      verificado por el desarrollador contra la base real, coincide
- [x] 3.3 Verificar con `query_database` que la cantidad de filas devueltas para al menos un
      movimiento de cada uno de los 9 reportes consumidores de
      `wsConsReciboMovimientoCobros` (ver Impact en proposal.md) no cambia respecto al
      comportamiento previo al ALTER -- verificado por el desarrollador contra la base real, sin
      regresión

## 4. Crear los 3 procedures nuevos de Servicios Sociales

- [x] 4.1 Redactar el script `CREATE PROCEDURE CONS_RECIBO_MOV_INTEGRANTES` (parámetro
      `COD_CONFIGURACION`; integrantes activos de `CONFIG_CUOTA_PER_CLIENTES` con
      `FECHA_SALIDA IS NULL`, join a `CLIENTES`, ordenados por `ORDEN`) y guardarlo en
      `db-scripts/recibo_cupon_paviotti_ss/pendientes/create_cons_recibo_movimiento_integrantes_ss.sql`
      (nombre acortado a `CONS_RECIBO_MOV_INTEGRANTES` por el límite de 31 caracteres de Firebird 3,
      ver design.md)
- [x] 4.2 Redactar el script `CREATE PROCEDURE CONS_RECIBO_MOV_SERVICIOS` (parámetro
      `COD_CONFIGURACION`; servicios adicionales de `CONFIG_CUOTA_PER_SERV_ADIC` con
      `FECHA_BAJA IS NULL`, agrupados por `INNER JOIN GRUPO_PLANES_SERV_SOCIALES` vía
      `PLAN_SERVICIOS_SOCIALES`, descripción `CODIGO_GRUPO_DESCRIPCION` tomada del propio
      `GRUPO_PLANES_SERV_SOCIALES` -- no de `PLAN_SERVICIOS_SOCIALES`, igual que
      `ReporteReciboPaviottiSS.pas`) y guardarlo en
      `db-scripts/recibo_cupon_paviotti_ss/pendientes/create_cons_recibo_movimiento_servicios_ss.sql`
- [x] 4.3 Redactar el script `CREATE PROCEDURE CONS_RECIBO_MOV_PLAN_COBRADOR`
      (parámetro `COD_CONFIGURACION`; una fila con Plan del integrante titular -menor `ORDEN`-, y
      Cobrador/Zona como un único string `LPAD(legajo,3,'0') || '- Zona: ' || LPAD(legajo,3,'0')`
      vía `CONFIG_CUOTAS_PERIODICAS.COD_MEDIO_COBRO` -> `MEDIOS_COBROS` -> `ZONA_COBRANZA` ->
      `COBRADORES`, igual que `ReporteReciboPaviottiSS.pas`) y guardarlo en
      `db-scripts/recibo_cupon_paviotti_ss/pendientes/create_cons_recibo_movimiento_plan_cobrador_ss.sql`
- [x] 4.4 Tras aplicar los 3 scripts, verificar con `query_database` cada uno contra
      `COD_CONFIGURACION = 91027`: `CONS_RECIBO_MOV_INTEGRANTES` devuelve 2 filas ordenadas por
      `ORDEN`, `CONS_RECIBO_MOV_SERVICIOS` devuelve 2 filas con descripción
      `CODIGO_GRUPO_DESCRIPCION` (del grupo) e importe, y `CONS_RECIBO_MOV_PLAN_COBRADOR` devuelve
      una única fila con `Plan = 'PAV 06'` y `Cobrador = '007- Zona: 007'` -- verificado por el
      desarrollador contra la base real, coincide

## 5. Validación integral contra el cupón de referencia

- [x] 5.1 Con `query_database`, ejecutar los 5 procedures ya aplicados contra el cupón real
      `X-0025-00001526` y confirmar que, en conjunto, reproducen los mismos valores que hoy
      muestra el reporte Delphi `ReporteReciboPaviottiSS.pas` (contrato 91027, dirección de cobro
      `GARAY 43 C`, cobrador/zona `007- Zona: 007`, plan `PAV 06`, 2 integrantes, 2 servicios,
      concepto `06/2026` por `$24.010,00`) — criterio de aceptación de la tarea original (D-5887)
      -- verificado por el desarrollador contra la base real, coincide con los 5 procedures ya
      aplicados

## 6. Testing

- [x] 6.1 Verificación manual (no aplica testing automatizado Playwright/Claude in Chrome: esta
      tarea no crea ni modifica ningún formulario/reporte JK3, es exclusivamente de stored
      procedures Firebird): las verificaciones de las secciones 2 a 5, ejecutadas con
      `query_database` contra datos reales, son la verificación de esta tarea. Documentar en el
      change los resultados obtenidos (o adjuntar captura de los `SELECT` de verificación) antes
      de archivar. -- Resultado: el desarrollador corrió las 6 verificaciones (2.2, 2.3, 3.2, 3.3,
      4.4, 5.1) contra la base real donde vive el cupón de Paviotti y confirmó que todos los
      valores coincidieron (contrato 91027, `DIRECCION_COBRO = 'GARAY 43 C'`, cobrador/zona
      `007- Zona: 007`, plan `PAV 06`, 2 integrantes, 2 servicios, concepto `06/2026 $24.010,00`),
      sin regresión en los reportes consumidores existentes de `ENCAB`/`COBROS`.
