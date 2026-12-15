**Tarea JKmate:** #6946 -- Extender modelo de datos de prospectos para leads de Meta (Facebook/Instagram) y ampliar log de webhook

# Proposal

## Why

Los leads que llegan desde Meta (Facebook e Instagram) por webhook no tienen donde guardarse: hoy solo
existe `META_WEBHOOK_LOG` (`ID`, `FECHA`, `FIRMA`, `PAYLOAD`), que usa `PROC_META_VERIFICAR` para
registrar la verificacion del webhook. No hay forma de saber de que campania ni formulario viene un
prospecto, que respondio, ni en que estado y etapa de oportunidad esta. `PROSPECTOS` ya trae
`COD_FUENTE_LEAD`, `COD_OPORTUNIDAD_COMERCIAL`, `COD_ESTADO_OPORTUNIDAD` y `COD_ESTAPA_OPORTUNIDAD`
(con un error de tipeo en el nombre), pero ninguna tiene tabla de catalogo ni FK y las 306.737 filas
de DESARROLLO las tienen en `NULL`.

## What Changes

- `PROSPECTOS.COD_ESTAPA_OPORTUNIDAD` ya fue renombrada a `COD_ETAPA_OPORTUNIDAD` a mano en DESARROLLO
  (verificado el 2026-11-26, antes de aplicar este change). El change no repite el renombre: lo da por
  hecho y lo verifica. Ningun procedure, trigger ni vista de DESARROLLO referenciaba el nombre viejo.
- Crear los catalogos `FUENTES_LEAD` (con FACEBOOK e INSTAGRAM), `ESTADOS_OPORTUNIDAD`,
  `ETAPAS_OPORTUNIDAD` y `OPORTUNIDADES_COMERCIALES`, y agregar las FK de las cuatro columnas de
  oportunidad de `PROSPECTOS` contra ellos.
- Crear `PROSPECTOS_META` (una fila por lead de Meta: prospecto, fuente, `CAMPANIA_ID`,
  `NOMBRE_CAMPANIA`, `FORM_ID`) y `PROSPECTOS_META_RESPUESTAS` (N pares pregunta/respuesta por lead).
- Ampliar `META_WEBHOOK_LOG` con `COD_EVENTO`, `PAGE_ID` y `ESTADO` (RECIBIDO / PROCESADO / ERROR). La
  columna `FECHA` existente (default `CURRENT_TIMESTAMP`) cumple el rol de `fecha_recibido`: no se agrega
  una segunda.
- No cambia `PROC_META_VERIFICAR`: su `INSERT` sigue valido y las filas nuevas quedan con
  `ESTADO = 'RECIBIDO'`.

## Capabilities

### New Capabilities
- `prospectos/catalogos-oportunidad-prospecto`: catalogos de fuente de lead, estado y etapa de
  oportunidad y oportunidad comercial, referenciados por `PROSPECTOS` con FK.
- `prospectos/origen-meta-prospecto`: datos de origen Meta de un prospecto (fuente, campania,
  formulario) y las preguntas y respuestas del formulario.
- `prospectos/registro-eventos-webhook-meta`: registro de cada evento recibido del webhook de Meta, con
  evento, pagina y estado de procesamiento.

### Modified Capabilities
<!-- Ninguna: no hay specs previos de estos conceptos en openspec/specs/. -->

## Impact

- **Formularios / codigo**: ninguno. No se toca JS, `form.json` ni `form.html`. El renombre de la columna
  (ya hecho a mano) no lo usa ningun procedure, trigger ni vista; el JS de formularios y el SQL de browsers se revisa en
  la task 2.1 antes de aplicarlo.
- **Tools MCP**: ninguna de estructura de formulario. Los scripts los aplica `jkmate-apply` con
  `firebird-desarrollo` (o a mano), previa confirmacion.
- **Cambios de BD** (scripts en `db-scripts/prospectos/pendientes/`): 6 tablas nuevas con sus
  generadores y triggers, `ALTER` de `PROSPECTOS` (4 FK) y de `META_WEBHOOK_LOG` (3 columnas e indices).
  Los dos `ALTER` llevan rollback previo.
- **Consumidores por `JKMT_DONDE_SE_USA`**: no aplica, no se modifica ningun SP, webservice, browser ni
  reporte. `PROC_META_VERIFICAR` es el unico objeto que escribe en `META_WEBHOOK_LOG` y no cambia
  (riesgo BAJO: solo se agregan columnas con default).
- **Dependencias nuevas** en `dependencias.json`: ninguna.
- **Fuera de alcance**: procesar el payload y dar de alta el prospecto desde el webhook, pantallas, y
  migrar datos historicos.
