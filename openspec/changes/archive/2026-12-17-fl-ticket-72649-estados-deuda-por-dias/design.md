# Design

## Context

Ver proposal.md (Why). Estado actual relevante:

- `CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA` (FK `FK_CONFIG_CUOTAS_PERIODICAS` a `ESTADOS_DEUDAS`) es
  un dato persistido: lo leen la consulta mostrador (`CONSULTA_CO_TITULAR_CERT_WEB`), cobranzas,
  cartas, campañas y el reparto de gestores.
- `ESTADOS_DEUDAS` mezcla estados del ciclo de vida de la solicitud (ALTA MASIVA, A CONFIRMAR,
  RECHAZADA, ANULADO, BAJA...) con estados de mora. Los flags `ACTIVA`, `PERMITIR_IMPUTAR` y
  `DADO_DE_BAJA` cambian el comportamiento de otros procesos.
- `CANT_DIAS_VENCIDOS_CUO_PER(COD_CONFIGURACION, FECHA_HASTA)` ya devuelve los días desde el
  vencimiento de la cuota impaga más vieja (no anulada, sin pago ni rendición, respetando
  `SUSPENDIDO_HASTA`), 0 si no hay ninguna. Es genérico y existe igual en DESARROLLO y Zunda.
- Los recálculos existentes (`PROC_ACT_EST_DEU_CUOPER_X_CODCF`, `PROC_ACT_EST_DEU_CONFIG`,
  `PROC_ACT_EST_DEU_CUOPERIODICA`) asignan códigos fijos por cliente, y `PROC_ACTUALIZAR_EDO_Y_F` es un
  punto por empresa con las llamadas comentadas. Solo los llama `PROC_REPARTIR_GESTORES(_PREV)`.
- `CONFIG_CUOTAS_PERIODICAS` solo tiene triggers de inserción (`CRE_*`, `TR_CONFIG_CUOTAS_PER_ALTA`):
  un `UPDATE` del estado no dispara lógica adicional.
- `ESTADOS_DEUDAS` tiene el trigger `CRE_ESTADOS_DEUDAS` (BEFORE INSERT, generador
  `GEN_ESTADOS_DEUDAS`).

## Goals / Non-Goals

**Goals:**
- Regla de mora configurable por datos, la misma para todos los clientes.
- No cambiar nada en clientes que no carguen rangos.
- Validar la configuración en la base, para que valga desde el ABM y desde un script.

**Non-Goals:**
- Recalcular al imputar un cobro o al consultar: el estado se actualiza con la corrida programada (el
  atraso crece con el paso de los días sin ningún evento).
- Crear la tarea programada en el server del cliente (paso de instalación, documentado en el README de
  despliegue).
- Reemplazar o limpiar los SP viejos `PROC_ACT_EST_DEU_*` / `PROC_ACTUALIZAR_EDO_Y_F`.
- Estados de deuda de propuestas o créditos (`COD_ESTADO_DEUDA_PROPUESTA`/`_CREDITO`).

## Decisions

### 1. Rango en `ESTADOS_DEUDAS` en vez de tabla de reglas aparte
Dos columnas `INTEGER` nullable: `DIAS_VENCIDOS_DESDE` y `DIAS_VENCIDOS_HASTA`. "Automático" = `DESDE`
cargado; `HASTA` vacío = sin tope (evita números mágicos como 99999).
- Alternativa: tabla `REGLAS_ESTADOS_DEUDAS` (estado, desde, hasta). Más flexible (varios rangos por
  estado) pero suma un ABM nuevo y no hay un caso que lo pida.
- Alternativa: flag `AUTOMATICO` aparte. Redundante con `DESDE` no nulo.

### 2. Validación en trigger, no en JS del ABM
`ESTADOS_DEUDAS_BIU_RANGO` (BEFORE INSERT OR UPDATE) lanza `EX_ESTADO_DEUDA_RANGO_INVALIDO` con un
mensaje específico (`EXCEPTION ... 'texto'`, Firebird 3). Cubre ABM y scripts (BD-01: la lógica va en
la base). Solapamiento: existe otro estado (`COD_ESTADO_DEUDA <> NEW`) con
`DESDE_otro <= COALESCE(NEW.HASTA, infinito)` y `COALESCE(HASTA_otro, infinito) >= NEW.DESDE`. Como
"infinito" se usa `2147483647` solo dentro de la comparación.
- Alternativa: SP `PROC_VAL_` llamado desde `FORM_ONBEFOREINSERTRECORD`. Requiere webservice nuevo y no
  protege un `UPDATE` por script.

