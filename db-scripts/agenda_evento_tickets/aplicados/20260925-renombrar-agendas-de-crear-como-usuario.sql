-- Change: flc-agendaeventotickets (seguimiento)
-- Alinea AGENDA_EVENTOS.NOMBRE con USUARIOS.NOMBRE para las agendas de usuarios DE_CREAR=1,
-- de forma que en el panel/combo de agendaEventoTickets se vea el nombre de la persona y no un
-- alias/apodo suelto.
--
-- Alcance decidido con el desarrollador (2026-09-25):
--   - Solo agendas cuyo dueno tiene USUARIOS.DE_CREAR = 1.
--   - Se excluyen los duenos con mas de una agenda propia (indistinguibles si se renombran igual):
--       COD_USUARIO = 22 ("Atencion Clientes Test") -> agendas COD_AGENDA_EVENTO 3, 4, 1001362.
--   - Se excluyen agendas de rol/funcion, no de una persona puntual:
--       COD_AGENDA_EVENTO = 10232 "ADMINISTRACION" (dueno: usuario "Administracion")
--       COD_AGENDA_EVENTO = 5    "RECORDATORIOS ADMINISTRACION" (dueno real: MARTA)
--   - Se excluye COD_AGENDA_EVENTO = 10131 "YANINA": USUARIOS.NOMBRE del dueno (COD_USUARIO=10131)
--     viene con basura ("\r\nSoporte Clientes", salto de linea al inicio y texto de rol, no de
--     persona) -- pedir al desarrollador que primero limpie USUARIOS.NOMBRE ahi si corresponde
--     renombrar tambien esta agenda.
--
-- Se identifica cada fila por COD_AGENDA_EVENTO (PK) para evitar tocar una agenda equivocada.

UPDATE AGENDA_EVENTOS SET NOMBRE = 'Andres Pelaez'     WHERE COD_AGENDA_EVENTO = 15169;  -- ANDRES JKMT
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Alejandro Costa'   WHERE COD_AGENDA_EVENTO = 10048;  -- Alejandro
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Bautista Rodriguez' WHERE COD_AGENDA_EVENTO = 1001363; -- BAUTISTAR
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Guerra Carolina'   WHERE COD_AGENDA_EVENTO = 10057;  -- Carolina
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Denis Encina'      WHERE COD_AGENDA_EVENTO = 15242;  -- DENISJK
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Abril Ocampo'      WHERE COD_AGENDA_EVENTO = 1001364; -- DEV-OCAMPOA
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Diego Medina'      WHERE COD_AGENDA_EVENTO = 15091;  -- DIEGO JKMT
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Franco Lehmann'    WHERE COD_AGENDA_EVENTO = 15128;  -- FRANCO
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Ivan Layus'        WHERE COD_AGENDA_EVENTO = 15228;  -- IVANLAYUS
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Jonnathan Gutierrez' WHERE COD_AGENDA_EVENTO = 10344; -- JONNATHAN
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Marcelo Jorge'     WHERE COD_AGENDA_EVENTO = 15017;  -- MJORGE
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Roberto Gomez'     WHERE COD_AGENDA_EVENTO = 15092;  -- ROBERTO JKMT
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Christian Lehmann' WHERE COD_AGENDA_EVENTO = 10047;  -- christian
UPDATE AGENDA_EVENTOS SET NOMBRE = 'Sebastian Flores'  WHERE COD_AGENDA_EVENTO = 10049;  -- sebastian
