# Validación de ticket #75236 — Error en eliminación de inhumados

**Veredicto:** Pedido bien planteado (es un error real; la corrección ya existe en DESARROLLO y no llegó a la base del cliente)

Cliente: Diolary S. A. (Mater Terra) · Contacto: Valeria Montossi · Base verificada: `mater-terra-test`
(`C:\JAKEMATE\BASE\URUMATERFIN.FDB`) · Formulario: `abm/eliminar_inhumacion` (COD_PROCESO_SISTEMA 111161038).

## Pedido literal
> "Hola, el error es que no cambia el estado, una vez eliminado el inhumado sigue como no disponible."

Único mensaje del cliente; sin adjuntos ni notas internas.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que al eliminar un inhumado el lugar deje de figurar "no disponible". |
| **Solución implícita** | Ninguna: reporta un problema, no propone una solución. |
| **Objetivo / necesidad** | Que, al borrar una inhumación (normalmente mal cargada), el lugar vuelva a quedar disponible para inhumar. |
| **Contexto y motivo** | Sin datos de frecuencia ni de por qué eliminan (se supone error de carga). |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación**: descartada. Se constató en el SP que el
  lugar no se actualiza nunca: es un error real.
- **Toca datos de auditoría / estado de parcelas**: aplica en parte. Corregir el SP afecta el estado de
  lugares y parcelas, y los casos ya eliminados quedaron inconsistentes (ver abajo).
- **Supone 1 a 1 lo que puede ser 1 a N**: aplica a la corrección, no al pedido. Un lugar puede tener
  varias inhumaciones (3.526 lugares con más de una, hasta 4), y la versión de DESARROLLO pasa el lugar
  a VENDIDA sin mirar si quedan otros inhumados en él.

## Verificación en el sistema

**Causa (mater-terra-test):**
- El botón `BTN_ELIMINAR` llama al webservice `PROC_ELIMINAR_INHUMACION` (con `PCOD_ESTADO_LUGAR`,
  `PCOD_PROPUESTA`, `PFORMULARIO`).
- El SP solo registra el mensaje en el servicio de sepelio, desvincula `SERVICIOS_SEPELIOS_EXTINTOS` y
  hace `DELETE FROM INHUMACION`. El `UPDATE LUGAR SET COD_ESTADO_LUGAR = ...` está **comentado**
  ("Resuelto por Formulario TFormEliminacionInhumacion", la pantalla de escritorio). En la web nadie lo
  hace.
- `LUGAR_INHUMACION` se borra por cascada (`FK_LUGAR_INHUMACION1`), pero `LUGAR.COD_ESTADO_LUGAR` queda
  en 3 (OCUPADA, `DISPONIBLE_INHUMAR = 0`). No hay trigger de borrado en `INHUMACION`, `LUGAR` ni
  `LUGAR_INHUMACION`.
- El parámetro `PCOD_ESTADO_LUGAR` que manda el formulario sale de `resultados2[0]` de `getLugaresParcela`,
  o sea del primer lugar de la parcela y no del lugar de la inhumación: el SP no lo usa, y no debería.

**DESARROLLO ya tiene una versión corregida** de `PROC_ELIMINAR_INHUMACION` (4.394 caracteres contra la
versión vieja del cliente). Además de lo anterior:
- Lee `CONFIGURACION_GENERAL` `ESTLUGVENT` / `ESTPARVENT` (devuelve error si faltan).
- Por cada lugar de la inhumación pone `COD_ESTADO_LUGAR = ESTLUGVENT` (VENDIDA).
- Si la parcela tenía una sola inhumación, pone la parcela en `ESTPARVENT`.
- Limpia `SERVICIO_SEPELIO` (fecha de inhumación, parcela, propuesta) y pasa los escaneos de
  `INHUMADOS_ESCANEOS` a `CLIENTES_ESCANEOS`.
- En mater-terra-test las macros ya están configuradas (`ESTLUGVENT = 2`, `ESTPARVENT = 2`). En DESARROLLO
  están en NULL, así que ahí el SP nuevo devuelve error: para probarlo hay que configurarlas.

**Detalles de la versión de DESARROLLO que conviene revisar antes de publicarla:**
1. Las dos ramas de `IF (:EXISTE = 1)` (contrato activo sobre el lugar) son idénticas: el lugar pasa a
   VENDIDA haya o no contrato. `PROC_EXHUMAR_INHUMADO` usa LIBRE (1) para alquileres y VENDIDA (2) si hay
   contrato activo de parcela.
2. No mira si quedan **otras inhumaciones en el mismo lugar**: si se elimina una de varias, el lugar
   pasaría a VENDIDA con un fallecido adentro.
3. `CANT_INHUMACIONES` se calcula con el `COD_PARCELA` del último lugar del FOR, y cuenta antes del
   DELETE (por eso compara con 1). Funciona si la inhumación ocupa una sola parcela.
4. No queda historial del cambio de estado de la parcela (`PROC_EXHUMAR_INHUMADO` inserta en
   `HIST_ESTADOS_PARCELAS`).

**Datos ya afectados (mater-terra-test):** 50.291 lugares en OCUPADA, de los cuales 5.952 no tienen
ninguna inhumación en `LUGAR_INHUMACION`. No todos vienen de este formulario (puede haber cargas
históricas o exhumaciones viejas), así que no se pueden atribuir sin más análisis.