### 3. Dos SP: privado por solicitud + público masivo
- `PRV_ACT_EST_DEU_CONFIG_DIAS(P_COD_CONFIGURACION)` RETURNS `ACTUALIZADA SMALLINT`: precondición
  "estado actual automático" (la garantiza el llamador). Busca `FIRST 1` estado automático cuyo rango
  contiene los días y hace `UPDATE ... WHERE COD_ESTADO_DEUDA <> :nuevo`. Sin `WHEN ... DO`
  (convenciones). Reutilizable más adelante desde otros puntos (p. ej. al imputar).
- `PROC_ACT_EST_DEU_X_DIAS` sin parámetros, procedimiento **ejecutable** (sin `SUSPEND`) con `RETURNS
  (CANT_ACTUALIZADAS INTEGER, RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(500))`, para que la tarea
  programada lo corra con `EXECUTE PROCEDURE PROC_ACT_EST_DEU_X_DIAS;`. Recorre
  `CONFIG_CUOTAS_PERIODICAS` vigentes (`FECHA_BAJA IS NULL`) unidas a `ESTADOS_DEUDAS` con
  `DIAS_VENCIDOS_DESDE IS NOT NULL`.
- Nombres: siguen el prefijo existente `PROC_ACT_EST_DEU_*` para que se encuentren junto a los viejos;
  ambos ≤ 31 caracteres (`PRV_ACT_EST_DEU_CONFIG_DIAS` 27, `PROC_ACT_EST_DEU_X_DIAS` 23).
- Una sola transacción por corrida: si algo falla, se deshace todo y la tarea lo reintenta la noche
  siguiente.

### 4. ABM: INPUT INT sin clase numérica
Cantidades enteras de días: INPUT INT sin `jk_Numero` (excepción de CTRL-02 en
`docs/convenciones/preferencias-formularios.md`). Etiquetas "Días vencidos desde" / "Días vencidos
hasta", `RESPONSIVE` `col-md-3`. Sin eventos nuevos: el mensaje del trigger lo muestra el manejo de
errores del ABM.

### 5. Configuración de Zunda fuera de `db-scripts/`
Los scripts de `db-scripts/` se aplican solo en DESARROLLO. Los estados de Zunda (INSERT de 3 estados +
UPDATE del rango de AL DIA) van en `docs/despliegues/zunda/`, con un README que incluye el orden
(DDL por migraciones, luego configuración, luego tarea programada) y la consulta previa para ver
cuántas solicitudes cambian. Se usa `COD_ESTADO_DEUDA` del generador (sin códigos fijos) y se busca
AL DIA por código 1 confirmado en la copia local.

### 6. Prueba en DESARROLLO sin tocar el estado ACTIVO compartido
En DESARROLLO hay ~80.000 solicitudes, 11.771 en ACTIVO (1). El fixture de `datos-prueba/` crea
estados "PRUEBA 72649 ..." con rangos, pasa 3 solicitudes elegidas (una sin atraso, una con ~45 días,
una con más de 90) a "PRUEBA 72649 AL DIA" y guarda su estado original para la limpieza. Así el batch
solo toca esas 3.

## Risks / Trade-offs

- [El ABM puede no mostrar el texto de la excepción del trigger, solo un error genérico] → verificarlo
  en la prueba manual; si no lo muestra, sumar un `PROC_VAL_` y su llamada en
  `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` (ajuste de tasks con `jkmate-update`).
- [Duración de la corrida en bases grandes: un `CANT_DIAS_VENCIDOS_CUO_PER` por solicitud] → corre de
  noche; en Zunda son ~486 solicitudes. Medir en DESARROLLO con el fixture.
- [Un cliente carga rangos con huecos (p. ej. 1-30 y 61-90)] → las solicitudes en el hueco conservan su
  estado; es configuración del cliente, el spec lo define.
- [Los estados nuevos con flags distintos de AL DIA cambiarían cobranza/imputación] → el script de Zunda
  copia los flags de AL DIA; el README lo advierte para otros clientes.
- [`PROC_REPARTIR_GESTORES` sigue llamando a los SP viejos] → fuera de alcance; no se toca.

## Migration Plan

1. DESARROLLO: aplicar los scripts de `db-scripts/estados_deudas/pendientes/` (con ok, por
   `jkmate-apply`), probar con el fixture y limpiarlo.
2. Subir los DDL al repositorio central de migraciones al archivar (`jkmate-archive`).
3. Zunda: aplicar la migración, enviar `abm/estados_deudas` por VCS, correr el script de configuración
   de `docs/despliegues/zunda/` y crear la tarea programada (lo hace el desarrollador).
4. Rollback: borrar la tarea programada; los estados de Zunda se pueden dejar (sin la tarea no cambia
   nada) o volver las solicitudes a AL DIA con el `UPDATE` del README. Los objetos nuevos se quitan con
   los `DROP` del encabezado de cada script.
