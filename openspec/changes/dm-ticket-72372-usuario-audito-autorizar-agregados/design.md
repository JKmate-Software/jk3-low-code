## Context

En Plenitud la auditoría de contratos se hace en "Autorizar Agregados" (`abm/AutorizarVentaTemporal`,
100841144). `BTNAUTORIZAR_CLICK` llama a `validarPreConfig` (solo con `PRJ_PLENITUD`) y luego a
`configVentaPreConfig` → `PROC_CONFIR_VENTA_PRE_CONFIG(COD_CONFIGURACION, NUEVO, CUOTA_CERO)`, que crea o
confirma la configuración definitiva y pasa `PRE_CONFIG_PENDIENTES.ESTADO_COTIZACION` a `Aprobado`. Ese SP
no recibe usuario y lo comparten otros cinco formularios (ver proposal.md - Impact). Además, su código
difiere entre DESARROLLO (7.324 caracteres) y Plenitud (8.777), así que modificarlo exigiría reconciliar
versiones.

El evento es idéntico en DESARROLLO y en plenitud-test. El formulario ya usa el global de plataforma
`_cod_usuario` (en `FORM_SCRIPTS` y `BTNGENERARPDF_CLICK`) para el usuario de sesión.

## Goals / Non-Goals

**Goals:**
- Que cada autorización desde "Autorizar Agregados" deje `COD_USUARIO_AUDITO` y `FECHA_HORA_AUDITO`.

**Non-Goals:**
- Tocar `PROC_CONFIR_VENTA_PRE_CONFIG` o `configVentaPreConfig`.
- Registrar el auditor en `CONTRATOS`/`CREDITOS` (otros circuitos que Plenitud no usa).
- Backfill de datos históricos.

## Decisions

1. **SP nuevo y separado en vez de un parámetro nuevo en `PROC_CONFIR_VENTA_PRE_CONFIG`.** Agregar un
   parámetro de entrada al SP compartido es riesgo ALTO (5 consumidores más, dos versiones divergentes).
   El SP nuevo aísla la lógica en el único formulario de auditoría. Alternativa descartada: pasar el
   usuario por un parámetro opcional del SP compartido.
2. **Invocar después de `RESULTADO == 1`, en llamada sincrónica (`false`), antes de la rama por
   precompilador.** Así cubre tanto Plenitud como `PRJ_FUTURO` con una sola llamada y garantiza que la
   fila de `CONFIG_CUOTAS_PERIODICAS` ya exista. Alternativa descartada: llamarlo antes de la aprobación
   (marcaría auditor en contratos que después fallan).
3. **Sin transacción común con la aprobación.** Son dos llamadas de webservice distintas. Si el registro
   del auditor falla, la autorización ya está hecha: se avisa con `BSAlert` y no se interrumpe el flujo
   (ver spec, escenario "Falla al registrar el auditor no deshace la autorización").
4. **Aplica a todos los clientes, sin condicionar por precompilador.** Registrar el auditor es correcto
   en cualquier instalación que use este formulario y las columnas existen en todas las bases.
5. **Nombre `PROC_SET_AUDITOR_CONFIG`** (23 caracteres, ≤ 31). El prefijo `PROC_SET_` es el usado en el
   repo para actualizaciones invocadas desde webservice. Parámetros con prefijo `P_`; el webservice lleva
   el mismo nombre que el SP. Contrato `RESULTADO`/`MENSAJE_ERROR` porque lo invoca la app directamente.
   Sin `WHEN ANY` (convención de la casa).
6. **Sobrescribe** `COD_USUARIO_AUDITO`/`FECHA_HORA_AUDITO` si ya tenían valor: queda la última
   autorización, que es la que dejó el contrato aprobado.

## Risks / Trade-offs

- [Falla el registro del auditor tras aprobar] → aviso explícito al usuario; el dato queda vacío para
  ese contrato y se puede completar a mano.
- [El nombre real de los parámetros del webservice puede no coincidir con la firma] → verificar con
  `consultar_parametros_webservice` después de `crear_webservice_desde_procedure`, antes de escribir el JS.
- [Las bases de clientes no tienen el SP] → se despliega con la migración del change
  (ClienteFlutterMigraciones) junto con el formulario.

## Migration Plan

1. Aplicar `db-scripts/AutorizarVentaTemporal/pendientes/01-proc-set-auditor-config.sql` en DESARROLLO
   (vía `jkmate-apply`, con confirmación).
2. Crear y linkear el webservice, editar el evento y compilar.
3. Pase a cliente: migración del SP + formulario. Rollback: restaurar la versión anterior del evento y
   `DROP PROCEDURE PROC_SET_AUDITOR_CONFIG` (inverso en el encabezado del script).
