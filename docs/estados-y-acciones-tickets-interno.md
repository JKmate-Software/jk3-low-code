# Estados y acciones de tickets — estado actual y propuesta del equipo

**Fecha**: 2026-10-21
**Alcance**: `abm/misTicketsInterno`, `abm/dashboardTicketsInterno`, tablas `ESTADOS_RECLAMOS` /
`RESULTADOS_RECLAMOS`. Documento de referencia para el equipo — no reemplaza el change de OpenSpec
`flc-estados-accionables-tickets` (ver `openspec/changes/flc-estados-accionables-tickets/`), lo
complementa con una foto del estado real post-implementación y el gap contra la propuesta del
equipo.

## 1. Modelo de datos actual (2 niveles, ya separados)

El change `flc-estados-accionables-tickets` ya separó el concepto en dos tablas:

- **`ESTADOS_RECLAMOS.ESTADO`** — lo único que ve el cliente en el portal (`PROC_GET_INFO_TICKET_PORTAL`).
- **`RESULTADOS_RECLAMOS.DESCRIPCION`** — detalle interno, cuelga de un `ESTADO` (`COD_ESTADO_RECLAMO`).
  Visible para el operador en `misTicketsInterno` (columna **ACCION**, agregada en esta misma sesión)
  y en los badges de filtro.

Esta separación en dos tablas es exactamente la base estructural que pide el punto 1-2 de la
propuesta del equipo (abajo) — ya existe a nivel de modelo, falta ordenar **qué valor vive en cuál
tabla**.

## 2. Catálogo real, relevado el 2026-10-21

### ESTADOS_RECLAMOS (9 filas, 7 vivas + 2 legacy)

| Cód. | ESTADO (texto que ve el cliente) | Visible en filtro | Estado |
|---|---|---|---|
| 2 | EN TRÁMITE | Sí | Vivo |
| 3 | FINALIZADO | Sí | Vivo |
| 4 | INICIADO | No | **Legacy muerto** — ninguna alta nueva cae acá desde el fix de la macro `TICKINICI` (2026-10-21) |
| 5 | INICIADO Y EN TRÁMITE | No | **Legacy muerto** |
| 6 | PRESUPUESTO APROBADO | Sí | Vivo |
| 7 | AGENDADO | Sí | Vivo — **tiene el flag `EN_TRAMITE=1`** en la propia tabla, pese a mostrarse como ESTADO aparte (dato que respalda el punto 3 de la propuesta: ya está marcado internamente como un caso de "en trámite") |
| 8 | PENDIENTE DE CONFIRMACIÓN DEL CLIENTE | Sí | Vivo — nuevo de este change |
| 100 | CANCELADO | Sí | Vivo |
| 101 | PENDIENTE *(= "presupuesto pendiente aprobación" en el texto de negocio, el literal corto en la base es solo "PENDIENTE")* | Sí | Vivo — preexistente, no tocado por este change |

### RESULTADOS_RECLAMOS (19 filas), agrupados por ESTADO

| ESTADO | Resultados (acción interna) |
|---|---|
| EN TRÁMITE (2) | EN TRÁMITE *(legacy genérico)*, INICIADO *(legacy)*, INICIADO Y EN TRÁMITE *(legacy)*, A PRESUPUESTAR *(legacy)*, **PARA REVISAR**, **PARA AGENDAR**, **PARA ENVIAR PRESUPUESTO**, **EN GESTIÓN** *(catch-all)* |
| INICIADO (4) | PENDIENTE DE ANÁLISIS *(legacy)* |
| PRESUPUESTO APROBADO (6) | PRESUPUESTO APROBADO |
| AGENDADO (7) | AGENDADO |
| PENDIENTE (101) | PRESUPUESTO PENDIENTE APROBACIÓN |
| PENDIENTE DE CONFIRMACIÓN DEL CLIENTE (8) | PENDIENTE DE CONFIRMACIÓN DEL CLIENTE |
| FINALIZADO (3) | FINALIZADO OK, **A FACTURAR**, **FACTURADO**, CERRADO *(legacy)* |
| CANCELADO (100) | CANCELADO, PRESUPUESTO RECHAZADO |

Negrita = agregado por `flc-estados-accionables-tickets`. Los `legacy` no se pueden borrar
(Firebird no permite romper el historial de `DET_RECLAMOS_CLIENTES`) — quedan "vivos" en el catálogo
pero inalcanzables desde la UI actual.

## 3. Qué ya resuelve lo implementado hasta ahora

- **Separación estado-público / acción-interna**: ya existe a nivel de tabla (ver §1).
- **Badges dinámicos** (`misTicketsInterno`, `#contenedor-badges-estado`): catálogo de ESTADO
  consultado en vivo (`VISIBLE_FILTRO`), no hardcodeado — agregar/sacar un badge de ESTADO es un
  `UPDATE` de catálogo, no un deploy.
- **Columna ACCION** en la grilla: muestra el `RESULTADO` (ej. "Para revisar") debajo/al lado del
  badge de ESTADO ("En trámite"), para todos los estados.
- **Altas nuevas corregidas**: la macro `CONFIGURACION_GENERAL.TICKINICI` apuntaba al resultado
  legacy "INICIADO" — se corrigió a "PARA REVISAR" (bug encontrado y corregido en esta sesión,
  ticket real 74819 afectado).
