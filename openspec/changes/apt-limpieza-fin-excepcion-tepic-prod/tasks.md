# Tasks

Base: **tepic-prod** (`firebird-clientes`, `base: "tepic-prod"`). Cada `DROP` lleva el ok puntual del
desarrollador y el parámetro `change: "apt-limpieza-fin-excepcion-tepic-prod"`. Lista:
[objetos-a-borrar.md](objetos-a-borrar.md).

## 1. Mientras dura la excepción

- [ ] 1.1 Cada change que deje un objeto descartable en tepic-prod lo agrega a "Confirmados" (o a
  "Candidatos") de `objetos-a-borrar.md`, con su origen y la condición para borrarlo. Verificación: al
  cerrar la excepción, la lista está revisada por el desarrollador.

## 2. Respaldo de alícuotas de NC (desde `apt-tarea-6957-ajuste-asientos-nc-dobles`, ex 0.2 y 0.3)

- [ ] 2.1 El área de NC reintenta el timbrado de las NC rechazadas del lote del 25/11/2026.
  Verificación: con la misma consulta de la exploración (`TIMBRADOS_XML_WS` con UUID), no queda
  ninguna NC del lote fechada el 25/11 sin timbrar por CFDI40119/40221. Si alguna sigue rechazada,
  revisar su XML.
- [ ] 2.2 Cuando todas estén timbradas, el desarrollador confirma y se borra el respaldo con
  `DROP TABLE TMP_NCD_ALI_3DEC_BKP` (paso 5 del script `tepic-prod-corregir-iva-alicuotas-3dec.sql`,
  con ok). Verificación: la tabla ya no figura en `RDB$RELATIONS`. Pasarla a "Borrados".
- [ ] 2.3 (ex 5.1 de 6957, base **tepic-isr**) Cuando la contadora confirme que tiene el Excel, borrar
  los `TMP_NCD_*` de la copia con el paso 99 de `tepic-test-01-regenerar-asientos-ncdobles.sql`
  (sección "tepic-isr" de `objetos-a-borrar.md`). Lo corre el desarrollador o el agente con su ok.
  Verificación: `RDB$RELATIONS`/`RDB$PROCEDURES` de tepic-isr ya no muestran `TMP_NCD_*`.

## 3. Objetos temporales del cruce ISR, DIOT y tarea 6933 (desde `apt-proc-consulta-isr-tepic`, ex 6.1)

Script: `openspec/changes/archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql`
(28 sentencias), con respaldo de `PROC_COBROS_ACT` en `99-rollback-proc-cobros-act.sql`, de la misma
carpeta. Objetos y condiciones: sección "Script `99-tmp-drop.sql`" de `objetos-a-borrar.md`.

- [ ] 3.1 Antes del drop: copiar `TMP_CRUCE_ISR_CORRIDAS` a
  `docs/explorations/isr-intelsis-cruce-importes-diferencias.md` y exportar `TMP_CUOTAS_INFLADAS`.
  Verificación: el documento tiene las corridas y el desarrollador confirma que tiene la exportación.
- [ ] 3.2 Confirmar las condiciones de los 3 objetos de la tarea 6933 (tasks 6.2 y 7.1 de
  `archive/2026-11-24-apt-tarea-6933-traslados-anticipos-duplicados`). Si no se cumplen, el grupo de
  3.3 son las primeras 25 sentencias y las 3 últimas quedan para después. Verificación: el desarrollador
  confirma qué grupo corre.
- [ ] 3.3 Revisar `get_dependencies` de `PROC_COBROS_ACT`, mostrar el grupo de sentencias y, con ok
  explícito, ejecutarlas en orden en tepic-prod, una por `execute-query` con
  `change: "apt-limpieza-fin-excepcion-tepic-prod"`, parando al primer error. Verificación:
  `RDB$RELATIONS`/`RDB$PROCEDURES` no devuelven ninguno de los objetos borrados. Pasarlos a "Borrados"
  con la fecha.

## 4. Cierre de la excepción

- [ ] 4.1 Revisar con el desarrollador los "Candidatos por confirmar": pasar a "Confirmados" los que
  se borran y quitar los que se quedan.
- [ ] 4.2 Para cada objeto confirmado que siga sin borrar, revisar dependencias (`get_dependencies` /
  `RDB$DEPENDENCIES`) y su condición. Mostrar el grupo de sentencias `DROP` y esperar el ok explícito.
- [ ] 4.3 Ejecutar los `DROP` en orden, una sentencia por llamada, parando al primer error. Cada
  objeto borrado pasa a "Borrados" con la fecha. Verificación: ninguno figura en
  `RDB$RELATIONS`/`RDB$PROCEDURES`.

## Testing

- **Testing automatizado (Playwright):** no aplica.
