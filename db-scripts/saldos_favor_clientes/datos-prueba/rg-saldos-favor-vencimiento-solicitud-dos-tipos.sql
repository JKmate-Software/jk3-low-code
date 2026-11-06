/*
  Change:     rg-saldos-favor-vencimiento-solicitud (Ticket JKmate #75200) -- tasks.md 6.1
  Objetivo:   que el cliente 470589 (ALY GONZALEZ) tenga dos solicitudes activas con tipos de vencimiento
              distintos, para verificar en DESARROLLO "Prueba 2 - prueba 1" en una sola fila.
  Estado previo (2026-11-05):
    - Solicitudes activas 639129 y 639152 del cliente 470589, ambas con COD_CONTRATO_SS = 6 (tipo 1 "prueba 1").
    - CONTRATOS_SS 4 ("PRUEBA"): COD_TIPO_VENCIMIENTO = 1, sin solicitudes que lo usen.
  Cambio:     el contrato 4 pasa al tipo 2 ("Prueba 2") y la solicitud 639152 pasa al contrato 4.
              No afecta a otros clientes: el contrato 4 no tenía solicitudes.
  Prueba:     abm/saldos_favor_clientes, rango 18/10/2024 - 23/10/2024 (4 saldos, todos del cliente 470589).
  Revertir:
    UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = 6 WHERE COD_CONFIGURACION = 639152;
    UPDATE CONTRATOS_SS SET COD_TIPO_VENCIMIENTO = 1 WHERE COD_CONTRATO_SS = 4;
*/

UPDATE CONTRATOS_SS SET COD_TIPO_VENCIMIENTO = 2 WHERE COD_CONTRATO_SS = 4;

UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = 4 WHERE COD_CONFIGURACION = 639152 AND COD_CLIENTE = 470589;