- **Filtros calculados por fecha ya existen** como mecanismo: "Presupuesto +10 días sin respuesta"
  (`EST10DIAS`) y el flag `TIENE_AGENDA_ACTIVA`/`AGENDA_FECHA` no son valores cargados a mano, se
  derivan de fechas — alineado con el punto 3 de la propuesta del equipo, aunque "Agendado" **todavía
  también existe como ESTADO formal en paralelo** (duplicación conceptual, ver gap 2 abajo).

## 4. Propuesta del equipo (como se planteó, sin modificar)

1. **Congelar el estado público en 5 valores**: Nuevo, En trámite, Esperando su respuesta, Resuelto,
   Cerrado/Cancelado. Solo cambia si cambia el ciclo de vida real, no el proceso interno.
2. **Todo lo demás pasa a "próxima acción"** (catálogo que sí puede crecer): Para revisar, Para
   presupuestar, Para enviar presupuesto, Esperando aprobación, Para agendar, En desarrollo, A
   facturar, etc. Cada acción apunta a un estado; el operador solo elige la acción.
3. **Sacar lo calculado de los estados**: Agendado, Presupuesto +10 días y Sin movimiento se deducen
   de fechas — quedan como filtros/alertas, no como algo que alguien carga.
4. **"Sin movimiento" solo cuenta cuando la pelota es del equipo** — si el ticket está en "Esperando
   su respuesta", no debería sumar al contador.
5. **Migración con tabla de equivalencias**: cada resultado actual pasa a un par
   (estado, próxima acción); los tickets viejos se convierten en un solo proceso, sin tocarlos uno
   por uno.

> Condición explícita del equipo: **no** agregar la "próxima acción" sin reducir los estados actuales
> — hacerlo sumaría un campo más al desorden en vez de ordenarlo.

## 5. Gap: catálogo actual vs. propuesta (6 puntos, orden de impacto)

1. **No existe un ESTADO "Nuevo" distinto de "En trámite"**. Hoy un ticket recién creado y uno en
   "En gestión" hace semanas se ven idénticos a nivel ESTADO (`EN TRÁMITE` ambos) — solo se
   distinguen por la acción (`PARA REVISAR` vs `EN GESTIÓN`). Para el modelo de 5 estados, "Nuevo"
   necesitaría ser su propio `COD_ESTADO_RECLAMO`, no un resultado bajo `EN TRÁMITE`.
2. **`AGENDADO` y `PRESUPUESTO APROBADO` son ESTADOS propios, no acciones de "En trámite"**. El dato
   ya insinúa el cambio (`AGENDADO` tiene `EN_TRAMITE=1`), pero conviven como ESTADO completo en vez
   de resultado. Requeriría migrarlos a `RESULTADO` bajo `EN TRÁMITE`.
3. **Dos ESTADOS de "espera" separados hoy** (`PENDIENTE` = presupuesto pendiente de aprobación,
   `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`) — la propuesta del equipo sugiere "Esperando su
   respuesta" y "Resuelto" como dos cosas distintas, pero no especifica cuál es cuál. **Decisión
   abierta para el equipo**: ¿"Esperando su respuesta" = esperamos una decisión que bloquea el
   trabajo (aprobar/rechazar presupuesto) y "Resuelto" = ya está hecho, solo falta que el cliente lo
   confirme? Si es así, el mapeo sería `PENDIENTE → Esperando su respuesta`, `PENDIENTE DE
   CONFIRMACIÓN DEL CLIENTE → Resuelto`.
4. **`FINALIZADO` y `CANCELADO` son 2 ESTADOS separados** — se consolidarían en un único
   "Cerrado/Cancelado", con la distinción (y `A FACTURAR`/`FACTURADO`) bajando a nivel de resultado.
5. **"Sin movimiento" (`stat-sin-movimiento` en `misTicketsInterno`) no excluye a los tickets
   esperando al cliente** — cuenta todo ticket activo sin filtrar por de quién es el próximo paso.
   Es la causa más probable de que el número hoy sea alto (los ~1259 tickets migrados a `EN GESTIÓN`
   incluyen tickets que en realidad están esperando al cliente, no al equipo).
6. **Catálogo legacy sin tabla de equivalencias formal**: `INICIADO`, `INICIADO Y EN TRÁMITE`, `A
   PRESUPUESTAR`, `PENDIENTE DE ANÁLISIS`, `CERRADO` siguen en `RESULTADOS_RECLAMOS` sin remapear —
   serían las primeras filas de la tabla de equivalencias que pide el punto 5 de la propuesta.

## 6. Próximo paso sugerido

Este gap es un cambio de alcance real sobre el modelo de datos (reclasificar `AGENDADO`/`PRESUPUESTO
APROBADO` de ESTADO a RESULTADO, fusionar `FINALIZADO`/`CANCELADO`, decidir el mapeo del punto 3) —
no es un fix puntual como los de esta sesión. Una vez que el equipo resuelva las decisiones abiertas
del §5 (punto 3 sobre todo), correspondería un change de OpenSpec nuevo (`openspec-explore` →
`openspec-propose`) con la tabla de equivalencias completa como entregable central, en vez de
tocarlo ad-hoc.
