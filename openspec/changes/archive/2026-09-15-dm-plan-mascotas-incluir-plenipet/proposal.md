## Why

`PROC_ANAL_CERT_PLENITUD` identifica los planes de mascotas dentro de un contrato buscando el
prefijo `'mascot'` en `PLAN_SERVICIOS_SOCIALES.DESCRIPCION`. Ahora existe una nueva línea de planes
de mascotas cuya descripción usa el prefijo `'plenipet'` en lugar de `'mascot'`, y hoy esos planes
caen (incorrectamente) del lado de "no es mascota" en los totales que devuelve la procedure
(`CANT_PERSONAS`, `BASE_DESCUENTO`) en vez de sumarse a `CANT_MASCOTAS`/`VLRMASCOSTAS`/
`CANT_OBSQ_MASCOTAS`.

## What Changes

- En `PROC_ANAL_CERT_PLENITUD`, el único `SELECT` que clasifica planes por `PLAN_SERVICIOS_SOCIALES.DESCRIPCION`
  pasa a reconocer también `'plenipet'` como plan de mascota, en los 6 predicados que hoy usan
  `CONTAINING`/`NOT CONTAINING 'mascot'`:
  - `P.DESCRIPCION CONTAINING 'mascot'` → `(P.DESCRIPCION CONTAINING 'mascot' OR P.DESCRIPCION CONTAINING 'plenipet')`
  - `P.DESCRIPCION NOT CONTAINING 'mascot'` → `(P.DESCRIPCION NOT CONTAINING 'mascot' AND P.DESCRIPCION NOT CONTAINING 'plenipet')`
  - El lado `NOT CONTAINING` se ajusta con la misma negación (De Morgan) para que un plan
    `'plenipet'` no caiga simultáneamente en el bucket de "no mascota" y en el de "mascota" (evitar
    doble conteo).
- Se mantiene `CONTAINING` (substring, case-insensitive) como criterio de matching para `'plenipet'`,
  igual que ya usa `'mascot'` hoy — no se cambia a `STARTING WITH` para ninguno de los dos prefijos,
  eso alteraría el comportamiento actual de `'mascot'` sin que se haya pedido.
- No hay cambios de firma: mismos parámetros de entrada y mismos campos de salida de la procedure,
  solo cambia la lógica interna de clasificación.

## Capabilities

### New Capabilities
- `proc_anal_cert_plenitud/filtro-planes-mascotas`: clasificación de planes de mascotas por prefijo
  de descripción (`mascot`/`plenipet`) dentro de `PROC_ANAL_CERT_PLENITUD`.

  Nota: `PROC_ANAL_CERT_PLENITUD` es un stored procedure de base puro, sin webservice que lo envuelva
  (`listar_webservices` con filtro `ANAL_CERT_PLENITUD`/`PLENITUD` no encontró ninguno) y sin
  formulario Low-Code propietario identificado en este checkout — por eso la capability queda anidada
  bajo el nombre de la procedure en vez de bajo un `<formulario_snake_case>` como en el resto de
  `openspec/specs/`.

### Modified Capabilities
(ninguna — no existe spec previo para esta procedure en `openspec/specs/`)

## Impact

- **Código/objeto afectado**: `PROC_ANAL_CERT_PLENITUD` (stored procedure Firebird). No hay
  `form.json`/`form.html` ni carpeta de formulario Low-Code involucrada — no aplican tools MCP de
  estructura de formulario (`crear_control`/`modificar_control`/etc.) para este change.
- **Tools MCP**: ninguna de estructura de formulario. El cambio es puro SQL sobre la procedure.
- **Cambios de BD**: sí — `ALTER PROCEDURE PROC_ANAL_CERT_PLENITUD`. Por la regla de seguridad de
  datos del repo, el script no se ejecuta directo: se redacta en
  `db-scripts/PROC_ANAL_CERT_PLENITUD/pendientes/alter-proc-anal-cert-plenitud-plenipet.sql` y queda a
  la espera de confirmación explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — no se detectó webservice ni
  formulario que envuelva esta procedure, así que no hay `dependencias/dependencias.json` que
  actualizar.
- **Impacto aguas arriba**: `JKMT_DONDE_SE_USA('PROC_ANAL_CERT_PLENITUD', NULL, NULL, NULL)` no
  devolvió consumidores (webservices/formularios) vía búsqueda de texto. Es búsqueda de texto sobre
  el código guardado, no dependencia estructural garantizada — tratarlo como evidencia fuerte de bajo
  impacto, no como certeza absoluta.
- **Datos de verificación**: en la base `DESARROLLO` actual no hay ningún plan en
  `PLAN_SERVICIOS_SOCIALES` cuya `DESCRIPCION` contenga `'mascot'` ni `'plenipet'` (39 planes
  totales, ninguno matchea) — la verificación funcional post-cambio va a depender de datos que no
  existen en este entorno de desarrollo.
