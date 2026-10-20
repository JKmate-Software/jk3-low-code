## Context

Ver `proposal.md` (Why / What Changes / Impact) para motivación y alcance completo. Este documento
cubre el cómo de los tres puntos.

Las tres pestañas usan webservices `DATASET_SQL` distintos:
- `listServSep_ContratoXCli2`: `SELECT * FROM LIST_SERVSEP_CONTRATO_X_CLI(@COD_CLIENTE)` -- wrapper
  directo de un stored procedure.
- `InhumadosXCli`: `SELECT * FROM PROC_INHUMADOS_X_CLI(@COD_CLIENTE,@INVERTIR)` -- ídem.
- `ObtenerSerSepXCliente`: SQL embebido directo en el webservice (no hay stored procedure detrás):
  ```sql
  SELECT S.COD_SERVICIO_SEPELIO,S.CODIGO,S.FECHA_HORA_INGRESO,E.APELLIDO_NOMBRE AS FALLECIDO,
         SU.NOMBRE AS SUCURSAL, EN.NOMBRE AS ENTIDAD
  FROM SERVICIO_SEPELIO S
  INNER JOIN SERVICIOS_SEPELIOS_EXTINTOS SSE ON SSE.COD_SERVICIO_SEPELIO=S.COD_SERVICIO_SEPELIO
  INNER JOIN EXTINTOS E ON E.COD_EXTINTO=SSE.COD_EXTINTO
  LEFT JOIN SUCURSALES SU ON SU.COD_SUCURSAL=S.COD_SUCURSAL
  LEFT JOIN ENTIDADES EN ON EN.COD_ENTIDAD=S.COD_ENTIDAD_PRESTA_SERVICIO
  WHERE S.COD_CLIENTE=@COD_CLIENTE
  ```

Esta distinción importa para el "cómo": los dos primeros cambios son de stored procedure (pasan por
`db-scripts/`), el tercero es un cambio directo del SSQL del webservice vía `modificar_webservice`
(no es DDL, no pasa por `db-scripts/`).

## Goals / Non-Goals

**Goals:**
- Que las tres pestañas muestren el dato de tipo de servicio otorgado / cobertura completa de
  inhumaciones sin romper ningún consumidor existente de los procedures modificados.
- Mantener el mismo mecanismo actual (procedure -> `SELECT *` del webservice -> columna del grid) en
  vez de introducir joins nuevos del lado del webservice.

**Non-Goals:**
- No se toca `abm/consultageneralxcliente` ni ningún otro formulario que reuse estos procedures --
  solo se valida que no se rompan (ver Impact en `proposal.md`).
- No se resuelve en esta propuesta si `COD_SERVICIO_SEPELIO` debe destaparse en
  `GRILLA_SERV_SEPELIO` (pregunta abierta, ver abajo).
- No se corrige el comentario muerto (`--(SELECT TR.DESCRIPCION FROM TIPOS_RESTOS...`) presente en
  `PROC_INHUMADOS_X_CLI` -- fuera de alcance de este cambio.

## Decisions

**Tipo de servicio otorgado en Servicios Contratos y Serv. sepelio: mismo origen de dato
(`SERVICIO_SEPELIO.COD_TIPO_SERVICIO` -> `TIPO_SERVICIO.DESCRIPCION`), dos cambios independientes.**
Se descartó unificar en un solo cambio de procedure porque son dos procedures distintos
(`LIST_SERVSEP_CONTRATO_X_CLI` y el SQL embebido de `ObtenerSerSepXCliente`) sin relación entre sí
más que compartir la tabla `TIPO_SERVICIO` como destino del join.

