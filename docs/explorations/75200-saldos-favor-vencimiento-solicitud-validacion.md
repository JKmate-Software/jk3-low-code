# Validación de ticket #75200 — Ajuste informe form saldos a favor clientes

**Veredicto:** Confirmar necesidad.

Cliente: PROTECCION PLENITUD INC · Contacto: Diego Quintana · Formulario: Saldos a Favor Clientes
(`abm/saldos_favor_clientes`, `COD_PROCESO_SISTEMA` 111741628) · Estado: EN TRÁMITE / EN GESTIÓN ·
Prioridad BAJA · Asignado: Roberto Gomez · Agendado 2026-11-06 16:00 · Estimación interna: 4 a 8 h con
análisis. Sin adjuntos.

## Pedido literal
> (2026-10-27) "Agregar al Formulario saldos a favor Clientes el campo de vencimiento. Este campo se
> encuentra en Consulta de mostrador en la pestaña Datos de Certificado y se llama Vencimiento de la
> solicitud."

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Sumar "Vencimiento de la solicitud" (Consulta Mostrador, pestaña Datos de Certificado) al informe de saldos a favor |
| **Solución implícita** | Sí: un campo/columna en un reporte |
| **Objetivo / necesidad** | **No lo dice.** Hipótesis: agrupar o priorizar los saldos a favor según el ciclo de cobro (tipo de vencimiento) del cliente, p. ej. para aplicarlos a la próxima cuota o para gestionar la devolución por grupo |
| **Contexto y motivo** | Sin datos. Mismo informe al que el 25/09 se le sumó `ESTADO_CLIENTE` (change archivado `2026-09-25-rg-saldos-favor-estado-cliente`), ya publicado en Plenitud: el usuario sigue cruzando datos del cliente a mano contra servicios sociales |
| **Reglas o restricciones citadas** | Ninguna |
| **Apertura** | No |

## Señales de alerta
- **Pide un dato sin decir para qué**: no se sabe qué decisión toma con el vencimiento; eso define cómo
  mostrarlo cuando hay varias solicitudes.
- **Supone una relación 1 a 1 que es 1 a N**: el dato es de cada **solicitud** (producto contratado),
  pero el saldo a favor es del **cliente** (`SALDOS_A_FAVOR` no tiene vínculo con la solicitud). En
  `plenitud-test`, de 595 clientes con saldo a favor abierto: 129 sin solicitud, 282 con una y 184 con
  dos o más; **81 de esos 184 tienen tipos de vencimiento distintos** entre sus solicitudes. Una celda
  única no alcanza para ellos.
  - Detalle (re-verificado 2026-11-05): combinaciones entre los 81 → V1-V2 (39), V2-V3 (16), V1-V4
    (14), V1-V3 (8), V1-V2-V4 (3), V2-V4 (1); máximo 3 tipos por cliente.
  - **Contando solo solicitudes activas** (`ESTADOS_DEUDAS.ACTIVA = 1`, criterio de `ESTADO_CLIENTE`):
    382 de los 466 clientes con solicitud tienen solo inactivas, 20 tienen 2+ activas y **solo 7
    tienen tipos distintos**, todos "Vencimiento 1 - Vencimiento 2" (p. ej. cod. 4965966, 5115931,
    5123915, 5269421, 5285571, 6652248, 7158007).
- ~~**El dato puede no ser lo que imagina**~~ — **Resuelto (2026-11-05, confirmado por el
  desarrollador):** el campo es exactamente "Vencimiento de la Solicitud" (`txtVtoSolicitud`) de
  `abm/ConsultaMostradorServiciosSociales`, o sea el **tipo de vencimiento del producto**
  (`TIPOS_VENCIMIENTOS.DESCRIPCION` del `CONTRATOS_SS` de la solicitud; en Plenitud,
  "Vencimiento 0/1/2/3/4/5"), no una fecha.

