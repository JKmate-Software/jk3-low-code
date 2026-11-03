## 1. Respaldo y script de BD

- [ ] 1.1 Verificar que `db-scripts/eliminar_inhumacion/rollback/proc-eliminar-inhumacion-rollback.sql` coincide con el `PROC_ELIMINAR_INHUMACION` vigente en DESARROLLO (volver a correr `extract_ddl` de `jk3-DESARROLLO` y comparar). Si difiere, regenerarlo antes de seguir.
- [ ] 1.2 Aplicar `db-scripts/eliminar_inhumacion/pendientes/proc-eliminar-inhumacion.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Se verifica con `RDB$PROCEDURE_SOURCE CONTAINING 'CON_FALLECIDO'` y con los parámetros (`RDB$PROCEDURE_PARAMETERS`) iguales a los de antes: 5 de entrada, `RESULTADO` y `MENSAJE` de salida.

## 2. Pruebas en DESARROLLO

- [ ] 2.1 Sin macros configuradas (estado actual de DESARROLLO), ejecutar `SELECT * FROM PROC_ELIMINAR_INHUMACION(<cod_inhumacion real>, <usuario>, 0, 0, 'abm/eliminar_inhumacion')` antes de configurar las macros: el SP sale antes de borrar nada. Verificar que devuelve una fila con `RESULTADO = 0` y un mensaje sobre `ESTPARVENT`, y que la inhumación sigue existiendo.
- [ ] 2.2 Ejecutar `db-scripts/eliminar_inhumacion/datos-prueba/macros-estados-venta.sql` y verificar con un `SELECT` que `ESTLUGVENT = 2` y `ESTPARVENT = 2`.
- [ ] 2.3 Buscar en DESARROLLO, con `SELECT`, una inhumación vigente que ocupe varios lugares en OCUPADA, en una parcela con otra inhumación vigente (patrón de la 11272 de Mater Terra). Anotar el estado previo de sus lugares y de la parcela. Eliminarla desde `abm/eliminar_inhumacion` y verificar que sus lugares quedan en 2, que la parcela no cambia y que los lugares de la otra inhumación siguen en 3.
- [ ] 2.4 Buscar una inhumación que sea la única vigente de su parcela (en un estado con fallecido). Eliminarla y verificar que la parcela queda en 2 y que hay una fila nueva en `HIST_ESTADOS_PARCELAS` con la observación `Eliminacion de inhumacion <cod>`.
- [ ] 2.5 Si existe en DESARROLLO un lugar con dos inhumaciones vigentes, eliminar una y verificar que el lugar sigue en 3. Si no existe, dejarlo anotado como no probado en DESARROLLO.
- [ ] 2.6 Restaurar las macros si corresponde (limpieza del encabezado de `datos-prueba/macros-estados-venta.sql`) y registrar en este archivo los `COD_INHUMACION` usados.

## 3. Publicación en el cliente (manual, fuera de `db-scripts/`)

- [ ] 3.1 Entregar el script para que el desarrollador lo aplique a mano en la base de testing de Mater Terra, y avisar a la cliente que elimine ahí la inhumación 11272 (B-09-09). Se verifica con su confirmación: N1 L1 y N1 L2 en VENDIDA, la parcela sin cambios y el nivel 3 en OCUPADA.
- [ ] 3.2 Tras el ok de la cliente, el desarrollador publica en producción de Mater Terra y lo informa en el ticket #75236 (con confirmación antes de escribir en el ticket).
