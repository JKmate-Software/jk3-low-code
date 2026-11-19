# Validación de ticket #75098 — Ajuste en formulario CUENTAS X COBRAR PLENITUD

**Veredicto:** Pedido bien planteado — actualizado el 2026-11-16 tras verificar en PLENITUD_TEST: lo
que piden es `COMPROBANTES.OBSERVACIONES` (ver "Verificación en Plenitud"). Veredicto inicial:
Confirmar necesidad.

## Verificación en Plenitud (2026-11-16, PLENITUD_TEST, a mano por el desarrollador en SQLHammer)

- `PROC_CUENTAS_X_COBRAR_PLENITUD('2026-10-03', 5296921, 0, 0)` devuelve las mismas columnas que en
  DESARROLLO, **incluida CONCEPTO**, pero en las facturas viene **NULL**. Hoy el Excel ya trae la
  columna, vacía.
- En `COMPROBANTES` de ese cliente, `CONCEPTO` está NULL en las facturas y el texto que describe la
  factura está en **`OBSERVACIONES`** (p. ej. "Fallecida: ROSMIRA DEL SOCO…", "Fallecido: LUIS ALBERTO
  …"). Solo una NC trae texto en los dos campos ("NC A FE M14-6262 POR ERROR").
- Conclusión: "una columna de observaciones, la cual tenga el concepto de la factura" se refiere a
  `COMPROBANTES.OBSERVACIONES`, la misma columna "Observaciones" de Facturas Pendientes de Cobro. Se
  descarta la alternativa 2 (sin desarrollo) y se confirma la alternativa 3. El mensaje al cliente
  ya no hace falta.

- Cliente: PROTECCION PLENITUD INC — contacto Diego Quintana
- Formulario: Cuentas por Cobrar Plenitud (`111741623`, `abm/cuentas_por_cobrar_plenitud`)
- Asignado: Abril Ocampo (1117419) — sin tarea de desarrollador asociada
- Estado: EN TRÁMITE / EN GESTIÓN, prioridad BAJA. Sin adjuntos, sin respuestas posteriores.

## Pedido literal
> en el formulario de CUENTAS X COBRAR PLENITUD del modulo de ventas, adicionar cuando se lleve a
> excell una columna de observaciones, la cual tenga el concepto de la factura.
> NOTA: Este item lo tiene el formulario de FACTURAS PENDIENTES DE COBRO del modulo de ventas.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Agregar al Excel de Cuentas x Cobrar Plenitud "una columna de observaciones, la cual tenga el concepto de la factura". |
| **Solución implícita** | Sí: una columna más en la exportación, copiando lo que hace Facturas Pendientes de Cobro. |
| **Objetivo / necesidad** | No lo dice. Se infiere que quieren identificar de qué es cada factura pendiente (qué se facturó o a qué corresponde) al revisar la cartera en Excel. |
| **Contexto y motivo** | No informado (frecuencia, quién lo usa, para qué decisión). |
| **Reglas o restricciones citadas** | Ninguna. Cita como modelo el formulario Facturas Pendientes de Cobro. |
| **Apertura** | No deja la puerta abierta a otra solución, pero el pedido es acotado. |

## Señales de alerta

- **El pedido mezcla dos datos distintos**: dice "columna de **observaciones**" que tenga el
  "**concepto** de la factura". En el sistema son dos campos diferentes del comprobante
  (`COMPROBANTES.OBSERVACIONES`, BLOB de texto libre, y `COMPROBANTES.CONCEPTO`), y el formulario que
  citan como modelo exporta **las dos** columnas por separado ("Observaciones" y "Concepto"), además
  del detalle de artículos y sus observaciones. No está claro cuál de ellas es la que quieren.
- **El dato puede ya estar**: en DESARROLLO, `PROC_CUENTAS_X_COBRAR_PLENITUD` ya devuelve `CONCEPTO`
  y la exportación vuelca todas las columnas del procedure, así que el Excel ya trae una columna
  "CONCEPTO". Si en la base de Plenitud pasa lo mismo, lo que piden es muy probablemente el campo
  **Observaciones** (u otro dato), no el concepto.
- **Pide un dato sin decir para qué** (leve): no cambia el diseño mientras sea solo una columna más,
  pero sirve para saber si alcanza con el texto de la cabecera de la factura o necesitan el detalle de
  artículos (`DET_ARTICULO` / `DET_OBS` en el formulario modelo).

Señales descartadas: no habilita ni quita controles, no toca datos de cobranza (es solo lectura), no
reutiliza una columna existente y el procedure es exclusivo de este formulario de Plenitud (no cambia
el comportamiento para otros clientes).

## Verificación en el sistema

Constatado en DESARROLLO:

- **Exportación** (`BTNEXPORTAR_CLICK`): llama al webservice `PROC_CUENTAS_X_COBRAR_PLENITUD`
  (`SELECT * FROM PROC_CUENTAS_X_COBRAR_PLENITUD(@P_FECHA_CORTE, @P_COD_CLIENTE, @P_RESUMIDO,
  @P_CON_EDADES)`) y arma el Excel con `XLSX.utils.json_to_sheet(resultados)`: **todas** las columnas
  que devuelve el procedure salen en el Excel, con el nombre técnico como encabezado. Agregar una
  columna = agregar un parámetro de salida al procedure (sin tocar el JS).
- **Procedure** `PROC_CUENTAS_X_COBRAR_PLENITUD`: devuelve CLIENTE, NRO_DOCUMENTO, FECHA,
  FECHA_VENCIMIENTO, TIPO_COMPROBANTE, TALONARIO, NRO_COMPROBANTE, **CONCEPTO** (VARCHAR(100)), NETO,
  IVA, TOTAL, PAGADO, A_CUENTA, SALDO y códigos internos. Tiene tres bloques: comprobantes
  (`C.CONCEPTO`), movimientos de fondos sin imputar que luego se aplicaron (`M.CONCEPTO`) y
  movimientos sin imputar (`M.CONCEPTO`). Una columna OBSERVACIONES aplicaría a los tres bloques
  (en los movimientos de fondos habría que ver si existe un campo equivalente o va vacío).
- **Llamativo**: en DESARROLLO el procedure **ignora** `P_RESUMIDO` y `P_CON_EDADES` (los checks
  "Resumido" y "Con Edades" del formulario no cambian nada). Eso sugiere que la versión de la base de
  Plenitud es distinta de la de DESARROLLO.
- **Formulario modelo** Facturas pendientes de cobro (`111741540`): exporta las columnas visibles de
  `GRILLA_COMPROBANTES`, que trae por separado `OBSERVACIONES` (título "Observaciones",
  `COMPROBANTES.OBSERVACIONES`) y `CONCEPTO` (título "Concepto", `C.CONCEPTO`), vía `FACT_PEND_COBRO`.
  También expone `DET_ARTICULO` y `DET_OBS` (detalle de la factura).

Sin verificar:

- **La versión del procedure en la base de Plenitud** y si su Excel ya trae CONCEPTO:
  `firebird-clientes` falló al conectar en esta sesión y no hay copia en `databases/`. Es lo primero a
  revisar (`extract_ddl`/`RDB$PROCEDURE_SOURCE` con `base: "<alias Plenitud>"`).
- Qué cargan en la práctica en Concepto vs Observaciones las facturas de Plenitud (consulta de muestra
  en su base).

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| 1 | **Lo pedido tal cual**, interpretado como "agregar CONCEPTO" | Nada si el Excel ya trae CONCEPTO (como en DESARROLLO) | Entregar algo que ya existe y que el cliente vuelva a reclamar | Solo Plenitud |
| 2 | **Sin desarrollo**: mostrarle al cliente que la columna CONCEPTO ya sale en el Excel (si se confirma en su base) | El caso en que solo no la habían visto (encabezado técnico, al final de la hoja) | Ninguno | — |
| 3 ⭐ | **Agregar OBSERVACIONES** (`COMPROBANTES.OBSERVACIONES`, y su equivalente o vacío en los movimientos de fondos) como columna de salida del procedure, igual que en Facturas Pendientes de Cobro, previa confirmación del cliente con una factura de ejemplo | Lo que más probablemente piden, alineado con el formulario modelo | BLOB en la salida: castear a VARCHAR con un largo razonable para Excel; cambio de firma del procedure (verificar con `JKMT_DONDE_SE_USA` que solo lo use este webservice) | Solo Plenitud |
| 4 | Agregar también el detalle de la factura (artículos / observaciones del detalle, como `DET_ARTICULO`/`DET_OBS`) | El caso en que "concepto" signifique qué se facturó (ítems) | Más columnas y más costo de consulta; solo si lo piden | Solo Plenitud |

**Recomendada:** primero revisar el procedure en la base de Plenitud (interno, sin molestar al
cliente). Si su Excel ya trae CONCEPTO, mandar el mensaje de abajo para confirmar que lo que quieren es
el campo Observaciones (alternativa 3). Si no lo trae, el mensaje igual sirve para elegir entre
Concepto y Observaciones (o ambos).

## Mensaje al cliente

> Hola Diego, entendemos que, al bajar a Excel las Cuentas por Cobrar, necesitan ver junto a cada
> factura el texto que la describe, igual que en Facturas Pendientes de Cobro.
>
> En las facturas hay dos datos distintos que pueden cumplir esa función: el **Concepto** y las
> **Observaciones**, y Facturas Pendientes de Cobro muestra los dos en columnas separadas. Para no
> agregar un dato equivocado, ¿nos confirman lo siguiente?
>
> 1. ¿El dato que necesitan es el que aparece en la columna **Observaciones** o en la columna
>    **Concepto** de Facturas Pendientes de Cobro? (Si nos pasan el número de una factura de ejemplo
>    con el texto que esperan ver, mejor).
> 2. El Excel de Cuentas por Cobrar ya trae una columna "CONCEPTO": ¿es ese el dato que esperaban o
>    necesitan otro?
> 3. ¿Lo necesitan también para los cobros o anticipos sin imputar que aparecen en el listado, o solo
>    para las facturas y notas de crédito/débito?

(Ajustar la pregunta 2 según lo que se vea en la base de Plenitud: si su Excel no trae CONCEPTO,
quitarla.)

## Aplicación en Plenitud (2026-11-16)

- El desarrollador aplicó a mano en **PLENITUD_TEST** (servidor web 192.168.100.5:8090) el script de
  `db-scripts/cuentas_por_cobrar_plenitud/aplicados/20261116-proc_cuentas_x_cobrar_plenitud_observaciones.sql`.
  Después: `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` = 11006 (igual que DESARROLLO), HASH 821795258810027844
  (distinto del de DESARROLLO por charset).
- Verificado exportando sin cliente al 03/10/2026: `CONCEPTO` sigue vacío y `OBSERVACIONES` trae el
  texto de las facturas (p. ej. "Anula la NC-13442 que afecta la factura R22-30310...", "PAGO PENDIENTE
  POR FACTURAR DEL 31 DE OCTUBRE 2024").
- Esta aplicación queda fuera del circuito de `db-scripts/`. Al archivar, la migración sube el mismo
  `CREATE OR ALTER`: reaplicarlo es inocuo, pero ClienteFlutterMigraciones puede marcar conflicto de hash.
- Hallazgo aparte (no relacionado con el change): el buscador de clientes de ese entorno falla con
  `string right truncation, expected length 30, actual 100, At procedure 'PROC_GET_CLIENTES_FILTRO'
  line: 144`.

## Pendiente

- **Prueba en PLENITUD_TEST** (pedido del desarrollador, 2026-11-16): el change no se archiva hasta
  que lo prueben. Producción de Plenitud sigue sin el cambio; llega con la migración al archivar.

- ~~Revisar el procedure en la base de Plenitud~~: hecho el 2026-11-16 (trae CONCEPTO vacío; el texto
  está en OBSERVACIONES).
- ~~Cliente: confirmar el campo~~: resuelto con los datos, no hace falta preguntar.
- ~~Largo del CAST~~: en PLENITUD_TEST el máximo de `CHAR_LENGTH(COMPROBANTES.OBSERVACIONES)` es
  558. Propuesta: salida `OBSERVACIONES VARCHAR(1000)` con
  `CAST(SUBSTRING(C.OBSERVACIONES FROM 1 FOR 1000) AS VARCHAR(1000))`. El SUBSTRING evita un error de
  truncado si aparece un texto más largo.
- ~~Campo equivalente en movimientos~~: `MOVIMIENTOS_FONDOS` no tiene ningún campo `%OBSERV%`; en los
  dos bloques de movimientos sin imputar, OBSERVACIONES va NULL.
- Se agrega OBSERVACIONES como columna nueva, sin tocar CONCEPTO.
- **Las versiones del procedure son distintas** (2026-11-16): en PLENITUD_TEST el fuente de
  `PROC_CUENTAS_X_COBRAR_PLENITUD` tiene 9879 caracteres (hash 171472975070649188); en DESARROLLO
  tiene 4577 (hash 297155723202140260). Las columnas de salida coinciden, pero la lógica no: es
  **El script se arma sobre el fuente de Plenitud**, nunca sobre el de DESARROLLO. El fuente quedó en
  [75098-PROC_CUENTAS_X_COBRAR_PLENITUD-plenitud.sql](75098-PROC_CUENTAS_X_COBRAR_PLENITUD-plenitud.sql).

### Análisis del fuente de Plenitud

- **Tampoco usa `P_RESUMIDO` ni `P_CON_EDADES`** (la hipótesis de que ahí estaba esa lógica era
  incorrecta): los tildes del formulario no hacen nada en ninguna de las dos bases.
- Salida extra respecto de DESARROLLO: `COD_CONFIGURACION`.
- Bloques activos y de dónde sacar OBSERVACIONES en cada uno:

  | # | Bloque | Tabla | OBSERVACIONES |
  |---|---|---|---|
  | 1 | Facturas/NC/ND con crédito (CUOTAS) | `COMPROBANTES C`, con GROUP BY | Lookup en el `DO` por `COD_TALONARIO` + `NRO_COMPROBANTE` (como `FACT_PEND_COBRO`), para no meter el BLOB en el GROUP BY |
  | 2-3 | Movimientos sin imputar (versión DESARROLLO) | — | Comentados en Plenitud, no aplica |
  | 4 | Movimientos de fondos con saldo a favor | `MOVIMIENTOS_FONDOS M` | NULL (la tabla no tiene campo de observaciones) |
  | 5 | Comprobantes con saldo a favor | `COMPROBANTES M` | `M.OBSERVACIONES` directo (sin GROUP BY) |
  | 6 | Facturas de cuotas periódicas (`COD_CREDITO IS NULL`) | `COMPROBANTES C`, con GROUP BY | Lookup en el `DO`, igual que el bloque 1 |

- Los valores de salida se arrastran entre bloques (p. ej. `COD_MOVIMIENTO_FONDO` del bloque 4/5
  queda en las filas del bloque 6). OBSERVACIONES tiene que asignarse explícitamente en **cada**
  bloque (NULL en el 4) para no arrastrar el texto de una fila anterior.
- Los PLAN fijos se mantienen tal cual.
- Todos los índices de los PLAN y las columnas que usa (`COMPROBANTES.COD_CONFIGURACION`,
  `CUOTAS_PERIODICAS.EN_CONVENIO`, `SALDOS_A_FAVOR.COD_MOVIMIENTO_FONDO`, etc.) **existen en
  DESARROLLO**: la versión de Plenitud compila acá. Camino propuesto: el script de `pendientes/` es el
  fuente de Plenitud + OBSERVACIONES, con lo que DESARROLLO queda alineado con Plenitud; el `rollback/`
  guarda la versión actual de DESARROLLO.
- **Hallazgo fuera de alcance (posible bug existente)**: `FECHA_CORTE_1` solo se asignaba dentro del
  bloque comentado, así que en el bloque 4 vale NULL y `COALESCE(MR.FECHA, :FECHA_CORTE_1) >
  :P_FECHA_CORTE` da NULL cuando el movimiento no tiene reversión: esas filas no salen. No se toca
  sin confirmarlo con datos; anotarlo para el desarrollador.
- Al confirmar: `jkmate-explore` / `jkmate-propose` (cambio de salida del procedure; la diferencia de
  versión entre DESARROLLO y Plenitud hay que resolverla antes de escribir el SQL en `pendientes/`).
- Fuera de este ticket, para tenerlo en cuenta: el formulario carga `xlsx` desde
  `cdn.jsdelivr.net` sin versión fija y usa `alert()` en el error de la exportación.