## Verificación en el sistema
- Informe: botón Consultar/Exportar → webservice `PROC_SALDOS_FAVOR` (`DATASET_SQL`,
  `SELECT * FROM PROC_SALDOS_FAVOR(@FECHA_DESDE, @FECHA_HASTA)`). El Excel (`generateAsExcel`) vuelca
  todas las columnas del SP; la grilla en pantalla no muestra las nuevas. El SP es por saldo a favor y
  ya resuelve `ESTADO_CLIENTE` agregando sobre todas las solicitudes del cliente
  (`CONFIG_CUOTAS_PERIODICAS` → `ESTADOS_DEUDAS`). En Plenitud ya devuelve `ESTADO_CLIENTE`.
- Origen del campo pedido: control `txtVtoSolicitud` ("Vencimiento de la Solicitud") de
  `abm/ConsultaMostradorServiciosSociales` (1000010134), cargado en `llenarcamposdet()` con
  `CONS_CERTIFICADO_EXT(@COD_CONFIGURACION).TIPO_VENCIMIENTO` = `TIPOS_VENCIMIENTOS.DESCRIPCION` vía
  `CONTRATOS_SS.COD_TIPO_VENCIMIENTO` de la solicitud. Es por solicitud (`COD_CONFIGURACION`).
- Tipos en `plenitud-test` (productos que lo usan): Vencimiento 2 (5152), Vencimiento 4 (481),
  Vencimiento 3 (91), Vencimiento 1 (32), Vencimiento 0 (3), Vencimiento 5 (0).
- **Sin verificar**: el significado de negocio de cada tipo de vencimiento en Plenitud (día del mes,
  ciclo de cobro) y si `plenitud-test` refleja la producción actual.

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| Lo pedido tal cual: una columna "Vencimiento" en el Excel | Clientes con una solicitud o todas con el mismo tipo | Con tipos distintos hay que elegir cuál (o concatenar): elegir "la principal" es un criterio inventado; los 129 sin solicitud quedan vacíos | Todas las instalaciones que usan `PROC_SALDOS_FAVOR` (hoy solo este formulario) |
| **Recomendada (según la respuesta)**: columna con la lista sin repetir de tipos de vencimiento de las solicitudes del cliente (p. ej. "Vencimiento 2 - Vencimiento 4"), opcionalmente solo de solicitudes activas, mismo criterio que `ESTADO_CLIENTE` | Muestra todos los casos sin inventar una prioridad; filtrable en Excel | Si necesita "un" vencimiento para decidir (p. ej. a qué cuota aplicar el saldo), la lista no alcanza | Mismo SP |
| Alternativa si la necesidad es aplicar/gestionar el saldo por solicitud | Una fila por saldo y solicitud activa (o un detalle aparte), con producto y vencimiento | Duplica el saldo en el Excel (sumas infladas) si no se aclara | Mismo SP |
| Sin desarrollo | Consultar el vencimiento por cliente en Consulta de Mostrador | Manual, cliente por cliente: es lo que hoy quieren evitar | — |

## Mensaje al cliente
> Hola Diego, entendemos que en el informe de Saldos a Favor Clientes necesitan ver el tipo de
> vencimiento del cliente, el mismo dato que aparece como "Vencimiento de la Solicitud" en la Consulta
> de Mostrador, para no tener que buscarlo cliente por cliente.
>
> Antes de agregarlo queremos confirmar dos puntos, porque ese dato pertenece a cada solicitud (producto
> contratado) y el saldo a favor pertenece al cliente. Revisando sus datos, varios clientes con saldo a
> favor tienen más de una solicitud, con vencimientos distintos (por ejemplo, una en "Vencimiento 2" y
> otra en "Vencimiento 4"), y otros no tienen ninguna.
>
> 1. ¿Para qué van a usar el vencimiento en este informe? (por ejemplo: agrupar a quién aplicarle el
>    saldo en la próxima cuota, programar devoluciones, otro)
> 2. Si el cliente tiene varias solicitudes con vencimientos distintos, ¿les sirve ver todos juntos en
>    la misma celda ("Vencimiento 2 - Vencimiento 4")?
> 3. ¿Deben considerarse solo las solicitudes activas, o también las dadas de baja?

