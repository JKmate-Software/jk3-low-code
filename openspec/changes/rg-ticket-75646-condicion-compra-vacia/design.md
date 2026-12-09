## Context

- `cargarComprobanteProveedor()` vive en el evento SCRIPTS (`COD_TIPO_EVENTO` 1030) de
  `abm/ordenescompra` (1002011537). Solo la invoca la modalidad `FACTURACIONPROVEEDORES` cuando llega
  `param_CodCompProvFacturacion` (línea ~396).
- El formulario está tomado por el desarrollador en DESARROLLO y ya incluye cambios posteriores a la
  versión de Plenitud (APELAEZ, 2026-12-02 12:48 y 2026-12-07: completado de ceros del número de
  comprobante y nota de crédito Santa Rosa).
- Plenitud (plenitud-test) tiene el SCRIPTS idéntico, por hash, a la versión DESARROLLO
  `COD_PROCESO_SISTEMA_EVENTO` 173487 (2026-12-02 12:29). Las 5 guardas a corregir son iguales en
  ambas versiones.
- La causa de fondo (pre-factura sin condición) está en el armado de la OC del circuito; ver
  proposal.md, fuera de alcance.

## Goals / Non-Goals

**Goals:**
- Que una pre-factura con datos opcionales vacíos abra sin error, con el mínimo cambio posible.
- Un entregable para Plenitud que cambie solo estas guardas respecto de lo que el cliente tiene hoy.

**Non-Goals:**
- Reescribir `cargarComprobanteProveedor()` ni migrar sus `alert()` a `BSAlert` (convención vigente,
  pero amplía el diff que viaja a Plenitud y a todos los clientes).
- Completar la condición automáticamente (proveedor o perfil).

## Decisions

1. **Corregir el operador (`||` → `&&`) y no reescribir la guarda.** Se mantiene la forma
   `x !== "" && x !== null` en vez de un truthy `if (x)` porque un código 0 sería falsy y cambiaría
   comportamiento en casos hoy válidos. Alternativa descartada: guarda dentro de `getCondCompraXCod`
   (no existe tal punto: es un webservice; el parámetro INTEGER ya falla en el servidor).
2. **Incluir las 5 guardas, no solo la de condición.** Mismo defecto, mismo riesgo nulo; las otras 4
   hoy cargan un ítem vacío en el select (o un número vacío). Dejarlas sería volver a tocar la función.
3. **Comentario de trazabilidad** sobre el bloque (`// 2026-12-09: guardas || → && (ticket 75646)`),
   según la convención de no borrar código sin rastro; no se dejan las líneas viejas comentadas
   porque el cambio es de un operador y duplicarlas ensucia la función.
4. **Entregable Plenitud como paquete de despliegue manual**, siguiendo el precedente de
   `docs/despliegues/<cliente>/` (README + scripts que el desarrollador corre a mano en la base del
   cliente, fuera de `db-scripts/` y de `jkmate-apply`). En `docs/despliegues/plenitud/`:
   - `rg-ticket-75646-00-verificacion-previa.sql`: solo `SELECT`; ubica el SCRIPTS vigente de
     1002011537 en el cliente y confirma que contiene las 5 guardas con `||` (y que es la versión
     esperada, por largo/hash contra la 173487).
   - `rg-ticket-75646-01-scripts-guardas.sql`: nueva versión del SCRIPTS derivada de la vigente en el
     cliente con `REPLACE` de solo esas 5 líneas (no se pega el JS completo de ~175 KB ni se toma la
     versión de DESARROLLO, que arrastraría los cambios de APELAEZ). Cómo se versiona/publica un
     evento en el cliente (alta de fila con `COD_MODIFICACION + 1` vs. otro mecanismo, generador,
     recompilación del formulario) se confirma en la implementación leyendo plenitud-test en modo
     solo lectura; si no se puede confirmar, se pregunta al desarrollador antes de escribir el script.
   - `rg-ticket-75646-README.md`: pasos, verificación, rollback (volver a la versión anterior del
     evento) y qué no incluye.
   El agente no ejecuta nada en bases de Plenitud.

## Risks / Trade-offs

- [El formulario es compartido por varios clientes] → El cambio solo altera el caso en que el dato
  viene vacío, que hoy falla o carga un ítem vacío; con datos completos el flujo es idéntico.
- [Con la condición vacía el usuario debe elegirla a mano] → Aceptado: la validación al grabar ya la
  exige. Completarla sola es la alternativa B, a consultar con el cliente.
- [Plenitud recibe luego la versión de la central con los cambios de APELAEZ] → Riesgo bajo para
  Plenitud (largos 1-4-8 iguales; nota de crédito es solo Santa Rosa). Se avisa en el entregable.
- [Cambios concurrentes en DESARROLLO] → El desarrollador tiene el formulario tomado; se edita sobre
  la versión montada y se relee en frío antes de compilar.

## Migration Plan

1. DESARROLLO: editar el `.js`, compilar, probar con una pre-factura sin condición, enviar con
   `jkmate-form-checkout`.
2. Plenitud: el desarrollador corre el paquete de `docs/despliegues/plenitud/rg-ticket-75646-*`
   (verificación previa, luego el script). Rollback: dejar vigente la versión anterior del evento,
   según el README.
