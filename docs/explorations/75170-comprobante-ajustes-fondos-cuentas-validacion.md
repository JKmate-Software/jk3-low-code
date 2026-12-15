# Validación de ticket #75170 — Comprobante de Ajustes de Fondos No muestra las cuentas

**Veredicto:** **Bug confirmado, causa ubicada** (actualizado 2026-10-27 con consultas sobre
`MEDELLIN64`). Es un **despliegue incompleto**: en el cliente se instaló la versión nueva de
`CR_ComprobanteFondo` (la de DESARROLLO, que lee `CONS_MOVIMIENTO_DET.CODIGO`), pero
`CONS_MOVIMIENTO_DET` quedó en la versión vieja, que no devuelve `CODIGO`. Por eso el 20/10 el código
salía vacío. El "repetido" del 26/10 viene de 11 ediciones del reporte hechas en el cliente el 23/10.
Detalle en "Resultados en MEDELLIN64".

Cliente: FUNDACION PIA AUTONOMA CEMENTERIOS CAMPOS DE PAZ (contacto: Milton Ramirez). Pantalla:
"Ver Movimiento de Fondos WEB". Prioridad baja, agendado para 2026-10-26 15:00.

Formulario a analizar: **`abm/ver_movimientos_fondos`** (Low-Code, `COD_PROCESO_SISTEMA`
100841265). El legacy `WFormVerMovimientodeFondos.aspx` (9328) no se toca.

## Pedido literal
> El comprobante de los ajustes de fondos que se puede visualizar en ver movimientos de fondos no
> muestra o muestra los codigos de las cuentas de fondos repetidos pese a tener una cuenta diferente,
> su colaboración por favor para corregir.

Nota interna de soporte (2026-10-26): "Se consulta con Andres: tiene pinta de estar desactualizado."

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Corregir el comprobante de ajuste de fondos que se abre desde "Ver Movimiento de Fondos". |
| **Solución implícita** | No pide una solución: reporta un problema ("para corregir"). |
| **Objetivo / necesidad** | Que el comprobante del ajuste muestre el código de la cuenta de cada línea, para respaldar el movimiento (en el ejemplo, una reclasificación entre cuentas). |
| **Contexto y motivo** | Comprobantes de **ajustes**. Dos síntomas: el código no aparece, o aparece el mismo en líneas con cuentas distintas. No dice desde cuándo ni en cuántos casos. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No aplica. |

## Respuesta del cliente (2026-10-26)

> La meta es que salga el codigo de la cuenta contable. Porque hoy dia sale, pero repetido pese a
> tener dos cuentas diferentes.

Captura nueva (`workspace/imagen_milton.png`): **el mismo comprobante A-0001-00005047**, reimpreso el
26/10/2026. Ahora "Código" muestra **13050501 en las dos líneas** (CLIENTES NACIONALES, debe 214.500;
CENIZARIOS Y OSARIOS, haber 214.500). El 20/10 salía vacío: entre las dos impresiones cambió algo en
el cliente, posiblemente una actualización del SP o del reporte. Sin verificar quién la hizo.

Cuando dice "dos cuentas diferentes" se refiere a las **cuentas de fondos** (las dos descripciones).
El código que espera es el de la **cuenta contable**.

## Configuración del cliente (capturas de Milton, 2026-10-27)

`workspace/Observaciones Milton/` (capturas 1391–1404): ABM de Cuentas Fondos de producción
(`jakemate.camposdepaz.com.co:7000`) y SQLHammer sobre la base `MEDELLIN64`.

| Cuenta de fondos (NRO_REGISTRO) | Código fondos | Imputación contable (`CUENTAS.COD_CUENTA`) | `CUENTAS.CODIGO` | Imputación NIIF |
|---|---|---|---|---|
| CLIENTES NACIONALES (2667) | 13050501 | CLIENTES NACIONALES (2022) | **13050501** (1.3.01.01.01) | vacía |
| CLIENTES POR CENIZARIOS Y OSARIOS (1462) | 1475 | POR CENIZARIOS (761) | **13050502** (1.3.01.01.02) | vacía |

