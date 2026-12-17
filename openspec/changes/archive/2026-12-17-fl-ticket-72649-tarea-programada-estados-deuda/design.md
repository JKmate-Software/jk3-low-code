# Design

## Context

Ver proposal.md (Why). Partimos de lo que ya existe:

- `PRV_ACT_EST_DEU_CONFIG_DIAS(P_COD_CONFIGURACION)`: selectable, privado, recalcula una solicitud.
- `PROC_ACT_EST_DEU_X_DIAS`: ejecutable, recorre todas en una transacción. Se mantiene para la
  primera corrida manual y para clientes chicos.
- Honduras corre `actualizar_estado_deuda_cuotas_per.bat` + `generar_script_cuotas_per.sql`
  (copias de referencia en `workspace/`, fuera de git). El generador usa `OUTPUT` para escribir
  `ejecutar_cuotas_periodicas.sql` con una línea
  `EXECUTE PROCEDURE PROC_ACT_EST_DEU_CUOPER_X_CODCF(<cod>); COMMIT;` por solicitud. En Honduras
  son unas 8.300.
- El `.bat` de Honduras tiene la base y el generador fijos.
- En DESARROLLO existen `PROC_ACT_EST_DEU_CUOPER_X_CODCF`, `PRV_ACT_EST_DEU_CONFIG_DIAS` y
  `PROC_ACT_EST_DEU_X_DIAS`. `PROC_ACT_EST_DEU_DIAS_X_CODCF` no existe.

## Goals / Non-Goals

**Goals:**
- Un único `.bat` para todos los clientes. Lo que cambia por cliente (qué solicitudes y qué SP) vive
  en su generador `.sql`.
- Una corrida que no se deshace entera por una solicitud con error, y que deja un log que permite
  ver hasta dónde llegó.

**Non-Goals:**
- Unificar las políticas de deuda de los clientes en un solo SP. Por ejemplo, un proxy por
  precompilador: cada cliente sigue con su SP.
- Instalar la tarea en un server. Eso lo hace el desarrollador con el README.
- Cambiar el `.bat` que hoy corre en Honduras. Lo migran cuando quieran, con el generador de
  Honduras de esta carpeta.

## Decisions

### SP público que envuelve al privado
`PROC_ACT_EST_DEU_DIAS_X_CODCF` sigue el patrón público → privado de las convenciones Firebird:
- valida `P_COD_CONFIGURACION` (vacío o inexistente) con `IF` y devuelve el contrato
  `RESULTADO`/`MENSAJE_ERROR`;
- delega en `PRV_ACT_EST_DEU_CONFIG_DIAS` sin `WHEN`, así un error de la base se propaga y queda
  en el log;
- es ejecutable (sin `SUSPEND`, con `EXIT`), para que la línea generada sea
  `EXECUTE PROCEDURE ...; COMMIT;`, igual que en Honduras.

Nombre de 29 caracteres (límite 31).

Alternativa descartada: llamar al privado con `SELECT ... FROM PRV_...`, porque rompe la convención
(un `PRV_` solo lo llama otro SP).

### El `.bat` controla dónde se escribe el script generado
El generador de Honduras escribe con `OUTPUT` a un nombre fijo. En el genérico, el `.bat` corre el
generador con `isql -o <archivo>`, y el generador solo tiene `SET HEADING OFF` y los `SELECT` que
producen líneas. Así:
- un generador nuevo no necesita saber rutas;
- cada corrida guarda su script en `logs\ejecutar_<generador>_<timestamp>.sql`, junto al log, para
  auditar qué se ejecutó.

El generador de Honduras de esta carpeta es su versión adaptada (sin `OUTPUT`).

Alternativa descartada: mantener `OUTPUT` dentro del generador, porque obliga a coordinar el nombre
de archivo entre el `.bat` y cada generador.

