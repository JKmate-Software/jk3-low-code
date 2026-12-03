# Design

## Context

Comparación preliminar hecha en la exploración (fuente, por largo y hash, DESARROLLO contra `oasis`):

| Estado | Objetos |
|---|---|
| Difieren | `GET_TOTAL_PENDIENTE_IMPUTAR`, `PROC_DESIMPUTAR_CUOTA_PROV`, `PROC_GET_SEMI_PAGO_X_FILTRO`, `PROC_GET_TOTAL_SEMI_PAGOS_PROV`, `PROC_GUARDAR_IMP_CUOTASPROV`, `PROC_PAGOS_PROVEEDORES`, `PROC_PAGO_CREDITOS_PROVEED`, `PROC_SET_REVERTIR_MOVF_CONTROL`, `PROC_SET_REVERTIR_MOV_FONDO`, `PROC_SET_REVERTIR_MOV_FONDO_JK3`, `PROC_UPD_PAGOS_PROVEEDORES`, `PROC_GUARDAR_SEMI_COMPPROVEEDOR` |
| Faltan en Oasis | `PRV_ACT_SALDO_FAVOR_PROV`, `PROC_GET_DIF_COTIZ_PAGO_PROV`, `PROC_INSERT_SEMICUO_X_CREPRO` |
| Iguales | `PROC_GRABAR_MOV_FONDOS_JK3`, `PROC_INS_SEMI_TEMP_CUO_PROVPAG`, `PROC_GET_SEMI_PAGO_X_CUOTA`, `PROC_GET_DATOS_MOVIMIENTO`, `PROC_PAGO_CREDITOS_PROVEED_JK2`, `PROC_INSERT_SEMI_CUOTAS_PROV` |

Lo que se sabe del ×100:

- `PROC_INSERT_SEMI_CUOTAS_PROV` es igual en las dos bases y recibe `MONTO_CUOTA` calculado en el JS
  (webservice `InsertarSemiCuotasProveedores`, usado en `FORM_SCRIPTS` de `ordenescompra` y
  `modificarComprobantesProveedores`).
- Los créditos afectados tienen `MONTO` con decimales.

Hipótesis: el ×100 sale de un parseo decimal en el JS de carga de Oasis, no del SP. Falta
confirmarla.

En la base local hay 23 scripts centrales pendientes. Entre ellos, #38 (movfondos-total-exacto),
#51 (pasivos revertidos) y #55 (reversion-saldos-favor-prov) tocan estos circuitos.

## Goals / Non-Goals

**Goals:**

- Un documento que cualquiera del equipo pueda seguir para actualizar Oasis: qué scripts centrales
  correr, en qué orden, qué formularios enviar y cómo verificar.
- Causa del ×100 confirmada con evidencia (diff del JS y caso reproducido), no supuesta.
- Huecos identificados: objetos que difieren y que ningún script central cubre.

**Non-Goals:**

- Ejecutar nada en Oasis ni en otra base de cliente.
- Escribir SPs nuevos o modificar los existentes. Si el análisis encuentra un bug que DESARROLLO
  también tiene, se anota como change nuevo.
- Otros circuitos de proveedores (órdenes de pago masivas, retenciones, informes de cuenta
  corriente), salvo como consumidores en el análisis de impacto.
- Corregir los datos de Oasis: lo hace el change `ap-tarea-7067-correccion-saldos-proveedores`.

## Decisions

**D1. Comparación por diff de fuente normalizado, no solo por hash.**
Se extrae `RDB$PROCEDURE_SOURCE` y la firma de parámetros de cada SP en las dos bases y se compara
con los espacios y los saltos de línea normalizados. Un hash distinto puede ser solo formato. Para
cada objeto que difiere, el documento resume qué cambia funcionalmente (no el diff crudo) y lo
clasifica:

- **Corrige** el problema del ticket.
- **Otro cambio**.
- **Solo formato**.

Alternativa descartada: comparar contra el repo central directamente. No sirve, porque no dice
qué versión tiene Oasis.

**D2. Mapeo por objeto contra el repo central, con la base local como referencia de versión.**
Por cada objeto que difiere se busca en el repositorio central el último script que lo crea o lo
altera. Se usa `--pendientes` de ClienteFlutterMigraciones con filtro de objetos en la base local y
el historial del repo central. Se marca si el script central deja el objeto igual a DESARROLLO.
Si DESARROLLO tiene una versión posterior sin script central, se marca como **hueco**. Subir un
hueco al repo central requiere un ok aparte y queda como seguimiento del documento.

**D3. Formularios por eventos, no por HTML.**
Para el JS de carga, pago y reversión se comparan los eventos (`PROCESOS_SISTEMAS_EVENTOS` o la
tabla equivalente) de Oasis contra los de DESARROLLO. Así se ve en qué formulario y en qué función
nace el ×100. Los formularios no montados se inspeccionan sin tomarlos (`jkmate-form-catalogo`). En
Oasis se leen por SQL de solo lectura.

**D4. Reproducción del ×100 en DESARROLLO con la versión de Oasis del cálculo.**
Una vez ubicada la función de Oasis, se ejecuta su cálculo con un monto con decimales, en la
consola del navegador o con Claude in Chrome sobre el formulario de DESARROLLO. Se muestra que
produce `MONTO_CUOTA × 100`. No se carga un comprobante real: si hace falta un fixture, va a
`datos-prueba/`.

**D5. Orden de despliegue.**

1. Scripts centrales de carga, pago y reversión, en el orden numérico del repositorio central y
   respetando las dependencias de `get_dependencies`. Un SP que llama a otro va después.
2. Formularios por el VCS.
3. Corrección de datos con el formulario del otro change.

El documento justifica cualquier excepción a ese orden.

**D6. Personalizaciones de cliente.**
Si un objeto tiene variantes por cliente (por ejemplo, merges previos de
`PROC_SET_REVERTIR_MOVF_CONTROL` con Plenitud) o lógica por precompilador, el documento lo marca.
También indica si Oasis tiene precompiladores que cambien el camino (`TABLA_PRECOMPILADORES` en
`oasis`).

## Risks / Trade-offs

- [La copia `oasis` es del 17/09/2026 y puede no reflejar producción] → el documento lista los
  objetos a recomparar contra la base real antes de ejecutar, con la consulta exacta.
- [Un script central pendiente puede arrastrar cambios ajenos al ticket (#38, #51)] → por cada
  script se resume qué más toca y si es seguro aplicarlo solo. Si no lo es, se recomienda aplicar
  todos los pendientes hasta ese número.
- [Hueco sin script central] → no se puede desplegar sin subirlo antes. Queda como bloqueante
  explícito en el documento.
- [El ×100 no se reproduce] → se deja documentado como hipótesis abierta con la evidencia
  recolectada. La corrección de datos sigue siendo válida igual.