Conclusiones:
- Las cuentas contables son distintas: en la línea de CENIZARIOS Y OSARIOS el comprobante debería
  mostrar 13050502, y muestra 13050501. Es un **defecto del comprobante**, no de la configuración.
- 13050501 es el código de la línea anterior (CLIENTES NACIONALES): calza con la hipótesis de
  **valor arrastrado entre líneas** (`SELECT ... INTO` sin fila, que conserva la variable) en la
  versión de `CONS_MOVIMIENTO_DET` (o del reporte) que corre el cliente.
- No es el código de la cuenta de fondos: para CENIZARIOS sería 1475.
- La imputación NIIF está vacía en las dos: se descarta la confusión de plan contable.
- La consulta de Milton `CUENTAS WHERE COD_CUENTA=1475` mezcla el código de la cuenta de fondos con la
  clave de `CUENTAS`; no aporta.

## Señales de alerta

- ~~**Supone una relación 1 a 1 que es N a 1**~~: **descartada** (2026-10-27). Las dos cuentas de
  fondos tienen cuentas contables distintas. "Código" es la
  cuenta contable asociada a la cuenta de fondos (`CUENTAS_FONDOS.COD_CUENTA_CONTABLE`), y muchas
  cuentas de fondos comparten la misma. En DESARROLLO hay cuentas contables con 179, 104 y 101
  cuentas de fondos. Si CLIENTES NACIONALES y CENIZARIOS Y OSARIOS apuntan las dos a 13050501, el
  comprobante muestra el dato correcto. El concepto del ajuste ("RECLASIFICACION CTAS 13050501")
  sugiere justamente una reclasificación entre dos cuentas de fondos de la misma cuenta contable.
- ~~**Posible confusión de plan contable (NIF)**~~: **descartada** (2026-10-27): la imputación NIIF
  está vacía en las dos cuentas. Campos de Paz es de Colombia. `CUENTAS_FONDOS` tiene
  `COD_CUENTA_CONTABLE` y `COD_CUENTA_CONTABLE_NIF`, y `MOVIMIENTOS_FONDOS` genera
  `COD_ASIENTO_CONTABLE` y `COD_ASIENTO_CONTABLE_NIF`. El comprobante muestra solo la cuenta del plan
  no-NIF. Si el cliente compara contra el asiento NIF, las cuentas pueden diferir aunque en el plan
  local coincidan.

- **Reporta un error que podría ser otra interpretación**: descartada. La columna "Código" existe en
  el reporte y está pensada para el código de la cuenta: vacía o repetida es un defecto.
- ~~Indicio del video del ticket 75132 (cuenta contable compartida)~~: refutado por las capturas
  del 2026-10-27.
- ~~**El dato pedido puede tener más de un significado**~~: resuelto. El cliente quiere el código de
  la cuenta contable, y en su base `CUENTAS.CODIGO` ya trae el formato PUC (13050501).

## Verificación en el sistema

**Cadena de impresión (DESARROLLO):**
- En `abm/ver_movimientos_fondos`, el botón de impresión (evento 351614) llama a
  `PROC_GET_FORMATO_COMPROBANTE(COD_MOVIMIENTO_FONDO)` y abre el reporte que devuelve con
  `ReporteJKMT.stimulsoft`.
- `PROC_GET_FORMATO_COMPROBANTE` toma primero el formato del talonario
  (`FORMATOS_IMPRESION.REPORTE_JK3`). Si no hay, para un movimiento de fondos usa
  **`CR_ComprobanteFondo`** (10080110). La captura coincide con ese reporte: columnas
  Código / Detalle de pago / Beneficiario / NIT / Centro costo / Sucursal / Debe / Haber.
  Sin verificar: si el talonario A-0001 del cliente tiene configurado otro formato.
- En `CR_ComprobanteFondo`:
  - Código = `{CONS_MOVIMIENTO_DET.CODIGO}`; Detalle de pago = `{CONS_MOVIMIENTO_DET.DESCRIPCION}`.
  - Razón Social / NIT = `{CONS_MOVIMIENTO_ENCAB.BENEFICIARIO_CAB}` / `NRO_DOCUMENTO_CAB`.

