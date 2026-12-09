## 1. Corrección en DESARROLLO

- [x] 1.1 Confirmar que `abm/ordenescompra` (1002011537) sigue tomado por el desarrollador
  (`JK3-ADA/Forms/1002011537-ordenescompra/` montado) y leer su `AGENTS.md`; verificar que las 5 guardas
  con `||` siguen en `eventos/1002011537-FORM_SCRIPTS.js` (`COD_TIPO_COMPROBANTE`, `NRO_COMPROBANTE`,
  `COD_CONDICION_COMPRA`, `COD_SUCURSAL`, `COD_CENTRO_COSTO` en `cargarComprobanteProveedor()`)
- [x] 1.2 Editar `1002011537-FORM_SCRIPTS.js` (evento existente, Edit sobre el `.js`): cambiar `||` por
  `&&` en las 5 guardas y agregar el comentario `// 2026-12-09: guardas || → && (ticket 75646)` sobre
  el bloque; releer en frío y verificar con un diff contra la versión previa que solo cambiaron esas
  líneas y el comentario (mismo largo total ± el comentario)
- [x] 1.3 `compilar_y_previsualizar` del formulario hasta `exitoso: true`, y verificar en frío en
  `form.html` que `cargarComprobanteProveedor` contiene las 5 guardas con `&&`
  (`form.html` no incluye el JS del evento SCRIPTS: se verificó en `PROCESOS_SISTEMAS_EVENTOS`, versión
  vigente 173786, las 5 guardas con `&&`, ninguna con `||` y el comentario del ticket)

## 2. Paquete de despliegue para Plenitud

- [x] 2.1 En plenitud-test (`firebird-clientes`, solo `SELECT`): ubicar el SCRIPTS vigente de
  1002011537 (`PROCESOS_SISTEMAS_EVENTOS`, `COD_TIPO_EVENTO` 1030, mayor `COD_MODIFICACION` / fecha),
  confirmar que coincide por largo/hash con la 173487 de DESARROLLO, y determinar cómo se versiona un
  evento en el cliente (generador de `COD_PROCESO_SISTEMA_EVENTO`, columnas obligatorias, si hace falta
  recompilar el formulario para que tome la versión nueva). Si el mecanismo no queda claro, preguntar
  al desarrollador antes de seguir
  (Vigente: 45560, 2026-11-16, LARGO 175154, mismo hash que la 173487. Versión nueva = fila nueva en
  `PROCESOS_SISTEMAS_EVENTOS`; `TR_PROCESOS_SISTEMAS_EVENTOS_BI` asigna código y `COD_MODIFICACION`;
  vigente = mayor `FECHA_HORA_MODIFICACION`. `PROCESOS_SISTEMAS.HTML` no incluye el JS de eventos: no
  hace falta recompilar. Las publicaciones en el cliente entran con `COD_DESARROLLADOR_MODIFICA` -1.)
- [x] 2.2 Escribir `docs/despliegues/plenitud/rg-ticket-75646-00-verificacion-previa.sql` (solo `SELECT`):
  versión vigente del evento y conteo de las 5 guardas con `||` (deben ser 5); correrlo en plenitud-test
  y verificar que da lo esperado
  (2026-12-09 en plenitud-test: vigente 45560 / 175154 / hash 16618976697580125; las 5 guardas `||` en 1,
  `COND_AND` 0, `YA_APLICADO` 0; trigger activo, generador 45583 = MAX_COD)
- [x] 2.3 Escribir `docs/despliegues/plenitud/rg-ticket-75646-01-scripts-guardas.sql`: nueva versión del
  SCRIPTS derivada de la vigente con `REPLACE` de solo esas 5 líneas, con el mecanismo confirmado en
  2.1; verificar (en DESARROLLO, solo con `SELECT` sobre la 173487) que la expresión `REPLACE` produce
  un texto que difiere de la 173487 exactamente en las 5 guardas
  (El `SELECT` con los `REPLACE` anidados dio `SECURITY_ERROR` en `firebird-desarrollo`; no se reescribió.
  Verificado así: en plenitud-test, con `REPLACE` sobre la 45560, cada patrón aparece exactamente 1 vez;
  simulación local de los 5 reemplazos sobre la copia del SCRIPTS: 5 `&&`, 0 `||`, +63 caracteres = el
  comentario. Largo esperado tras el script: 175217.)
- [x] 2.4 Escribir `docs/despliegues/plenitud/rg-ticket-75646-README.md` con el formato de los README
  de `docs/despliegues/`: archivos, pasos, prueba (abrir una pre-factura sin condición), rollback y qué
  no incluye (cambios de APELAEZ, fallback de condición, precio 0, OC sin condición)

## 3. Testing

- [x] 3.1 Testing con Claude in Chrome en DESARROLLO: abrir `abm/facturaproveedor` con
  `COD_COMP_PROV_FACTURACION` de una pre-factura real de `SEMI_COMPROBANTES_PROVEEDORES` con
  `COD_CONDICION_COMPRA` NULL (buscarla con `SELECT`; si no hay ninguna, avisar al desarrollador en
  vez de crearla). Verificar: sin el error "The input string '' was not in a correct format",
  `condicionCompra` vacío, y al grabar sin elegirla aparece "Debe seleccionar una condición de
  compra"
  (2026-12-09: DESARROLLO no tenía pre-facturas sin condición; lo probó a mano el desarrollador en
  plenitud-test tras sincronizar (evento 45585), desde el circuito `abm/circuitosposibles`, usuario
  JAKEMATE, perfil 1 COMPRAS MEDELLIN, recepción I-0101-00000007 (99589) sin condición -> pre-factura
  99678: abrió sin error y grabó al elegir CONTADO. Ojo: abrir con URL directa sin `COD_PROVEEDOR`
  da el mismo mensaje en `PROC_GET_SEMI_DET_COMPPROV_CALC`; el circuito sí lo pasa)
- [ ] 3.2 Testing con Claude in Chrome en DESARROLLO: repetir con una pre-factura con condición,
  sucursal y centro de costo cargados y verificar que los tres selects quedan seleccionados como antes
- [x] 3.3 Testing automatizado (Playwright): `abm/ordenescompra` no está en `playwright/formularios.json`;
  agregarlo al manifiesto y correr `npm test -- -g "ordenescompra"` (smoke: abre y sus controles
  responden; no valida el circuito)
  (Ya estaba en el manifiesto como `ordenescompra` (1002011537): no hubo que agregarlo. 2026-12-09
  `npm test -- -g "ordenescompra" --project=DESARROLLO`: 1 passed, exit 0.)

## 4. Cierre

- [x] 4.1 Enviar el formulario con `jkmate-form-checkout` (con ok del desarrollador) y verificar que
  `buscar_formulario_vcs("ordenescompra")` lo muestra liberado
  (2026-12-09: enviado sin dependencias, liberado en central y local; la búsqueda lo muestra
  `SOLICITUD APROBADA` sin `TOMADO_POR` y la carpeta ya no está en `JK3-ADA/Forms/`)
