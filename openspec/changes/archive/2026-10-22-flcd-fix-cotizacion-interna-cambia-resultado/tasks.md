## 1. Fix del stored procedure

- [x] 1.1 Aplicado `db-scripts/detalleTicketInterno/aplicados/20261022-flcd-fix-cotizacion-interna-resultado.sql`
  (`CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL`, misma firma, agrega la variable local
  `V_NUEVO_COD_RESULTADO_RECLAMO` y la resolución automática vía macro `COLENVPRES` cuando
  `P_ES_COTIZACION_INTERNA = 1` y no vino `P_NUEVO_COD_RESULTADO_RECLAMO` explícito — ver design.md
  D1/D2) en DESARROLLO vía `firebird-desarrollo`, confirmado con el desarrollador. Rollback en
  `db-scripts/detalleTicketInterno/rollback/20261022-flcd-fix-cotizacion-interna-resultado-rollback.sql`.
  Verificado releyendo `RDB$PROCEDURE_SOURCE` del procedure en DESARROLLO: contiene la nueva variable
  y el bloque de resolución automática.
- [x] 1.2 Confirmado en `CONFIGURACION_GENERAL`: macro `COLENVPRES` con `VALOR_ENTERO = 13` (PARA
  ENVIAR PRESUPUESTO).

## 2. Verificación manual

- [x] 2.1 Reproducir el caso reportado: desde `abm/detalleTicketInterno`, enviar una cotización
  interna (`enviarCotizacionInterna()`) sobre un ticket cuyo resultado actual NO sea ya "Para
  presupuestar"/"Para enviar presupuesto". Confirmar (captura o descripción explícita) que el ticket
  pasa a resultado PARA ENVIAR PRESUPUESTO y aparece en la bandeja "Para presupuestar" de
  `abm/misTicketsInterno` al refrescar. Confirmado por el desarrollador (2026-10-22): "ya validé y
  queda correcto".
- [x] 2.2 Confirmar que un cambio de resultado explícito (edición manual general del ticket, si existe
  un evento que pase `P_NUEVO_COD_RESULTADO_RECLAMO`) sigue aplicando el valor elegido tal cual, sin
  que la resolución automática de `COLENVPRES` lo pise. Confirmado por el desarrollador (2026-10-22).
- [x] 2.3 Confirmar que cambiar solo la prioridad o el tipo de sistema del ticket (sin
  `P_ES_COTIZACION_INTERNA = 1`) sigue sin tocar el resultado del ticket — mismo comportamiento que
  antes del fix. Confirmado por el desarrollador (2026-10-22).
- [ ] 2.4 Si se toma `abm/pruebaAdjuntos` en algún momento (no está en este checkout, ver proposal.md -
  Impact), confirmar que no pasa `P_ES_COTIZACION_INTERNA = 1` de forma que dispare la resolución
  automática sin que corresponda.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 `abm/detalleTicketInterno` ya está en `playwright/formularios.json` — el spec genérico
  `playwright/specs/_smoke.spec.js` lo cubre (abre el formulario y responde sus controles) sin
  necesidad de un spec dedicado. Correr `npm test -- -g "detalleTicketInterno"` después de aplicar el
  SQL para confirmar que el smoke sigue en verde — un verde no valida el comportamiento de negocio de
  la cotización interna (eso lo cubre la sección 2).
