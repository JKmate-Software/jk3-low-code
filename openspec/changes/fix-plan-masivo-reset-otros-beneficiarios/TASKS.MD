## 1. Corrección del stored procedure

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_ACT_PLAN_MASIVO_SS` en
      `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/<fecha>-fix_plan_masivo_reset_beneficiarios.sql`,
      sacando la llamada a `EXECUTE PROCEDURE PROC_COPIAR_CUOTAPER_A_TEMPO(:COD_CONFIGURACION)` de
      adentro del `FOR` que itera beneficiario por beneficiario, y ejecutándola en un `FOR SELECT
      DISTINCT COD_CONFIGURACION FROM TEMP_VARIABLES_SERV_SOC WHERE SESION = :SESION AND SELECCION =
      1` previo (una sola vez por `COD_CONFIGURACION` distinto). Mantener sin cambios la firma
      (`SESION`, `COD_PLAN_NUEVO` → `RESULTADO`, `MENSAJE_ERROR`), las dos validaciones iniciales
      ("Falta seleccionar contratos" / "El plan nuevo no existe o está inactivo") y el resto del
      loop de `UPDATE` por beneficiario tal cual está (solo sin el `EXECUTE PROCEDURE` adentro).
- [x] 1.2 Presentarle el script al desarrollador y esperar su confirmación explícita antes de
      ejecutarlo contra la base (regla de seguridad de datos del repo — nunca `CREATE OR ALTER
      PROCEDURE` directo sin confirmación).
- [x] 1.3 Una vez confirmada la ejecución, moverlo a
      `db-scripts/actualizacionImporteSolicitudesPlanes/aplicados/<fecha>-fix_plan_masivo_reset_beneficiarios.sql`
      con el prefijo de fecha de aplicación.

## 2. Testing automatizado (Playwright)

- [ ] 2.1 Crear `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js` (no existe spec
      previo para este formulario) cubriendo: cargar/traer datos de una solicitud con al menos 2
      beneficiarios en `GRILLA_DATOS_PLANES`, seleccionar ambos, elegir un plan nuevo en
      `selCambiarPlan`, ejecutar `btnCambiarPlan` y verificar que ambos beneficiarios quedan con el
      plan nuevo (no solo el último de la selección).
- [ ] 2.2 En el mismo spec, agregar el caso de ejecutar "Recalcular valores"
      (`btnRecalcularValoresAfiliados`) después del cambio de plan y verificar que el importe/cuota
      mostrado para ambos beneficiarios refleja el plan nuevo, no el anterior.

## 3. Verificación manual

- [ ] 3.1 Con el script ya aplicado, pedirle al desarrollador que repita en la instancia real el
      caso original reportado (varios beneficiarios de una misma solicitud, cambio de plan masivo) y
      confirme — preferentemente con captura de `GRILLA_DATOS_PLANES` mostrando plan y cuota nuevos
      para todos los beneficiarios — que el comportamiento quedó corregido.
