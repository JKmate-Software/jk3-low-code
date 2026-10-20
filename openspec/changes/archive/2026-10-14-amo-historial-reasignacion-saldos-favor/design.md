## Context

- `JKMT_CAMBIO_CLIENTES_PAGO(COD_MOVIMIENTO, COD_CLIENTE_REC)` hace tres `UPDATE` de `COD_CLIENTE`
  (`SALDOS_A_FAVOR`, `MOVIMIENTOS_FONDOS`, `COMPROBANTES` si el movimiento tiene comprobante) y no devuelve
  nada. Lo expone el webservice `anularCambioClientes` (`EXECUTE_PROCEDURE`, cod. 1118572), que hoy solo
  consume `CONTROL_FORM_11185232_CLICK` de `abm/cambioClientesCobroNoImputado` (verificado con
  `JKMT_DONDE_SE_USA` para el SP y el webservice).
- `SALDOS_A_FAVOR` puede tener varias filas por `COD_MOVIMIENTO_FONDO` (hay casos con 2 y hasta 11 en
  DESARROLLO), cada una con `MONTO` y `SALDO` `NUMERIC(18,2)`.
- `PROC_GET_FORMATO_COMPROBANTE` (webservice homónimo, `DATASET_SQL`) ya resuelve el reporte de un
  movimiento con solo `COD_MOVIMIENTO_FONDO`; el patrón de uso está en `btnVerMovimientoOriginal_CLICK`.
- Exportación: `WebapiJKMT.exportar` (usado solo en `BTNEXPORTAREXCEL_CLICK` de consulta_saldos) no existe
  en el runtime; el patrón real es `XLSX` (SheetJS, cargado por la plataforma, usado por 16 botones):
  `XLSX.utils.json_to_sheet` + `XLSX.writeFile`. Detectado en la prueba del 2026-10-14.
- Usuarios: el webservice existente `Get_Usuarios` (`select * from PROC_GET_USUARIOS`) devuelve
  `CODIGO`/`DESCRIPCION` (~600 filas). El `DATASET` de un SELECT 2 se corta en 100 opciones aunque
  `LONGITUD` sea mayor, y la plataforma no inicializa el buscador: el combo se carga por JS desde
  `Get_Usuarios` y se inicializa con `select2()`.
- Ninguno de los dos formularios está montado hoy en esta instancia: `cambioClientesCobroNoImputado` se
  toma con `tomar_formulario_inspeccion` (o checkout) antes de editarlo.

## Goals / Non-Goals

**Goals:**
- Historial atómico con la reasignación, sin cambiar lo que ve el usuario en el formulario de cambio.
- Consulta con un único SP/webservice que alimente grilla y Excel.