**`CONS_MOVIMIENTO_DET` (DESARROLLO):**
- El código sale de `DET_MOVIMIENTOS_FONDOS → CUENTAS_FONDOS → CUENTAS` (`CU.CODIGO`), con INNER JOIN
  a la cuenta contable de la cuenta de fondos, dentro del mismo `FOR SELECT` de la línea. En la
  versión de DESARROLLO, cada línea trae su propio código.
- Prueba con el movimiento 1075051888 (reversión, 2 líneas): devuelve 278 y 259, distintos y
  correctos.
- **Defecto aparte encontrado en la misma prueba:** la línea BANCO ITAU CHEQUES (debe 150.000) sale
  dos veces: una con debe 0 / haber 150.000 (imputación por centro de costo) y otra con debe 150.000
  / haber **−150.000** (remanente). El reparto por centros de costo de
  `IMPUTACIONES_DET_FONDOS` no respeta el lado de la línea. El ticket no lo reporta y no se ve en la
  captura (sin centro de costo). Anotarlo para la exploración.

**Hipótesis de los dos síntomas:**
- Vacío y repetido son el patrón típico de Firebird cuando el código se lee con un `SELECT ... INTO`
  separado que no encuentra fila. La variable conserva el valor de la línea anterior (repetido) o
  queda nula en la primera (vacío). Calza con una versión del SP del cliente distinta de la de
  DESARROLLO, que es lo que sugiere la nota de soporte ("desactualizado").
- Otra causa posible: cuentas de fondos del cliente sin `COD_CUENTA_CONTABLE` o con `CUENTAS.CODIGO`
  nulo. Con la versión de DESARROLLO, la línea directamente no saldría (INNER JOIN), así que no
  explica la captura.

**`CONS_MOVIMIENTO_ENCAB` / `PROC_GET_NIT_DET_MOV_FONDOS` (DESARROLLO):**
- `CONS_MOVIMIENTO_ENCAB` hace `INNER JOIN CHEQUES` con el movimiento: un movimiento sin cheques no
  devuelve cabecera. Probado con 1075051888 (sin cheques): 0 filas. En DESARROLLO, un ajuste sin
  cheque imprimiría la cabecera vacía, lo contrario de la captura (que sí la muestra). Otro indicio
  de que el cliente tiene otra versión, y un posible bug en DESARROLLO.
- Razón Social / NIT repetidos ("24835227, 24835227"): `PROC_GET_NIT_DET_MOV_FONDOS`, si el
  movimiento no tiene cliente/proveedor en la cabecera, concatena el tercero de **cada** línea sin
  deduplicar. Es un defecto menor que el cliente no reporta. En DESARROLLO además deja una ", " final;
  en la captura no aparece, otra diferencia de versión.

**Lo que no se pudo verificar:**
- La base de Campos de Paz no está en el registro de `firebird-clientes` (`testing-caps` es EL JUNCO
  SERV SOCIALES). No se pudo ver el comprobante A-0001-00005047, sus cuentas, ni la versión de los SP
  y del reporte en el cliente.
- El formulario 100841265 está tomado por otro desarrollador (`COD_DESARROLLADOR` 111746): no se
  pudo montar en modo inspección. El evento se leyó por SQL.

**Captura** (`workspace/E2386FB608AC8E726A8E0253A90B5484.png`): comprobante A-0001-00005047,
20/10/2026, tipo AJUSTES, concepto "RECLASIFICACION CTAS 13050501". "Código" vacío en las 2 líneas;
las descripciones salen distintas (CLIENTES NACIONALES / CENIZARIOS Y OSARIOS). El síntoma
"repetido" no aparece en esta captura.

## Resultados en MEDELLIN64 (2026-10-27)

Consultas de solo lectura corridas por el desarrollador con SQLHammer sobre la base del cliente.

**Movimiento:** `COD_MOVIMIENTO_FONDO` 689487, talonario 1151, `A-0001-00005047`, 20/10/2026,
"RECLASIFICACION CTAS 13050501", total 214.500, tipo 1162, asiento 4870138, sin asiento NIF.

