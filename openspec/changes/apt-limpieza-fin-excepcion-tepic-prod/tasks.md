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

## 3. Cierre de la excepción

- [ ] 3.1 Revisar con el desarrollador los "Candidatos por confirmar": pasar a "Confirmados" los que
  se borran y quitar los que se quedan.
- [ ] 3.2 Para cada objeto confirmado, revisar dependencias (`get_dependencies` / `RDB$DEPENDENCIES`)
  y su condición. Mostrar el grupo de sentencias `DROP` y esperar el ok explícito.
- [ ] 3.3 Ejecutar los `DROP` en orden, una sentencia por llamada, parando al primer error. Cada
  objeto borrado pasa a "Borrados" con la fecha. Verificación: ninguno figura en
  `RDB$RELATIONS`/`RDB$PROCEDURES`.

## Testing

- **Testing automatizado (Playwright):** no aplica.
