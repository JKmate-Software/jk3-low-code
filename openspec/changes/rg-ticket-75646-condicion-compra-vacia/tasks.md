## 1. Corrección en DESARROLLO

- [ ] 1.1 Confirmar que `abm/ordenescompra` (1002011537) sigue tomado por el desarrollador
  (`JK3-ADA/Forms/1002011537-ordenescompra/` montado) y leer su `AGENTS.md`; verificar que las 5 guardas
  con `||` siguen en `eventos/1002011537-FORM_SCRIPTS.js` (`COD_TIPO_COMPROBANTE`, `NRO_COMPROBANTE`,
  `COD_CONDICION_COMPRA`, `COD_SUCURSAL`, `COD_CENTRO_COSTO` en `cargarComprobanteProveedor()`)
- [ ] 1.2 Editar `1002011537-FORM_SCRIPTS.js` (evento existente, Edit sobre el `.js`): cambiar `||` por
  `&&` en las 5 guardas y agregar el comentario `// 2026-12-09: guardas || → && (ticket 75646)` sobre
  el bloque; releer en frío y verificar con un diff contra la versión previa que solo cambiaron esas
  líneas y el comentario (mismo largo total ± el comentario)
- [ ] 1.3 `compilar_y_previsualizar` del formulario hasta `exitoso: true`, y verificar en frío en
  `form.html` que `cargarComprobanteProveedor` contiene las 5 guardas con `&&`

## 2. Paquete de despliegue para Plenitud

- [ ] 2.1 En plenitud-test (`firebird-clientes`, solo `SELECT`): ubicar el SCRIPTS vigente de
  1002011537 (`PROCESOS_SISTEMAS_EVENTOS`, `COD_TIPO_EVENTO` 1030, mayor `COD_MODIFICACION` / fecha),
  confirmar que coincide por largo/hash con la 173487 de DESARROLLO, y determinar cómo se versiona un
  evento en el cliente (generador de `COD_PROCESO_SISTEMA_EVENTO`, columnas obligatorias, si hace falta
  recompilar el formulario para que tome la versión nueva). Si el mecanismo no queda claro, preguntar
  al desarrollador antes de seguir
- [ ] 2.2 Escribir `docs/despliegues/plenitud/rg-ticket-75646-00-verificacion-previa.sql` (solo `SELECT`):
  versión vigente del evento y conteo de las 5 guardas con `||` (deben ser 5); correrlo en plenitud-test
  y verificar que da lo esperado
- [ ] 2.3 Escribir `docs/despliegues/plenitud/rg-ticket-75646-01-scripts-guardas.sql`: nueva versión del
  SCRIPTS derivada de la vigente con `REPLACE` de solo esas 5 líneas, con el mecanismo confirmado en
  2.1; verificar (en DESARROLLO, solo con `SELECT` sobre la 173487) que la expresión `REPLACE` produce
  un texto que difiere de la 173487 exactamente en las 5 guardas
- [ ] 2.4 Escribir `docs/despliegues/plenitud/rg-ticket-75646-README.md` con el formato de los README
  de `docs/despliegues/`: archivos, pasos, prueba (abrir una pre-factura sin condición), rollback y qué
  no incluye (cambios de APELAEZ, fallback de condición, precio 0, OC sin condición)

## 3. Testing

- [ ] 3.1 Testing con Claude in Chrome en DESARROLLO: abrir `abm/facturaproveedor` con
  `COD_COMP_PROV_FACTURACION` de una pre-factura real de `SEMI_COMPROBANTES_PROVEEDORES` con
  `COD_CONDICION_COMPRA` NULL (buscarla con `SELECT`; si no hay ninguna, avisar al desarrollador en
  vez de crearla). Verificar: sin el error "The input string '' was not in a correct format",
  `condicionCompra` vacío, y al grabar sin elegirla aparece "Debe seleccionar una condición de
  compra"
- [ ] 3.2 Testing con Claude in Chrome en DESARROLLO: repetir con una pre-factura con condición,
  sucursal y centro de costo cargados y verificar que los tres selects quedan seleccionados como antes
- [ ] 3.3 Testing automatizado (Playwright): `abm/ordenescompra` no está en `playwright/formularios.json`;
  agregarlo al manifiesto y correr `npm test -- -g "ordenescompra"` (smoke: abre y sus controles
  responden; no valida el circuito)

## 4. Cierre

- [ ] 4.1 Enviar el formulario con `jkmate-form-checkout` (con ok del desarrollador) y verificar que
  `buscar_formulario_vcs("ordenescompra")` lo muestra liberado
