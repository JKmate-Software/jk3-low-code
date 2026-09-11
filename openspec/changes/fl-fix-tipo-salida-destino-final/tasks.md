## 1. Base de datos

- [ ] 1.1 Escribir el script en
  `db-scripts/salidas_funeraria/pendientes/renombrar-traslado-a-destino-final-salidas-fun-dia.sql`
  con el `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` actualizado: en el branch de salidas
  retiradas desde sala, reemplazar el literal `'Traslado' AS TIPO_SALIDA` por
  `'Destino Final' AS TIPO_SALIDA` (sin ninguna condición nueva), y actualizar el `ORDER BY` para
  que el `CASE` de agrupamiento compare contra `'Destino Final'` en vez de `'Traslado'` (ver
  `design.md` - Decisiones).
- [ ] 1.2 Mostrarle el script al desarrollador humano y esperar su confirmación explícita antes de
  ejecutarlo -- no correr DDL sin esa confirmación (regla dura de "Seguridad de datos" del
  `CLAUDE.md` raíz).
- [ ] 1.3 Tras la confirmación, ejecutar el script con la tool MCP `query_database` (o pedirle al
  desarrollador que lo corra manualmente si el agente no puede) y mover el archivo a
  `db-scripts/salidas_funeraria/aplicados/AAAAMMDD-renombrar-traslado-a-destino-final-salidas-fun-dia.sql`
  (prefijo de fecha del día en que se aplicó).

## 2. Testing automatizado (Playwright)

- [ ] 2.1 Actualizar `playwright/specs/salidasFuneraria.spec.js` para que el caso que antes
  esperaba el badge/texto "Traslado" en una salida retirada desde sala ahora espere "Destino
  Final", y que una salida de instalación siga mostrando "Instalación" sin cambios.
- [ ] 2.2 Ajustar el caso de orden agrupado para reflejar que el grupo se sigue llamando igual que
  antes en cuanto a comportamiento (retiro desde sala antes que instalación), solo que el literal
  esperado en las aserciones pasa de "Traslado" a "Destino Final", según el requirement modificado
  en `specs/salidas_funeraria/listado-salidas-dia-agrupado-responsive/spec.md`.

## 3. Verificación manual

- [ ] 3.1 Verificar visualmente en el dashboard `#salidasFunTV` (captura o descripción explícita
  del desarrollador) que las salidas retiradas desde sala ahora muestran el texto "Destino Final"
  en el badge, con el mismo estilo visual que tenían como "Traslado", y que las de instalación no
  cambiaron.