**Líneas (`DET_MOVIMIENTOS_FONDOS` + cuentas):**

| Cuenta fondos (`COD_CUENTA`) | Código fondos | Cuenta contable (`COD_CUENTA`) | `CUENTAS.CODIGO` | Debe | Haber |
|---|---|---|---|---|---|
| CLIENTES NACIONALES (2667) | 13050501 | CLIENTES NACIONALES (2022) | 13050501 | 214.500 | 0 |
| CENIZARIOS Y OSARIOS (**1541**) | 13050502 | POR CENIZARIOS (761) | 13050502 | 0 | 214.500 |

Corrección a la tabla de las capturas: la segunda línea usa la cuenta de fondos **1541**, no la 1462
(código 1475) que mostró Milton. La cuenta contable es la misma (761, 13050502). Los datos están bien:
cada línea tiene su cuenta contable.

**`CONS_MOVIMIENTO_DET(689487)` en el cliente:** devuelve las 2 líneas con DESCRIPCION, DEBE, HABER,
TERCERO_NOMBRE, TERCERO_DOCUMENTO, CENTRO_COSTO y SUCURSAL. **No tiene la columna `CODIGO`** (tampoco
`TOTAL_DEBE_FMT` ni `TOTAL_DEBE_MONTO_LETRAS`). La versión de DESARROLLO agrega
`INNER JOIN CUENTAS CU ON CF.COD_CUENTA_CONTABLE = CU.COD_CUENTA` y devuelve `CU.CODIGO`, más el
total formateado y en letras.

**Formato:** `PROC_GET_FORMATO_COMPROBANTE` devuelve `CR_ComprobanteFondo` (el default; el talonario
no tiene formato propio), destino Pantalla.

**`CR_ComprobanteFondo` en el cliente (`REPORTES_WEB`):**
- v1: fecha `0001-01-01` (importada), desarrollador 111749. `CONS_MOVIMIENTO_DET` en la posición
  51409 y `CODIGO` en la 14379: **idéntica a la v1 de DESARROLLO** (2026-10-15, 111749). Es la versión
  nueva, que pide `CONS_MOVIMIENTO_DET.CODIGO` a un SP que no lo tiene: código vacío (captura del
  20/10).
- v2 a v12: **11 ediciones el 2026-10-23** entre 07:47 y 09:21, sin desarrollador
  (`COD_DESARROLLADOR_MODIFICA` NULL, o sea, desde el diseñador en el cliente). Las posiciones bajan a
  50708 / 14124: alguien cambió el reporte. **Confirmado:** la columna Código (`Text18`, Guid
  `9e7c44e1cea24444b2079dd507bb9b74`) pasó de `{CONS_MOVIMIENTO_DET.CODIGO}` a
  `{PROC_GET_DATOS_MOVIMIENTO.CODIGO_CUENTA_FONDO}`. Ese es otro origen de datos (el de cheques del
  movimiento, por `PCOD_FILTRO`), ajeno a la banda del detalle: Stimulsoft muestra su fila actual,
  la primera, en todas las líneas. De ahí sale el 13050501 repetido (captura del 26/10). Además
  trae el código de la **cuenta de fondos**, no el contable; en este ajuste coinciden por casualidad.
- Largo del JSON: v1 116.851; v2 115.565 (−1.286); v3–v11 entre 114.060 y 115.575; v12 115.220
  (−1.631 respecto de la v1).
