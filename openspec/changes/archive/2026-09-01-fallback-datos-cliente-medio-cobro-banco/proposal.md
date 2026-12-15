## Why

En `abm/frame_medios_cobros`, al consultar un medio de cobro de tipo Banco, `Titular`/`Tipo
Documento`/`Nro Documento` quedan vacíos cuando esos campos puntuales están en NULL en
`MEDIOS_COBROS_BANCOS`, aunque la fila exista con banco/cuenta/CBU cargados. El fallback a datos
del cliente hoy solo se dispara cuando no existe ninguna fila para ese medio de cobro
(`resultados.length == 0`), nunca cuando la fila existe pero esos tres campos vienen null.

Además, el control `FRAME_MODCOBRO_BAN_BANCO` no muestra nada útil al cargar un medio de cobro
Banco existente: `FRAME_MODCOBRO_CargarFrameBanco()` no toca ese input ni la variable global
`FRAME_MODCOBRO_COD_BANCO` en absoluto (confirmado leyendo el código actual), por lo que el campo
queda vacío en vez de mostrar el banco guardado.

## What Changes

- En `FRAME_MODCOBRO_CargarFrameBanco()` (evento `FORM_SCRIPTS` de `abm/frame_medios_cobros`),
  completar `Titular`/`Tipo Documento`/`Nro Documento` con los datos del cliente
  (`PROC_GET_CLIENTES_X_CODIGO`) campo por campo, solo cuando el valor propio en
  `MEDIOS_COBROS_BANCOS` sea NULL.
- Los campos que sí tengan valor propio se respetan sin pisarlos.
- El caso ya existente (ninguna fila en `MEDIOS_COBROS_BANCOS`) sigue funcionando igual
  (`FRAME_MODCOBRO_cargarDatosCliente("Banco")`).
- En la misma función, resolver el nombre del banco a partir de `COD_BANCO` (vía el webservice
  `PROC_GET_BANCOS`) y mostrarlo en `#FRAME_MODCOBRO_BAN_BANCO`, guardando el código en
  `FRAME_MODCOBRO_COD_BANCO` — mismo patrón que ya usa `FRAME_MODCOBRO_BAN_BANCO_CLICKBUSCAR`
  (nombre en `.val()`, código en la variable global). No afecta el guardado: `guardarMedioCobroBanco`
  ya lee `FRAME_MODCOBRO_COD_BANCO`, no el `.val()` del input.

## Capabilities

### New Capabilities
- `frame_medios_cobros/completar-datos-cliente-medio-cobro-banco`: al cargar un medio de cobro de
  tipo Banco, completar por campo (Titular/Tipo Documento/Nro Documento) con los datos por defecto
  del cliente cuando ese campo puntual venga NULL, sin pisar los que sí tengan valor propio.
- `frame_medios_cobros/mostrar-nombre-banco-medio-cobro`: al cargar un medio de cobro de tipo
  Banco, mostrar el nombre del banco (no el código) en `FRAME_MODCOBRO_BAN_BANCO`, resuelto vía
  `PROC_GET_BANCOS`.

### Modified Capabilities
(ninguna — no hay spec existente para `frame_medios_cobros` en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: `abm/frame_medios_cobros` (COD_PROCESO_SISTEMA `1002011678`),
  evento `FORM_SCRIPTS` → función `FRAME_MODCOBRO_CargarFrameBanco()`
  (`JK3-ADA/Forms/1002011678-frame_medios_cobros/eventos/1002011678-FORM_SCRIPTS.js` en el VFS
  montado, editable directo por ser un evento ya existente).
- **Tools MCP para el cambio estructural**: ninguna — no se agregan/mueven controles ni eventos
  nuevos, solo se edita el cuerpo de un evento ya existente (`crear_evento_formulario` no aplica).
  Después de editar, correr `compilar_y_previsualizar(formId: "1002011678")`.
- **Cambios de BD**: sin cambios de esquema. Se reutilizan los webservices/procedures ya existentes
  `PROC_GET_MEDIOS_COB_BANCOS`, `PROC_GET_CLIENTES_X_CODIGO` y `PROC_GET_BANCOS`.
- **Dependencias nuevas**: `PROC_GET_BANCOS` (`COD_METODO_WEBSERVICE` 10084681) no está linkeado
  hoy como dependencia de este formulario — hay que linkearlo (`linkear_webservice_formulario`)
  antes de usarlo desde el JS. `PROC_GET_CLIENTES_X_CODIGO` ya está declarado en
  `dependencias/dependencias.json` (ya lo usa `FRAME_MODCOBRO_cargarDatosCliente`).
- **Testing**: extender `playwright/specs/frame_medios_cobros.spec.js` con un caso que confirme
  que `#FRAME_MODCOBRO_BAN_BANCO` muestra el nombre del banco (no el código) al cargar un medio de
  cobro Banco existente.
- **Relacionado**: Pedido de formulario JK3 ya cargado con el análisis y plan técnico del fallback
  de datos de cliente: Pedido 10 (`Pedido-2026-09-01-Fallback-Datos-Cliente-Medio-Cobro-Banco`),
  archivos `spec.md` y `plan.md`. Pendiente evaluar con el desarrollador si el alcance de mostrar
  el nombre del banco también se anota ahí.
