# Ticket 75235 / Tarea 6653 — Categoría 2026 ("Prueba de Cobranza") en Contactos de cobranza

Tarea 5.1 del change `amo-consultageneralcliente-contactos-cobranza-usuario-agenda`. Verificado el
2026-11-11 en la base `JARDINESTEPICTEST` (127.0.0.1, la que usa la app de Tepic en 192.168.70.19:7100), con el
cliente LOYA GUZMAN FIDEL ALEJANDRO.

## Pregunta

En el análisis de la tarea #6622, la categoría 2026 tenía 0 de 24 mensajes con `COD_EVENTO`: ¿había una
segunda causa además del código 0 de GESTION DE COBRANZA?

## Resultado

No hay una causa propia de la categoría 2026. Lo que impedía vincular agenda era común a todas las
categorías y queda resuelto por este change:

- Webservice `PROC_GRABAR_MENSAJE_EVENTO` con `FECHA_EVENTO`/`FECHA_HASTA` en VarChar 8: cualquier fecha
  `YYYY-MM-DD` llegaba cortada y el INSERT en `EVENTOS` fallaba (D7).
- `COD_GESTOR` del filtro de `AGENDA_CC` cargado con el nombre del gestor: con clientes con gestor, la consulta de
  agendas fallaba y el selector quedaba vacío (D9).

Evidencia en `MENSAJES_CLIENTES` del cliente:

| Mensaje | Fecha | Categoría | COD_EVENTO | Agenda | FECHA_HASTA |
|---|---|---|---|---|---|
| 7945 | 2026-11-11 07:44 | 2026 | 773 | 107 AGENDA SINDY | 2026-11-11 07:42 |
| 7944 | 2026-11-11 07:42 | 0 | 772 | 92 AGENDA ABRIL | 2026-11-11 07:42 |
| 6972 | 2026-10-29 13:07 | 2026 | 742 | 107 AGENDA SINDY | 2026-10-29 08:15 |

7944 y 7945 son las pruebas "Prueba tarea 6653 Tepic", grabadas con el formulario nuevo. El 6972 muestra que
la categoría 2026 ya podía vincularse a una agenda antes de este change, cuando el error no se cruzaba.

Las 7 agendas de la categoría 0 (`PROC_GET_AGENDA_EVENTOS_X_CAT(0, 246, NULL)`) son públicas y el selector
las lista por nombre.