- **Diff v1 → v12** (JSON completo, 2026-10-27). `ReportCreated` pasa de `-0300` a `-0500`: se guardó
  con huso horario de Colombia, o sea, en el cliente.
  - *Diccionario* (re-sincronizado contra los SP del cliente): `CONS_MOVIMIENTO_DET` pierde `CODIGO`,
    `TOTAL_DEBE_FMT` y `TOTAL_DEBE_MONTO_LETRAS`; `CONS_MOVIMIENTO_ENCAB` pierde `MOTIVO_ANULACION`;
    `INFO_EMPRESA` pierde `FECHA_INICIO_ACTIVIDADES`; `wsConsReciboMovimientoDoc` pierde `IMPORTE_FMT`.
    Varios tipos pasan de String a Double/Int64. Ninguno de esos campos se usaba en la página, salvo
    `CODIGO`.
  - *Encabezado de página* (cambios a propósito): se quitan `{CONS_MOVIMIENTO_ENCAB.TALONARIO}` (Text8)
    y `{INFO_EMPRESA.DIRECCION}` (Text3 viejo); se agrega `{INFO_EMPRESA.SUCURSAL}` (Text3 nuevo);
    el CUIT pasa a `NIT.{INFO_EMPRESA.CUIT}`; se reacomodan el logo, la empresa, la fecha y el tipo.
  - *Encabezado de grupo:* se corre el concepto (Text51) y se agrega una línea horizontal
    (HorizontalLinePrimitive9).
  - *Detalle:* solo `Text18` (Código).
  - Pie, totales y cheques: sin cambios.
- Conclusión: las ediciones del 23/10 son una personalización del encabezado, más el parche de
  `Text18`. **No revertir a la v1**: se perderían. Corregir sobre la v12 solo `Text18` y la columna
  `CODIGO` del diccionario de `CONS_MOVIMIENTO_DET`.
- Ajeno al ticket: `Text30` usa `{CONS_MOVIMIENTO_DET.LEYENDA}`, que el SP no devuelve en ninguna
  versión (ni en DESARROLLO). La columna LEYENDA del comprobante nunca muestra nada.

**`CONS_MOVIMIENTO_ENCAB` en el cliente:** no hace `INNER JOIN CHEQUES` (DESARROLLO sí). **No llevar
la versión de DESARROLLO al cliente**: un ajuste sin cheque se quedaría sin cabecera.

**Causa:** el reporte nuevo se publicó en el cliente sin la versión nueva de `CONS_MOVIMIENTO_DET`.
La hipótesis del `SELECT ... INTO` que arrastra el valor queda descartada: el SP del cliente no lee el
código en ningún lado.

**Defectos de la versión de DESARROLLO de `CONS_MOVIMIENTO_DET`** (revisar antes de llevarla):
- `INNER JOIN CUENTAS`: una cuenta de fondos sin cuenta contable desaparece del comprobante. Usar
  `LEFT JOIN`.
- `TOTAL_DEBE_FMT` y `TOTAL_DEBE_MONTO_LETRAS` solo se calculan en la rama sin centro de costo. En la
  rama con centro de costo, `TOTAL_DEBE` suma `DEBE_CUENTA` en vez de `DEBE`.

## Alternativas

| Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|
| **Verificar primero en la base del cliente (recomendada)**: cuenta contable (y NIF) de las dos cuentas de fondos y asiento del movimiento 5047 | Decide si es un bug o la configuración correcta. | Ninguno; requiere registrar la base de Campos de Paz en `firebird-clientes`. |
| Sin desarrollo (si las dos comparten 13050501) | Explicarle al cliente que el comprobante muestra la cuenta contable de cada cuenta de fondos y que en este ajuste es la misma. Si alguna está mal asociada, corregir la cuenta de fondos (configuración). | Si la asociación está mal, los asientos anteriores de esa cuenta de fondos también lo están: avisarle. |
| Mostrar en el comprobante el código de la **cuenta de fondos** (`CUENTAS_FONDOS.CODIGO`) además del contable | Distingue líneas con la misma cuenta contable. | Cambia `CR_ComprobanteFondo` para todos los clientes que lo usan: agregar una columna, no reemplazar la actual. |
| Mostrar la cuenta del **asiento** generado (o la NIF) en vez de la asociada a la cuenta de fondos | Si el asiento usa otra cuenta (NIF o reglas contables), el comprobante refleja lo contabilizado. | Relación 1 a N entre línea y renglones de asiento; afecta a todos los clientes del reporte. Solo si el cliente confirma que compara contra el asiento. |
| Corregir el SP (código arrastrado entre líneas) | Si en la base del cliente las cuentas contables son distintas y el SP las pisa. | Comparar antes la versión del cliente con la de DESARROLLO (la cabecera de DESARROLLO exige cheque). |
| Defectos colaterales (cabecera sin cheque en DESARROLLO, tercero repetido, reparto por centro de costo con signo invertido) | Comprobante consistente. | Fuera del pedido: alcance aparte. |

