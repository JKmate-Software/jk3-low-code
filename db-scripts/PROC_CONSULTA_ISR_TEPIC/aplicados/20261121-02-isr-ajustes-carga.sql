-- Change: apt-proc-consulta-isr-tepic | Task: 1.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-21
/*
  Base destino: tepic-prod (excepcion trabajo-en-tepic-prod). 1 sentencia corta (3.444 filas, lee
  TMP_ISR_AJUSTES por PK). Requiere ok del desarrollador. Necesita 01-isr-tablas.sql aplicado.
  Conserva OBSERVACIONES y FECHA_ALTA originales.
  Inverso: DELETE FROM ISR_AJUSTES WHERE EJERCICIO = 2025;
  Verificacion: SELECT CONCEPTO, COUNT(*), SUM(IMPORTE) FROM ISR_AJUSTES GROUP BY 1, igual que sobre
  TMP_ISR_AJUSTES (total 3.444).
*/

INSERT INTO ISR_AJUSTES (COD_CONTRATO, EJERCICIO, CONCEPTO, IMPORTE, OBSERVACIONES, FECHA_ALTA)
SELECT A.COD_CONTRATO, A.EJERCICIO, A.CONCEPTO, A.IMPORTE, A.OBSERVACIONES, A.FECHA_ALTA
FROM TMP_ISR_AJUSTES A;