### Contrato del generador
Un `.sql` que, ejecutado por isql, imprime solo:
- líneas de SQL ejecutables, cada una con su `COMMIT;`;
- opcionalmente, al final, un `SELECT` de resumen para el log.

El de días de atraso reproduce el filtro de `PROC_ACT_EST_DEU_X_DIAS`:
`ESTADOS_DEUDAS.DIAS_VENCIDOS_DESDE IS NOT NULL AND CONFIG_CUOTAS_PERIODICAS.FECHA_BAJA IS NULL`.
Termina con un `SELECT` de cantidad de solicitudes vigentes por estado automático, para que el log
muestre cómo quedó la distribución.

### Parámetros, variables y salida del `.bat`
- Uso: `actualizar-estados-deuda.bat <base> <generador.sql>`. Los dos son obligatorios: sin base
  por defecto, para no correr por error contra otra base. El generador se busca en la carpeta
  del `.bat`.
- Variables:
  - `ISC_USER` (por defecto `SYSDBA`);
  - `ISC_PASSWORD` (obligatoria);
  - `JK_ISQL` (opcional; si no está, usa la ruta de Firebird 3);
  - `JK_LOG_DIAS` (opcional, por defecto 30).
- Charset `ISO8859_1`.
- Errores: el script generado no lleva `SET BAIL`, así isql sigue ante un error. El `.bat` busca
  `Statement failed` en el log (`-m` manda los errores al log y `-e` hace eco de cada sentencia).
- Códigos de salida:
  - 0: OK;
  - 1: no se pudo generar (falta variable, isql o generador, o el generador falló), y en ese
    caso no se ejecuta nada. Si el generador no produce ninguna línea, termina con 0 sin ejecutar
    ("nada para procesar");
  - 2: terminó con errores.
- Cada inicio y fin queda en `logs\corridas.log` (la tarea programada no guarda la consola).
- Al final borra los logs y scripts generados de más de `JK_LOG_DIAS` días con `forfiles`.

## Risks / Trade-offs

- **`RESULTADO = 0` no se detecta como error.** No es un error de la base y no aparece como
  `Statement failed`. → Solo pasa con un código inexistente. El generador toma los códigos de
  `CONFIG_CUOTAS_PERIODICAS` en el mismo momento, así que en la práctica no ocurre. Queda visible
  en el log.
- **Una corrida no es atómica.** Si se corta a mitad, quedan solicitudes recalculadas y otras no.
  → Es aceptable: la próxima corrida recalcula todas y el estado converge. El eco `-e` muestra la
  última procesada.
- **`ISC_PASSWORD` en una variable de entorno del server.** → Se define a nivel de la cuenta que
  ejecuta la tarea, nunca en el `.bat` ni en el repo. El README indica cómo.
- **Dos corridas superpuestas.** Una manual mientras corre la programada pueden chocar con
  conflictos de update en la misma solicitud. → Cada línea tiene su commit y un conflicto deja el
  error en el log. El README pide `schtasks` con una sola instancia, y que no se corra a mano
  mientras corre la programada.
- **El generador de Honduras puede quedar desfasado** de su `PROC_ACT_EST_DEU_CREDITO` si ese SP
  cambia el filtro. → Lo dice el encabezado del generador, como en el original.

## Migration Plan

1. DESARROLLO: aplicar `fl-72649-06-proc-act-est-deu-dias-x-codcf.sql` (jkmate-apply) y probar el
   `.bat` con los datos de prueba de `datos-prueba/fl-72649-estados-deuda-prueba.sql`.
2. Archivar y subir la migración (después de la 144).
3. Zunda, a mano:
   - aplicar las migraciones 144 y la nueva;
   - seguir `docs/despliegues/zunda/fl-72649-README.md`;
   - instalar la carpeta `tareas-programadas` en el server y crear el `schtasks`.

Rollback:
- deshabilitar o borrar la tarea programada (`schtasks /Delete`);
- `DROP PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF;`.

Los estados ya recalculados se revierten como indica el rollback del README de Zunda.