## Respuesta del cliente (2026-11-05, vía el desarrollador)
> "Si un cliente tiene varias solicitudes deben aparecer en registros diferentes. Si tiene dos
> solicitudes debe aparecer dos registros."

→ Alternativa confirmada: **una fila por saldo a favor y solicitud**. Impacto en `plenitud-test` (950
saldos abiertos hoy): 1443 filas contando todas las solicitudes, 990 solo activas (máx. 14 solicitudes
en un cliente). Sigue abierto:
- Activas o todas (pregunta 3).
- Clientes sin solicitud (129): se asume que siguen apareciendo con una fila y vencimiento vacío.
- Montos repetidos: `MONTO`/`SALDO` se duplican por fila e inflan las sumas del Excel.
- Identificar la solicitud en cada fila (nro./producto); si no, dos filas con el mismo tipo quedan
  idénticas.
- Para qué lo usan (pregunta 1): no respondida, ya no bloquea el diseño.

## Segunda respuesta del cliente (2026-11-05) — reemplaza a la anterior
> "Entonces siendo así en la casilla vencimiento pongámoslo como dices ambos vencimientos en el mismo
> campo. Un solo Registro."

→ **Alternativa confirmada: la recomendada.** Un registro por saldo a favor (sin cambios en la cantidad
de filas) y una columna `VENCIMIENTO` con la lista sin repetir de tipos de vencimiento de las
solicitudes del cliente (p. ej. "Vencimiento 1 - Vencimiento 2"), vacía si no tiene solicitudes. Quedan
descartados la fila por solicitud y los problemas de montos repetidos.

## Exploración: vincular el saldo con la solicitud de origen (2026-11-05) — descartado
No hay vínculo en el modelo: `SALDOS_A_FAVOR` no guarda la solicitud y los ~50 procesos que lo cargan
(p. ej. `PROC_INSERT_COBRO_CUOTA_PER`, `PROC_PROCESAR_RECAU_ACUM_XFIL`, recaudos Efecty) registran solo
el cliente. De 950 saldos abiertos, solo 3 se atan a una solicitud (vía `CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO`);
`COMPROBANTES.COD_CONFIGURACION`, `WEBSERVICE_EFECTY`, emisiones de débito/CBU y `HIST_ARCHIVO_RAPIPAGO`
(solo créditos) no aportan. **Decisión del desarrollador: opción A** (lista de tipos de las solicitudes
del cliente, calculada en `PROC_SALDOS_FAVOR`).

## Alcance cerrado (2026-11-05, decisión del desarrollador)
Opción A **solo con solicitudes activas** (`ESTADOS_DEUDAS.ACTIVA = 1`, mismo criterio que
`ESTADO_CLIENTE`): columna `VENCIMIENTO` = lista sin repetir de `TIPOS_VENCIMIENTOS.DESCRIPCION` de las
solicitudes activas del cliente; vacía si no tiene ninguna activa. En `plenitud-test`: 7 clientes con
más de un tipo (todos "Vencimiento 1 - Vencimiento 2"); quedan vacíos los 129 sin solicitud y los 382
con solo solicitudes inactivas.

## Pendiente
- Siguiente paso: `jkmate-propose` (cambio en `PROC_SALDOS_FAVOR`, script en
  `db-scripts/saldos_favor_clientes/pendientes/`). Con la respuesta, marcar la alternativa
  confirmada y seguir con `jkmate-explore` / `jkmate-propose` (cambio en `PROC_SALDOS_FAVOR`, con
  script en `db-scripts/saldos_favor_clientes/pendientes/`).
- Desarrollador: decidir si publicar el mensaje en el ticket (visible al cliente).
