## 1. Script de base de datos

- [x] 1.1 Redactar el `ALTER PROCEDURE PROC_ANAL_CERT_PLENITUD` con los 6 predicados actualizados
      (`CONTAINING 'mascot'` → `(CONTAINING 'mascot' OR CONTAINING 'plenipet')` y
      `NOT CONTAINING 'mascot'` → `(NOT CONTAINING 'mascot' AND NOT CONTAINING 'plenipet')`, según
      `specs/proc_anal_cert_plenitud/filtro-planes-mascotas/spec.md`) en
      `db-scripts/PROC_ANAL_CERT_PLENITUD/pendientes/alter-proc-anal-cert-plenitud-plenipet.sql`,
      partiendo del DDL actual (`extract_ddl` sobre `PROC_ANAL_CERT_PLENITUD`) para no perder ningún
      otro campo/lógica de la procedure. Verificar completado: diffear el script contra el DDL
      original y confirmar que el único cambio son esos 6 predicados.
- [x] 1.2 El script queda en `pendientes/` a la espera de confirmación explícita del desarrollador
      antes de aplicarse (regla de seguridad de datos del repo) — no ejecutar el `ALTER PROCEDURE`
      sin esa confirmación.
      Confirmado por el desarrollador (Diego Medina) que ya ejecutó el `ALTER PROCEDURE` en
      `DESARROLLO` — verificado en frío con `extract_ddl` que el DDL vigente ya trae exactamente
      los 6 predicados actualizados. Script movido a
      `db-scripts/PROC_ANAL_CERT_PLENITUD/aplicados/20260915-alter-proc-anal-cert-plenitud-plenipet.sql`.

## 2. Verificación

- [x] 2.1 Verificación manual (no hay UI/formulario ni SP wrapper para cubrir con Playwright o
      Claude in Chrome — es lógica SQL interna de una procedure de análisis): una vez aplicado el
      script, ejecutar `PROC_ANAL_CERT_PLENITUD` contra un `COD_CONTRATO_SS` de prueba con al menos
      un plan adicional cuya `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` contenga `'plenipet'` (crear el
      dato de prueba si hace falta, ya que en `DESARROLLO` hoy no hay ningún plan con `'mascot'` ni
      `'plenipet'`) y confirmar con el desarrollador que:
      - `CANT_MASCOTAS`, `VLRMASCOSTAS` y (si `IMPORTE = 0`) `CANT_OBSQ_MASCOTAS` incluyen ese plan.
      - `COD_PLAN_SERVICIO_SOCIAL`, `CANT_PERSONAS` y `BASE_DESCUENTO` lo excluyen.
      - Ningún plan queda contado en ambos lados a la vez (repetir el caso con un contrato que
        combine un plan `'plenipet'` y un plan sin prefijo, para descartar doble conteo o huecos).
      Confirmado por el desarrollador: probó la procedure con datos reales en el entorno de
      "plenitud" (no en `DESARROLLO`, que no tiene planes `'mascot'`/`'plenipet'` cargados) y
      "funciona bien".
