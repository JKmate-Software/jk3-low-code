## 1. Respaldo (rollback) antes de modificar objetos existentes

- [x] 1.1 Confirmar que el DDL actual de `PROC_RECOTIZAR_ART_COBERTURA` está respaldado en
      `db-scripts/facturacion_serv_sepelio/rollback/proc-recotizar-art-cobertura-agrega-fecha-rollback.sql`
      (ya extraído con `extract_ddl` durante la propuesta).
- [x] 1.2 Confirmar que el DDL actual de `PROC_CREAR_FACT_DE_COBERTURA` está respaldado en
      `db-scripts/facturacion_serv_sepelio/rollback/proc-crear-fact-de-cobertura-pasa-fecha-rollback.sql`.
- [x] 1.3 Confirmar que el DDL actual de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` está respaldado en
      `db-scripts/facturacion_masiva/rollback/proc-fac-semi-fac-ser-sep-x-ent-recotiza-rollback.sql`.

## 2. PROC_RECOTIZAR_ART_COBERTURA y su consumidor individual

- [x] 2.1 Aplicar `db-scripts/facturacion_serv_sepelio/pendientes/proc-recotizar-art-cobertura-agrega-fecha.sql`
      (agrega el parámetro `FECHA`, reemplaza los dos usos de `CURRENT_DATE` por `:FECHA`). Aplicado en
      DESARROLLO (`db-scripts/facturacion_serv_sepelio/aplicados/20261103-proc-recotizar-art-cobertura-agrega-fecha.sql`).
- [x] 2.2 Aplicar `db-scripts/facturacion_serv_sepelio/pendientes/proc-crear-fact-de-cobertura-pasa-fecha.sql`
      (pasa su propio `:FECHA` a `PROC_RECOTIZAR_ART_COBERTURA`). Depende de 2.1 (cambia la firma que
      este procedure invoca). Aplicado en DESARROLLO
      (`db-scripts/facturacion_serv_sepelio/aplicados/20261103-proc-crear-fact-de-cobertura-pasa-fecha.sql`).

## 3. Facturación masiva

- [x] 3.1 Aplicar `db-scripts/facturacion_masiva/pendientes/proc-fac-semi-fac-ser-sep-x-ent-recotiza.sql`
      (agrega el loop de recotización + refresco del snapshot antes de armar el comprobante). Depende
      de 2.1. Aplicado en DESARROLLO
      (`db-scripts/facturacion_masiva/aplicados/20261103-proc-fac-semi-fac-ser-sep-x-ent-recotiza.sql`).

## 4. Verificación manual

- [x] 4.1 En DESARROLLO, con una cobertura de convenio/entidad cuya `COBERTURA.COD_MONEDA` sea una
      moneda extranjera (ej. UF) y una cotización distinta a la que tenía el artículo al cargarse:
      generar el comprobante individual desde `abm/facturacion_serv_sepelio` y confirmar que el monto
      facturado usa la cotización vigente a la fecha del comprobante (igual que antes del change, ya
      que ese formulario siempre manda la fecha del día — confirmar que no cambió nada). Probado y
      confirmado por el desarrollador (2026-11-03).
- [x] 4.2 En `abm/facturacion_masiva`, con la misma situación de cobertura en moneda extranjera:
      filtrar coberturas pendientes, generar el comprobante masivo con la fecha de factura por defecto
      (hoy) y confirmar que el monto facturado queda recotizado a la cotización vigente a esa fecha.
      Probado y confirmado por el desarrollador (2026-11-03).
- [x] 4.3 Repetir 4.2 cambiando el campo `#fecha` a una fecha distinta a la de hoy con una cotización
      distinta (si el entorno de pruebas tiene cotizaciones históricas cargadas) y confirmar que la
      recotización usa esa fecha elegida, no la fecha del día en que se ejecuta. Probado y confirmado
      por el desarrollador (2026-11-03).
- [x] 4.4 Repetir 4.2 con una cobertura en moneda local (`COBERTURA.COD_MONEDA` `NULL`) y confirmar que
      el monto facturado no cambia respecto al comportamiento anterior a este change. Probado y
      confirmado por el desarrollador (2026-11-03).

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `abm/facturacion_masiva` y `abm/facturacion_serv_sepelio` ya están cubiertos por el smoke
      genérico (`playwright/formularios.json` + `playwright/specs/_smoke.spec.js`): no se necesita un
      spec puntual, este change no agrega ni modifica controles/eventos de UI. Correr
      `npm test -- -g "facturacion_masiva"` y `npm test -- -g "facturacion_serv_sepelio"` para confirmar
      que ambos formularios siguen abriendo y respondiendo tras el cambio de procedures.