## Mensaje al cliente
Primer borrador publicado/enviado a Milton: pregunta qué código esperan (respondido el 2026-10-26).
Las cuentas de fondos se confirmaron con sus capturas del 2026-10-27: no hace falta repreguntar.

Mensaje vigente (2026-10-27):

> Hola Milton, gracias por las capturas. Con ellas confirmamos el error: la cuenta de fondos
> CLIENTES NACIONALES está asociada a la cuenta contable 13050501 y CLIENTES POR CENIZARIOS Y
> OSARIOS a la 13050502, pero el comprobante A-0001-00005047 muestra 13050501 en las dos líneas. La
> configuración de sus cuentas está bien: el problema está en cómo el comprobante arma el código de
> cada línea. Vamos a revisar la versión que tienen instalada y les avisamos cuando esté corregido.

~~Borrador para la repregunta, solo si no se puede verificar en la base~~ (obsoleto: suponía cuenta
compartida):

> Gracias, Milton. El código de la columna sale de la cuenta contable que tiene asociada cada cuenta
> de fondos, y varias cuentas de fondos pueden compartir la misma cuenta contable. Para confirmar si
> en este caso es un error:
> 1. En el comprobante A-0001-00005047, ¿qué código contable debería salir en la línea "CENIZARIOS
>    Y OSARIOS"?
> 2. ¿Ese código lo ven en el asiento contable del ajuste? ¿En el de normas locales o en el NIIF?

## Pendiente
- **Corrección propuesta:** llevar al cliente `CONS_MOVIMIENTO_DET` de DESARROLLO (con `LEFT JOIN
  CUENTAS`). En `CR_ComprobanteFondo` del cliente, partir de la **v12** y cambiar solo `Text18` a
  `{CONS_MOVIMIENTO_DET.CODIGO}`, más la columna `CODIGO` en el diccionario; así se conserva la
  personalización del encabezado. `CONS_MOVIMIENTO_ENCAB` no se toca.
- Para la versión general de DESARROLLO: decidir si se incorpora algo de la personalización del cliente
  (sucursal, NIT) o queda como formato propio de Campos de Paz (desarrollador).
- ~~Conseguir de `MEDELLIN64` el código de los SP, el formato y la salida del detalle~~: hecho el
  2026-10-27 (ver "Resultados en MEDELLIN64").
- ~~Cuentas contables de CLIENTES NACIONALES y CENIZARIOS Y OSARIOS~~: 13050501 y 13050502, NIIF
  vacía (capturas del 2026-10-27).
- Registrar la base de testing de Campos de Paz en `firebird-clientes` (desarrollador). Con eso:
  comparar `CONS_MOVIMIENTO_DET`, `CONS_MOVIMIENTO_ENCAB`, `PROC_GET_NIT_DET_MOV_FONDOS` y el JSON de
  `CR_ComprobanteFondo` contra DESARROLLO; revisar el formato del talonario A-0001 y las cuentas del
  comprobante 5047.
- Confirmar con Andrés la versión vigente y si el `INNER JOIN CHEQUES` de `CONS_MOVIMIENTO_ENCAB` en
  DESARROLLO es intencional (desarrollador).
- ~~Confirmar qué código esperan ver~~: el de la cuenta contable (cliente, 2026-10-26).
- ~~Conseguir un ejemplo del síntoma "repetido"~~: es el mismo 5047, reimpreso el 26/10.
- En la base del cliente: `COD_CUENTA_CONTABLE` y `COD_CUENTA_CONTABLE_NIF` de las cuentas de
  fondos CLIENTES NACIONALES y CENIZARIOS Y OSARIOS, y los renglones de `COD_ASIENTO_CONTABLE` /
  `COD_ASIENTO_CONTABLE_NIF` del movimiento 5047 (desarrollador). Decide entre bug y configuración.
- Averiguar quién cambió el comprobante del cliente entre el 20/10 (código vacío) y el 26/10
  (código repetido) (desarrollador / Andrés).
