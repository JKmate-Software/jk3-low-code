## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/detalleTicketInterno/pendientes/<nombre>.sql` con
      `ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL`, cambiando " te asigno el ticket #" (sin
      tilde) por " te asignó el ticket #" (con tilde) en sus dos ramas
      (`P_ES_COTIZACION_INTERNA = 0`/`NULL` y `= 1`), sin modificar ninguna otra lógica del
      procedure. Verificar comparando el DDL anterior (`extract_ddl`) contra el nuevo script:
      el único diff debe ser la tilde agregada en ambas ramas.

## 2. Testing automatizado (Playwright)

- [x] 2.1 No aplica un spec nuevo de Playwright: el cambio es puramente de texto dentro de un
      stored procedure ya cubierto funcionalmente por specs existentes de notificaciones de
      `detalleTicketInterno`/`portal_de_tickets`; no hay comportamiento nuevo que fijar en un
      spec versionado.

## 3. Verificación manual

- [x] 3.1 Tras aplicar el script (tarea 1.1, con confirmación del desarrollador), asignar un
      ticket a un usuario distinto desde el modal "Editar información" de
      `abm/detalleTicketInterno` y confirmar que la fila nueva en la campana y el toast BSNotify
      del destino muestran el nombre de quien asignó en negrita y el ticket como link azul
      clickeable (igual que "Evento de ticket agendado"). Repetir el mismo chequeo desde "Enviar
      cotización interna". Confirmación del desarrollador con captura de ambos casos.
- [x] 3.2 Confirmar que la notificación de "Evento de ticket agendado" (agendar) sigue
      funcionando igual que antes (no se rompe por este cambio). Confirmación del desarrollador.