**`LIST_SERVSEP_CONTRATO_X_CLI`: agregar el campo en el `FOR` interno (el que ya recorre
`SERVICIOS_SEPELIOS_CONTRATOS` / `SERVICIO_SEPELIO` por contrato), no en el `FOR` externo.** El
procedure ya joinea `SERVICIOS_SEPELIOS_CONTRATOS -> SERVICIO_SEPELIO` en el cursor interno (el que
llena `COD_SERVICIO_SEPELIO`, `CODIGO_SEPELIO`, `FECHA`, `FECHA_INHUMACION`) -- basta con sumar
`SERVICIO_SEPELIO.COD_TIPO_SERVICIO` a ese mismo `SELECT` y resolver la descripción con un
`(SELECT FIRST 1 DESCRIPCION FROM TIPO_SERVICIO WHERE COD_TIPO_SERVICIO=:COD_TIPO_SERVICIO)`, igual
al patrón que ya usa el procedure para otros campos derivados (`ESTADO_CTO`, `TIPO_CONTRATO`).

**`ObtenerSerSepXCliente`: agregar el join a `TIPO_SERVICIO` directo en el `SELECT` del webservice,
como `LEFT JOIN`.** `LEFT JOIN` (no `INNER`) porque `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` es nullable
-- un servicio sin tipo asignado no debe desaparecer de la grilla.

**`PROC_INHUMADOS_X_CLI`: no hacía falta ningún cambio de join -- era una versión desactualizada del
procedure en la base del cliente.** Relevado 2026-09-23 contra la base real: el join
`CONTRATOS_CLIENTES -> CONTRATOS -> PROPUESTA -> INHUMACION` ya cubre la propuesta 39746 (el cliente
está vinculado por 2 `CONTRATOS` distintos a esa misma propuesta). Lo que faltaba era la fila 39746 en
el `SELECT`, no la fila en sí: la rama `ELSE` del procedure en la base del cliente tenía
`SELECT FIRST 1 DISTINCT ...` en el cursor principal, capando el resultado completo a 1 fila total,
mientras que PLENITEST ya tenía la versión correcta (`SELECT DISTINCT` sin `FIRST 1`). La corrección
fue sincronizar el procedure del cliente a esa versión -- ver
`db-scripts/consultageneralcliente/aplicados/20260923-sincronizar-proc-inhumados-x-cli.sql`.

## Risks / Trade-offs

- ~~[Ampliar `PROC_INHUMADOS_X_CLI` con un camino de join mal calibrado podría traer duplicados o
  inhumaciones de propuestas no relacionadas al cliente]~~ -- ya no aplica: no se tocó el join, se
  sincronizó el procedure a la versión sin el `FIRST 1` espurio. Igual probar con 2-3 clientes de
  control (tarea 6.2) para confirmar que ese `FIRST 1` no ocultaba una razón deliberada.
- [`LIST_SERVSEP_CONTRATO_X_CLI` y `PROC_INHUMADOS_X_CLI` son usados también por
  `abm/consultageneralxcliente`, formulario fuera de este alcance] → riesgo BAJO/MEDIO ya
  documentado en `proposal.md` (Impact); validar manualmente esa pantalla también antes de cerrar el
  cambio, aunque no forme parte del alcance declarado.
- [La pregunta abierta de `COD_SERVICIO_SEPELIO` vs `CODIGO` puede cambiar si hace falta destapar una
  columna extra en `GRILLA_SERV_SEPELIO`] → no bloquea el resto del cambio; se resuelve por separado
  antes de tocar esa grilla puntual.

## Open Questions

- ~~¿El camino de vinculación alternativo para `PROC_INHUMADOS_X_CLI` es `CONTRATOS.CLIENTE`, u otro
  distinto?~~ **Resuelta 2026-09-23:** no había camino alternativo que relevar -- el join ya cubría
  la propuesta 39746, el bug era una versión desactualizada del procedure en la base del cliente.
- ¿La columna `CODIGO` (ya visible en `GRILLA_SERV_SEPELIO`) alcanza como "Numero de Servicio de
  Sepelio", o hace falta destapar también `COD_SERVICIO_SEPELIO`? Confirmado durante esta propuesta
  que queda como pregunta abierta a resolver con el cliente/soporte antes de implementar ese punto
  puntual (ver `proposal.md`).