**Non-Goals:**
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR` a `JKMT_CAMBIO_CLIENTES_PAGO` (cambiaría el manejo de
  respuesta del formulario; fuera de alcance).
- Historial de reasignaciones previas a la puesta en producción.
- Ubicación en el menú / permisos del formulario nuevo más allá de lo que haga `crear_formulario`.

## Decisions

### D1. Tabla `HIST_REASIG_SALDOS_A_FAVOR` sin FKs a clientes ni movimientos
Columnas: `COD_HIST_REASIG_SALDOS_A_FAVOR` (PK, `GEN_HIST_REASIG_SALDOS_A_FAVOR`), `FECHA_HORA TIMESTAMP`,
`COD_USUARIO`, `COD_MOVIMIENTO_FONDO`, `COD_TALONARIO`, `NRO_COMPROBANTE VARCHAR(15)`,
`COD_CLIENTE_ORIGEN`, `COD_CLIENTE_DESTINO`, `MONTO`, `SALDO`. Índices por `FECHA_HORA`,
`COD_CLIENTE_ORIGEN`, `COD_CLIENTE_DESTINO`. Nombres verificados ≤ 31 caracteres (máximo: 30).
- Sin FKs: `SALDOS_A_FAVOR` tiene FK a `CLIENTES` con `ON DELETE CASCADE`; un historial de auditoría no debe
  borrarse ni bloquear el borrado/unificación de clientes o movimientos. Alternativa descartada: FKs con
  `NO ACTION` (bloquearía `unir_clientes_repetidos` y bajas).
- `MONTO`/`SALDO` como `NUMERIC(18,2)`, igual que `SALDOS_A_FAVOR`, en vez del `DECIMAL(18,3)` preferido
  por convención: se copian valores de esa tabla y no se gana precisión.
- `COD_USUARIO` nullable: evita que la reasignación falle si el SP llega a producción antes que el JS (o
  si `_cod_usuario` viniera vacío). El spec exige que el formulario lo envíe; el null solo cubre la
  ventana de despliegue.

### D2. Lectura del estado previo dentro de `JKMT_CAMBIO_CLIENTES_PAGO`
Antes de los `UPDATE`, el SP lee `COD_CLIENTE`, `COD_TALONARIO`, `NRO_COMPROBANTE` de
`MOVIMIENTOS_FONDOS` y `SUM(MONTO)`, `SUM(SALDO)` de `SALDOS_A_FAVOR` del movimiento. Si
`COD_CLIENTE_ORIGEN IS DISTINCT FROM COD_CLIENTE_REC`, inserta el historial con `CURRENT_TIMESTAMP`. Todo
en el mismo SP → misma transacción del webservice. Alternativa descartada: trigger `AFTER UPDATE` en
`MOVIMIENTOS_FONDOS` (no conoce el usuario de la app y dispararía en otros circuitos que cambian el
cliente).
- Se conservan los nombres de parámetros existentes (`COD_MOVIMIENTO`, `COD_CLIENTE_REC`) sin prefijo `P_`
  y el nuevo se llama `COD_USUARIO`, por coherencia con la firma actual. Se agrega al final para no
  alterar el orden posicional.

### D3. SP de consulta `PROC_LIST_HIST_REASIG_SALDOS` sin contrato RESULTADO
`PROC_LIST_HIST_REASIG_SALDOS(FECHA_DESDE DATE, FECHA_HASTA DATE, COD_USUARIO INTEGER, COD_CLIENTE INTEGER)`
devuelve un dataset (fecha/hora, usuario, movimiento, comprobante, clientes origen/destino con `CODIGO` y
`NOMBRE`, monto, saldo). El rango usa `FECHA_HORA >= FECHA_DESDE AND FECHA_HORA < FECHA_HASTA + 1`
(incluye el día completo, resuelto en el SP). El filtro de cliente matchea origen **o** destino.
- No devuelve `RESULTADO`/`MENSAJE_ERROR`: el mismo dataset se exporta a Excel y esas columnas
  ensuciarían el archivo. La validación de fechas obligatorias la hace el JS; con fechas nulas el SP no
  devuelve filas. Mismo criterio que `listSaldoCuentas`.
- Se lee de la tabla directo dentro del SP (acceso vía SP, conforme a convención).

### D4. Webservices
- `anularCambioClientes`: `agregar_parametro_webservice` (`COD_USUARIO`, `Integer`) y `modificar_webservice`
  con `EXECUTE PROCEDURE JKMT_CAMBIO_CLIENTES_PAGO(@COD_MOVIMIENTO, @COD_CLIENTE_REC, @COD_USUARIO);`.
  Se mantiene el nombre (renombrarlo no aporta y rompe el evento).
- `PROC_LIST_HIST_REASIG_SALDOS`: `crear_webservice_desde_procedure`, linkeado al formulario nuevo.
  Verificar los tipos de los parámetros registrados (`Date`/`Integer`) contra `PARAMS_METODOS_WEBSERV`.

### D5. Formulario `abm/consulta_reasignaciones_saldos`
Módulo FONDOS (igual que `cambioClientesCobroNoImputado`). Controles (IDs): `FECHA_DESDE`, `FECHA_HASTA`,
`COD_USUARIO_FILTRO` (SELECT 2 con `DATASET` `SELECT CODIGO, DESCRIPCION FROM PROC_GET_USUARIOS`, el mismo
SP que expone `Get_Usuarios`; ~600 usuarios, por eso con búsqueda), `CODIGO_CLIENTE`, `NOMBRE_CLIENTE`,
`COD_CLIENTE` (oculto), `BTN_BUSCAR_CLIENTE` (abre `BrowserGetClientesXParam`), `BTN_LIMPIAR_CLIENTE`,
`BTN_CONSULTAR`, `BTN_EXPORTAR_EXCEL`, `BTN_IMPRIMIR_MOVIMIENTO`, `GRILLA_HISTORIAL`. Anchos solo por
`RESPONSIVE`. Funciones (`obtenerFiltros`, `validarFiltros`, `cargarGrilla`, `exportarExcel`,
`imprimirMovimiento`) en el `SCRIPT` del formulario; los eventos click solo las llaman.
- `INPUT DATE` (18) renderiza un `<input type="date">` nativo: el valor viaja como `YYYY-MM-DD` (el JS
  acepta también `DD/MM/YYYY`).
- Alternativa descartada para usuarios: browser de usuarios (no hay uno evidente y la lista es acotada).

## Risks / Trade-offs

- [Despliegue desfasado SP vs. JS] → `COD_USUARIO` nullable (D1); se aplican scripts, webservice y evento
  en la misma tanda.
- [Firma del SP cambia (riesgo ALTO por `JKMT_DONDE_SE_USA`)] → único consumidor, actualizado en el change;
  `JKMT_DONDE_SE_USA` es búsqueda de texto, se revalida antes de aplicar.
- [`_cod_usuario` no disponible en el contexto del evento] → verificar en la vista previa que llega un valor;
  si no, usar la variable global que documente el `AGENTS.md` del formulario.
- [Volumen de la consulta] → filtro de fechas obligatorio + índice por `FECHA_HORA`.

## Migration Plan

1. Aplicar scripts (tabla → SP modificado → SP de consulta) vía `jkmate-apply`.
2. Actualizar webservice `anularCambioClientes` y evento `CONTROL_FORM_11185232_CLICK`; compilar.
3. Crear formulario de consulta, webservices y dependencias; compilar.
- Rollback: re-aplicar la versión anterior de `JKMT_CAMBIO_CLIENTES_PAGO` (DDL extraído arriba, sin
  `COD_USUARIO`) y el SSQL anterior del webservice; la tabla puede quedar sin uso.

## Open Questions

- Ubicación del formulario nuevo en el menú y perfiles con acceso: se define con el cliente al publicar;
  no cambia specs ni tasks.