**Aclaración (2026-11-03):** `mater-terra-test` es una copia de producción, no la base de testing del
cliente. El SP viejo y los conteos reflejan producción a la fecha de la copia.

**Sin verificar:** cuándo y por qué no se publicó la versión de DESARROLLO, y qué versión tiene la base
de testing del cliente.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| 1 | **Lo pedido tal cual**: publicar en el cliente la versión de DESARROLLO del SP | Lugar vuelve a VENDIDA y parcela a venta al eliminar | Puntos 1-4: deja VENDIDA un lugar que sigue con otro inhumado; estado fijo aunque sea alquiler | Todos los clientes que usan el SP compartido |
| 2 | **Sin desarrollo**: corrección de datos puntual por soporte (`ACTUALIZAR_ESTADO_LUGAR`) de los lugares que el cliente indique | Destraba los casos ya eliminados | No evita que vuelva a pasar | Solo los lugares corregidos |
| 3 ★ | **Recomendada**: publicar la versión de DESARROLLO corrigiendo los puntos 1-2 (solo cambiar el lugar si no le quedan otras inhumaciones y alinear el estado con `PROC_EXHUMAR_INHUMADO`), más la corrección de los casos ya eliminados que el cliente confirme | El error de fondo y los casos pendientes | Hay que probar con datos reales en DESARROLLO (configurar las macros) | SP compartido: revisar el impacto con `JKMT_DONDE_SE_USA` en la propuesta |

## Mensaje al cliente
No aplica (el pedido está bien planteado). Opcional, para definir el alcance de la corrección de datos:

> Hola Valeria, confirmamos el error: al eliminar una inhumación, el lugar no se libera y sigue figurando
> como ocupado. Ya estamos trabajando en la corrección. Para dejar bien también los casos anteriores:
> ¿nos pueden pasar los inhumados (o parcelas y lugares) que eliminaron y quedaron como no disponibles?
> ¿Al eliminarlos, esos lugares tienen que quedar como vendidos al titular de la parcela, o en algún caso
> deberían quedar libres (por ejemplo, alquileres)?

## Respuesta del cliente (2026-11-03, vía el desarrollador)
> "el caso que tenía ya lo modificó Iván / yo no hice mas bajas justamente porque quedaban mal / Tengo
> algún otro pendiente que podemos usar de prueba"

- **No hay casos previos que corregir**: el único lo corrigió Iván a mano. La alternativa 2 (corrección
  de datos) ya no hace falta, y los 5.952 lugares OCUPADA sin inhumación no vienen de este formulario.
  No se tocan en este ticket.
- Las bajas están frenadas hasta que salga la corrección: hay casos pendientes de eliminar.
- Ofrece un caso pendiente como prueba. **No debe eliminarlo todavía**: con el SP actual quedaría mal
  otra vez. Se le piden los datos para probar primero en mater-terra-test / DESARROLLO, y la baja real
  se hace con la corrección ya publicada, como validación final.

## Caso de prueba (datos de la cliente, verificado en mater-terra-test)
> "Nombre: Casabieja Montes de OcaEstefani Elizeth / Parcela B-09-09 / nivel 1 lugar 1 / Parcela vendida
> lugar ocupado pero por otro resto que tengo pendiente modificar lugar"

- Inhumación `COD_INHUMACION 11272` (nro. 5420, fecha 07/10/2014), parcela `COD_PARCELA 94517738`
  (legajo B-09-09, `COD_ESTADO 3`), propuesta 1233. No es exhumación ni reducción.
- **Ocupa dos lugares**: N1 L1 y N1 L2, los dos en OCUPADA (3). La cliente nombró solo N1 L1.
- La parcela tiene **otra inhumación vigente**: 3923, Regueira Latecki Daniel Luis (19/02/2025), en N3
  L1 a L6. Los lugares de N1 L3 a N2 L6 están en VENDIDA (2).
- Contrato 1233 activo (categoría Parcela, no alquiler), con `CONTRATOS_LUGAR` vigente en los 18
  lugares.
- No hay registros que frenen el DELETE: sin servicio de sepelio, escaneos, cremación, invitados,
  comprobantes externos, actividades ni prospectos.

**Resultado esperado con el SP corregido:** N1 L1 y N1 L2 pasan a VENDIDA (2), porque tienen contrato
activo y no es alquiler. La parcela queda como está, porque le queda la inhumación 3923, y N3 no cambia.
Cubre una inhumación de varios lugares y una parcela con otro inhumado. **No cubre** el caso de otra
inhumación en el mismo lugar: para eso hay que buscar otro caso o armarlo en DESARROLLO.

**Lectura de "por otro resto que tengo pendiente modificar lugar":** se entiende que N1 L1 lo ocupa en
realidad otro resto, que ella tiene que reubicar ahí después de eliminar esta carga. Falta confirmarlo,
porque cambia el orden: primero la baja y después la reubicación.

## Pendiente
- Cliente: confirmar la lectura del caso de prueba (quién ocupa N1 L1 y si después lo reubica ahí).
- Desarrollador: confirmar si se publica la versión de DESARROLLO tal cual o con los ajustes 1-2.
- Desarrollador: averiguar por qué la versión nueva no llegó a Mater Terra y si otras bases tienen la vieja.
