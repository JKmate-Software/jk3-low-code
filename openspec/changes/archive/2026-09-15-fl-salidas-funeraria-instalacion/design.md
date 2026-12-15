## Context

Ver `proposal.md` - Why. `abm/salidasFunerariaInstalacion` (COD_PROCESO_SISTEMA 1125813954) existe vacío en la instancia; `abm/salidasFuneraria` (COD_PROCESO_SISTEMA 1125813951) es la pantalla origen a clonar, con su control HTMLBOX y evento `FORM_SCRIPTS` en `eventos/1125813951-FORM_SCRIPTS.js`, respaldado por el webservice `PROC_GET_SALIDAS_FUN_DIA` (DATASET_SQL).

## Goals / Non-Goals

**Goals:**
- Definir el nombre final del nuevo stored procedure dentro del límite de 31 caracteres de Firebird 3.
- Definir qué campo de `SERVICIO_SEPELIO` resuelve el destino "instalación" (ya decidido con el desarrollador).
- Definir el enfoque de clonado del HTMLBOX/JS para minimizar divergencia con `abm/salidasFuneraria`.

**Non-Goals:**
- No se diseña ningún cambio sobre `abm/salidasFuneraria` ni sobre `PROC_GET_SALIDAS_FUN_DIA`.
- No se define aquí el layout pixel-a-pixel del HTML (se clona tal cual, solo cambia el label/dato de la columna destino).

## Decisions

**Nombre del stored procedure: `PROC_GET_SALIDAS_FUN_DIA_INST` (no `_INSTALACION`).**
`PROC_GET_SALIDAS_FUN_DIA_INSTALACION` mide 36 caracteres, supera el límite de 31 de Firebird 3 (`firebird-conventions`). `PROC_GET_SALIDAS_FUN_DIA_INST` mide 29, dentro del límite, y mantiene el prefijo `PROC_GET_` (consulta simple) y el cuerpo `SALIDAS_FUN_DIA` idéntico al procedure origen, con el sufijo `_INST` como única diferencia — minimiza el diff conceptual entre ambos SPs.

**Campo de destino: `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (no `COD_INSTALADOR`).**
Confirmado explícitamente por el desarrollador durante esta propuesta. `COD_ENTIDAD_RET_INSTAL` (FK a `ENTIDADES`) representa la entidad de retiro de la instalación — el rol más análogo a "destino" que `COD_ENTIDAD_DESTINO` en el procedure origen (ambos son la entidad hacia/desde la que se mueve el extinto en esa etapa), a diferencia de `COD_INSTALADOR`, que identifica quién instala, no un lugar/destino.

**Estructura del SP: mismo patrón UNION ALL de dos ramas ("Cierre" / "Sin coordinación"), cambiando solo la resolución de `DESTINO`.**
`PROC_GET_SALIDAS_FUN_DIA_INST` replica exactamente la estructura de `PROC_GET_SALIDAS_FUN_DIA` (mismo filtro `FECHA_HORA_SALIDA_SALA`, mismas columnas de salida `HORA_SALIDA, TIPO_SALIDA, NOMBRE_EXTINTO, VEHICULO_EMPLEADO, ORIGEN, DESTINO, OBSERVACIONES_DEST_FINAL`), solo reemplazando el join `ENTIDADES` vía `COD_ENTIDAD_DESTINO` por el mismo join vía `COD_ENTIDAD_RET_INSTAL`. La rama "Sin coordinación" se copia sin cambios (no aplica destino/instalación en esa rama, según Fuera de alcance de `proposal.md`). Alternativa descartada: parametrizar un único SP con un flag "modo destino/instalación" — se descarta porque `proposal.md` prohíbe modificar `PROC_GET_SALIDAS_FUN_DIA`, y bifurcar su comportamiento con un parámetro nuevo violaría ese límite de alcance.

**Webservice: nombre idéntico al SP (`PROC_GET_SALIDAS_FUN_DIA_INST`), dado de alta con `crear_webservice_desde_procedure`.**
Sigue la convención de naming de `jk3-javascript-conventions` (webservice sin prefijo, igual al SP que expone) y usa el camino oficial idempotente del MCP en vez de armar el SQL a mano.

**Clonado del HTMLBOX/JS: copiar el HTML/CSS y el evento `FORM_SCRIPTS` de `abm/salidasFuneraria` tal cual, cambiando solo el nombre del webservice invocado y el label de la columna "Destino" → "Instalación" si el HTML trae ese texto fijo.**
El JS de `salidasFuneraria` ya contiene el badge `sf-badge--instalacion` y el valor `TIPO_SALIDA = "Instalación"` en `sfBadgeClase` (hoy código muerto porque el procedure origen nunca genera ese tipo), así que no se necesita tocar esa función — al consumir `PROC_GET_SALIDAS_FUN_DIA_INST` el dato de destino simplemente pasa a ser la instalación en la misma estructura de fila.

## Risks / Trade-offs

- [`COD_ENTIDAD_RET_INSTAL` puede venir nulo en servicios donde la instalación todavía no está coordinada] → Mitigación: mismo comportamiento que hoy tiene `COD_ENTIDAD_DESTINO` nulo en `PROC_GET_SALIDAS_FUN_DIA` (la rama "Cierre" ya tolera destino nulo); no se agrega manejo especial.
- [Divergencia futura entre `abm/salidasFuneraria` y `abm/salidasFunerariaInstalacion` si se edita uno sin el otro] → Mitigación: ninguna automática (son formularios independientes por diseño de esta tarea); queda como riesgo operativo a criterio del equipo, no se resuelve en este change.
