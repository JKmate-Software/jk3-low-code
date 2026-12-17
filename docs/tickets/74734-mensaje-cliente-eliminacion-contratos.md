# Ticket 74734 - Mensaje para el cliente (validación antes de implementar)

Change: `openspec/changes/rg-ticket-74734-baja-contratos-honduras`. Borrador para que el desarrollador
lo envíe por el ticket; no se publica desde el agente. Texto en Latin-1 (sin comillas curvas ni guiones
largos).

---

Hola, les contamos cómo va a funcionar la eliminación de contratos en la web, para que nos confirmen
antes de terminarla.

Se va a hacer desde el formulario Baja de Contratos. Para ustedes va a mostrar solo lo necesario:
se busca el contrato por cliente o por propuesta y se ven la descripción, la fecha, el estado y el tipo
de la propuesta. Después se eligen el nuevo estado de los lugares, el nuevo estado de la parcela, el
motivo de baja (solo si tienen motivos cargados) y una observación, que es obligatoria.

Antes de eliminar, el sistema revisa que el contrato no tenga inhumaciones, títulos vigentes ni cuotas
pagadas. Si tiene alguno, no deja eliminarlo y muestra el motivo. En la versión de escritorio estos
controles no estaban frenando la eliminación; en la web sí la van a frenar.

Al confirmar, igual que hoy en escritorio: los lugares y la parcela quedan en los estados elegidos y
dejan de figurar como vendidos, y el contrato se elimina. Los planes de venta y créditos no se tocan.

Como novedad, cada eliminación queda registrada con los datos del contrato, sus titulares, la parcela y
los lugares, quién la hizo, cuándo, el motivo y la observación, para que se pueda consultar después
(por ejemplo, en una auditoría).

La pantalla web no muestra las grillas de configuraciones, planes de venta, créditos y clientes que
tiene la versión de escritorio.

¿Nos confirman que así les sirve?
