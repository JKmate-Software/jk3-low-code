## Context

Ver proposal.md (Why). Estado actual:

- `cargarDatosCliente()` (`eventos/111741681-FORM_SCRIPTS.js`) llama al ws
  `PROC_GET_CREDITOS_X_NRO_DOC` (`SELECT * FROM PROC_GET_CREDITOS_X_NRO_DOC(@NRO_DOCUMENTO)`) con
  `_usuario.ALIAS`, arma el botón `REPORTE` por fila y llena `GRILLA_DATOS` (SELGRID, 1117411994).
- El SP devuelve una fila por crédito activo del cliente, con `PROPUESTA.LEGAJO` y el estado de deuda.
- `PROC_CONTRATOS_CLIENTES_PAR(COD_CLIENTE_ENT, COD_PROPUESTA_ENT, COD_PARCELA_ING)` tiene tres ramas;
  con `COD_PARCELA_ING < 0` y `COD_CLIENTE_ENT` nulo entra a la rama por propuesta, que devuelve una
  fila por contrato y por cliente de `CONTRATOS_CLIENTES` (se repite por cotitular).
- En DESARROLLO: 10.452 créditos activos, 1.319 sin propuesta y 12 propuestas con más de un contrato.

## Goals / Non-Goals

**Goals:**
- Que la definición de `PROPUESTA`, `DESCRIPCION` y `ESTADO_CONT` sea la de
  `PROC_CONTRATOS_CLIENTES_PAR`, sin copiar sus fórmulas.

**Non-Goals:**
- Modificar `PROC_CONTRATOS_CLIENTES_PAR` o el ws `contratosClientesPar` (7 consumidores).
- Cambiar el informe `ReporteCuotasCredito` o sus parámetros.
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR` al SP: es un dataset de grilla que hoy no lo usa.

## Decisions

### 1. El SP del formulario llama a `PROC_CONTRATOS_CLIENTES_PAR` (opción elegida por el desarrollador)
`PROC_GET_CREDITOS_X_NRO_DOC` hace:

```
cliente = FIRST 1 CLIENTES por NRO_DOCUMENTO          (sin cambios)
FOR SELECT COD_PROPUESTA, MAX(COD_CREDITO activo), MAX(COD_CREDITO)
    FROM CREDITOS  WHERE cliente, COD_PROPUESTA NOT NULL      (activos y no activos)
    GROUP BY COD_PROPUESTA
  COD_CREDITO = COALESCE(max activo, max de todos)
  FOR SELECT DISTINCT COD_CONTRATO, PROPUESTA, DESCRIPCION, ESTADO_CONT
      FROM PROC_CONTRATOS_CLIENTES_PAR(NULL, :COD_PROPUESTA, -1)   (incluye contratos de baja)
    SUSPEND
```

Ajuste durante la implementación (pedido del desarrollador): la primera versión aplicada filtraba
créditos activos y contratos sin baja. Ahora se ven todos, y el estado se lee en "Estado contrato".

Alternativas descartadas:
- Copiar las fórmulas en el SP del form: más rápido, pero dos definiciones del mismo dato.
- Cruzar los dos ws en JS: dos llamadas, deduplicación en el cliente y el SP igual necesitaba devolver
  `COD_PROPUESTA`.

### 2. Universo por créditos del cliente, no por `CONTRATOS_CLIENTES`
No se usa la rama por cliente (`COD_CLIENTE_ENT`) del ws: traería contratos donde el usuario es solo
cotitular o beneficiario, y el informe mostraría créditos de terceros en un portal de autogestión. Se
mantiene el límite actual: solo propuestas donde el usuario es el deudor del crédito.

### 3. Crédito del informe: el mayor activo y, si no hay, el mayor de todos
Ambos `MAX` se calculan en el mismo `GROUP BY` (siempre del cliente). Un crédito más nuevo anulado no le
gana a uno activo, pero una propuesta sin créditos activos igual tiene informe.

### 4. Deduplicación con `DISTINCT` sobre campos del contrato
`PROPUESTA`, `DESCRIPCION` y `ESTADO_CONT` dependen solo del contrato, así que `DISTINCT` por
`COD_CONTRATO` y esos tres campos colapsa las filas de cotitulares. Verificado en DESARROLLO con la
propuesta del crédito 26142 (dos contratos, dos filas).

### 5. Firma de salida
`COD_CREDITO`, `COD_CLIENTE`, `COD_CONTRATO`, `PROPUESTA VARCHAR(50)`, `DESCRIPCION VARCHAR(100)`,
`NOMBRE_TITULAR VARCHAR(100)`, `ESTADO_CONT VARCHAR(100)`: mismos tipos que `PROC_CONTRATOS_CLIENTES_PAR`.
Se renombran los campos (en vez de reusar `NRO_PROPUESTA`/`ESTADO_DEUDA`) para que el nombre diga lo que
contienen; el único consumidor es este formulario y se adapta en el mismo change.

### 6. Selección oculta con `FuncionesGrillas.ocultarSeleccion`
Se mantiene el SELGRID (GRID-01 de `preferencias-formularios.md`: formulario sin `NOMBRE_TABLA`). Se llama
`FuncionesGrillas.ocultarSeleccion("GRILLA_DATOS")` en `FORM_ONLOAD`, antes de `cargarDatosCliente()`, con la
grilla todavía vacía: deja `data-seleccion="0"`, que `llenarGrilla` respeta en cada carga
(`api/cFuncionesGrillas.js:788`). Es el patrón de otros formularios (`1002011580-planes_mov`,
`1002011660-crm_paso2`, `1000810165-panelcontroltelecobranzas`).

Descartado en la implementación: llamarla después de `llenarGrilla` dentro del callback. El smoke de
Playwright falló con `pageerror: Cannot read properties of undefined (reading 'style')` y pasó a verde al
moverla a `FORM_ONLOAD`.

## Risks / Trade-offs

- [Rendimiento: `PROC_CONTRATOS_CLIENTES_PAR` calcula ~38 columnas, subconsultas y `LIST_DETALLE_CONTRATOS`
  por contrato] → El volumen por cliente es chico (pocas propuestas). Verificar el tiempo de respuesta con
  un cliente de varias propuestas en la verificación.
- [Columnas de grilla: `ordenColumna` de `modificar_columna_grilla` podría referirse a `POSICION` o a
  `ORDEN`; `CONTROL_GRID_1117411994_2` tiene `POSICION` 3 y `ORDEN` 2] → Verificar por `ID` en `form.json`
  después de compilar y corregir si se modificó la columna equivocada.
- [Ventana entre el `ALTER` del SP y el cambio de columnas: la grilla muestra vacías las columnas
  renombradas] → Aplicar SP, columnas y JS en la misma sesión, solo en DESARROLLO.

## Migration Plan

1. Respaldo del SP actual en `rollback/` (ya escrito en la propuesta).
2. `jkmate-apply` aplica el script con la confirmación del programador.
3. Columnas de grilla + JS + compilación.
4. Rollback: ejecutar `rollback/proc-get-creditos-x-nro-doc-contratos-rollback.sql` y revertir columnas
   (`CAMPO` `NRO_PROPUESTA`/`ESTADO_DEUDA`, título "Estado de deuda") y la línea de JS.
