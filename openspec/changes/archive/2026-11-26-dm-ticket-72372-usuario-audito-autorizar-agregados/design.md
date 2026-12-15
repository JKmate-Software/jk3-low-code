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

7. **Ampliación grilla: extender `PROC_BUSCAR_CERT_TEMP` en vez de un SP nuevo.** Tiene un solo consumidor
   (`buscarCertificadoTemporal` → `CONTROL_FORM_100841909_CLICK` de este formulario), solo se agregan
   salidas al final del `RETURNS` y el cuerpo es el mismo en DESARROLLO y en Plenitud (6.947 caracteres;
   solo difiere `pp.`/`PP.` en una línea), así que un script sirve para ambas. El auditor se lee con
   `CONFIG_CUOTAS_PERIODICAS LEFT JOIN USUARIOS`, reseteando las dos salidas en cada fila: un contrato en
   Auditoria no tiene fila definitiva y uno aprobado antes del change tiene `COD_USUARIO_AUDITO` nulo.
8. **Reutilizar la columna `ULTRESULTADO`, ocultar `COD_CLIENTE` y agregar `USUARIO_AUDITO` al final.**
   `ULTRESULTADO` no la devuelve ningún SP (columna muerta); su único otro uso es el export, que se ajusta.
   `COD_CLIENTE` no se reutiliza porque el JS lo lee de la fila (`TITULARES_SELECCIONFILA` →
   `COD_CLIENTE_SEL`, `CargarGrillaMensaje`) y otros clientes lo traen cargado: solo se oculta.
   `PRJ_FUTURO` oculta columnas por índice (5, 10, 11, 12, 13, 17, 18), así que nada se inserta antes.
9. **Renombrar "Fecha hora auditoria" a "Fecha envío a auditoría"** (elección del desarrollador), para que
   no se confunda con "Fecha y hora Audit": la primera es cuándo el contrato entró a Auditoria
   (`PRE_CONFIG_PENDIENTES.FECHA_HORA_AUDITORIA`), la segunda cuándo se auditó y aprobó.
10. **Export CSV con una función `armarFilaExportacion` que arma cada fila en un objeto nuevo**, con claves
   en el orden de la grilla, en vez de renombrar y borrar campos sobre las filas de
   `FuncionesGrillas.data("TITULARES").filas` (que son las filas vivas de la grilla). Se mantienen los
   encabezados que ya existían (`ResponsablePago`, `Estado_Deuda`, etc.) para no cambiarle el archivo al
   cliente más de lo necesario, y la omisión de columnas con `PRJ_FUTURO`. El código anterior queda
   comentado con fecha, según la convención.

## Risks / Trade-offs

- [`modificar_columna_grilla` sobrescribe `POSICION` con el orden] → restaurar `POSICION` después de cada
  modificación y verificarla en `form.json`.
- [Ocultar `COD_CLIENTE` aplica a todos los clientes] → en Plenitud ya salía vacía; en otros clientes era
  un código crudo sin título legible. Se informa en el pase.
- [`PROC_BUSCAR_CERT_TEMP` en la base del cliente cambia antes del pase] → al migrar, comparar contra la
  versión vigente del cliente (hoy equivalente).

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
