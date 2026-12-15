-- Change: ba-detalle-ticket-titulo-empresa-badges
-- Motivo: PROC_GET_INFO_TICKET_PORTAL (usado por detalleTicket y detalleTicketInterno) no expone el
-- nombre de la empresa/cliente del ticket. detalleTicketInterno necesita mostrarlo debajo del
-- titulo. Se agrega NOMBRE_CLIENTE_TICKET via LEFT JOIN CLIENTES por COD_CLIENTE.
-- Cambio aditivo: agrega una columna nueva al RETURNS, no modifica ninguna columna existente ni el
-- WHERE. get_dependencies no muestra otros SPs/triggers/vistas que lo consuman (usedBy vacio); los
-- consumidores de la app (abm/agendaEvento, abm/agendaEventoTickets, abm/agendaEventoTicketsErr,
-- abm/emisioncomprobantev2, abm/pruebaAdjuntos) son riesgo BAJO porque solo agrega una columna de
-- salida, sin quitar/renombrar/alterar ninguna existente (ver proposal.md).

CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL (
    P_COD_RECLAMO INTEGER
)
RETURNS (
    COD_CLIENTE_TICKET INTEGER,
    ESTADO VARCHAR(50),
    PRIORIDAD VARCHAR(100),
    TIPO_TICKET VARCHAR(100),
    COD_USUARIO_ASIGNADO INTEGER,
    ASIGNADO_A VARCHAR(100),
    FECHA_CREACION TIMESTAMP,
    FECHA_ULTIMO_CAMBIO TIMESTAMP,
    TITULO_TICKET VARCHAR(200),
    TIPO_SISTEMA VARCHAR(6),
    CONTACTO VARCHAR(100),
    NOMBRE_PROCESO_SISTEMA VARCHAR(100),
    COD_ESTADO INTEGER,
    PEDIDO_NORMALIZADO BLOB SUB_TYPE TEXT,
    COD_PROCESO_SISTEMA INTEGER,
    NOMBRE_CLIENTE_TICKET VARCHAR(100)
)
AS
BEGIN
  SELECT FIRST 1
    ER.ESTADO,
    R.PRIORIDAD,
    D.COD_USUARIO_DESTINO,
    UD.ALIAS,
    R.FECHA_HORA,
    D.FECHA_ORDEN,
    R.TITULO,
    R.TIPO_SISTEMA,
    R.CONTACTO,
    PS.NOMBRE,
    R.COD_CLIENTE,
    ER.COD_ESTADO_RECLAMO,
    R.PEDIDO_NORMALIZADO,
    R.COD_PROCESO_SISTEMA,
    C.NOMBRE
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D
    ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  LEFT JOIN USUARIOS UD
    ON UD.COD_USUARIO = D.COD_USUARIO_DESTINO
  LEFT JOIN PROCESOS_SISTEMAS PS
    ON R.COD_PROCESO_SISTEMA = PS.COD_PROCESO_SISTEMA
  LEFT JOIN CLIENTES C
    ON C.COD_CLIENTE = R.COD_CLIENTE
  WHERE R.COD_RECLAMO = :P_COD_RECLAMO
    AND NOT EXISTS (
      SELECT 1
      FROM DET_RECLAMOS_CLIENTES D2
      WHERE D2.COD_RECLAMO = D.COD_RECLAMO
        AND (
             D2.FECHA_ORDEN > D.FECHA_ORDEN
          OR (
               D2.FECHA_ORDEN = D.FECHA_ORDEN
           AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE
             )
            )
    )
  INTO :ESTADO,
       :PRIORIDAD,
       :COD_USUARIO_ASIGNADO,
       :ASIGNADO_A,
       :FECHA_CREACION,
       :FECHA_ULTIMO_CAMBIO,
       :TITULO_TICKET,
       :TIPO_SISTEMA,
       :CONTACTO,
       :NOMBRE_PROCESO_SISTEMA,
       :COD_CLIENTE_TICKET,
       :COD_ESTADO,
       :PEDIDO_NORMALIZADO,
       :COD_PROCESO_SISTEMA,
       :NOMBRE_CLIENTE_TICKET;
  SUSPEND;
END
