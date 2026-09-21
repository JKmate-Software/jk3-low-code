-- Datos de prueba SOLO para verificacion manual (task 6.1 del change
-- amo-consultageneralcliente-tab-servicios-utilizados) -- no es un cambio de negocio, es carga de
-- filas para poder ver el tab "Servicios Utilizados" con contenido real en DESARROLLO (hoy
-- HIST_ARTICULOS_ADQUIRIDOS tiene 0 filas en esta instancia).
--
-- Cliente usado: COD_CLIENTE=28785 (ALVAREZ VDA. DE VELAZQUEZ MARTA ESTELA), el mismo que ya usan
-- los tests Playwright de este formulario (ver playwright/specs/consultageneralcliente.spec.js).
-- Tiene 2 propuestas reales asociadas: COD_PROPUESTA=490 y 825 (verificado via
-- CONTRATOS_CLIENTES/CONTRATOS/PROPUESTA). Se usa la 490 para el caso de doble rama.
--
-- NRO_HISTORIAL se autogenera (trigger BI ya existente, GEN_ID(GEN_HIST_ARTICULOS_ADQUIRIDOS,1)) --
-- no hace falta indicarlo. COD_TALONARIO/NRO_COMPROBANTE quedan NULL (nullable, sin necesidad de
-- referenciar un comprobante real). COD_PROPUESTA (distinto de COD_PROPUESTA_USO) queda NULL,
-- siguiendo la distribucion real medida en design.md.
--
-- Que deberia mostrar cada fila -- ver el mensaje que acompaña este script para el detalle
-- completo de que revisar en pantalla despues de cargar esto.

INSERT INTO HIST_ARTICULOS_ADQUIRIDOS
  (COD_USUARIO, COD_ARTICULO, COD_CLIENTE, FECHA, HORA, ALTA_BAJA, CANTIDAD, COD_PROPUESTA_USO, OBSERVACION)
VALUES
  (0, '5', 28785, '2026-01-10', 900, 'A', 3, NULL, NULL);
-- (A) Alta suelta, sin baja asociada -- prueba "servicios disponibles" con saldo simple.

INSERT INTO HIST_ARTICULOS_ADQUIRIDOS
  (COD_USUARIO, COD_ARTICULO, COD_CLIENTE, FECHA, HORA, ALTA_BAJA, CANTIDAD, COD_PROPUESTA_USO, OBSERVACION)
VALUES
  (0, 'SERVFUN', 28785, '2026-01-15', 1000, 'A', 2, NULL, NULL);
-- (B) Alta previa a la baja (C) -- para que el saldo disponible de SERVFUN quede en 1 (2-1), no
-- en -1.

INSERT INTO HIST_ARTICULOS_ADQUIRIDOS
  (COD_USUARIO, COD_ARTICULO, COD_CLIENTE, FECHA, HORA, ALTA_BAJA, CANTIDAD, COD_PROPUESTA_USO, OBSERVACION)
VALUES
  (0, 'SERVFUN', 28785, '2026-02-05', 1100, 'B', 1, NULL, 'Retiro de urna en sala velatoria');
-- (C) Baja propia del cliente, CON observacion -- prueba la rama "CLI:" de Utilizados con
-- OBSERVACION cargada.

INSERT INTO HIST_ARTICULOS_ADQUIRIDOS
  (COD_USUARIO, COD_ARTICULO, COD_CLIENTE, FECHA, HORA, ALTA_BAJA, CANTIDAD, COD_PROPUESTA_USO, OBSERVACION)
VALUES
  (0, 'SERVASPI', 28785, '2026-02-10', 1200, 'B', 1, NULL, NULL);
-- (D) Baja propia del cliente, SIN observacion (OBSERVACION NULL) -- prueba que "Reservado a" no
-- queda vacio igual (COALESCE en PROC_GET_SERV_UTIL_X_CLI_PROP).

INSERT INTO HIST_ARTICULOS_ADQUIRIDOS
  (COD_USUARIO, COD_ARTICULO, COD_CLIENTE, FECHA, HORA, ALTA_BAJA, CANTIDAD, COD_PROPUESTA_USO, OBSERVACION)
VALUES
  (0, 'SERVMIN', 28785, '2026-02-20', 1300, 'B', 1, 490, 'Uso en traslado de cortejo');
-- (E) Baja que cae en AMBAS ramas del UNION cuando se consulta COD_CLIENTE=28785 y
-- COD_PROPUESTA=490 (la propuesta 490 es del mismo cliente) -- prueba el caso de la fila
-- duplicada (task 6.1: "una fila que aparece dos veces, rama cliente y rama propuesta").
