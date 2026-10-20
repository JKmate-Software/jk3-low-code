## Why

En el formulario `mayor_contabilidad` (codProceso `100841194`), los filtros que el usuario deja en
blanco se envían a los webservices como cadena vacía (`''`) en vez de omitirse. La convención del
equipo es que un parámetro sin valor **no se incluya** en la llamada (o viaje como `undefined`), y
varios stored procedures asumen eso. El caso que ya está rompiendo en producción es
`PROC_ENCAB_REPORT_CONTABLE`: cuando el usuario no elige nada en `NIVEL_JERARQUIA`, el procedure
recibe `''` y falla, impidiendo imprimir el reporte.

El síntoma puntual es la punta de un problema general: en `llenarParametros()` hay ~81 asignaciones
`$("#control").val()` sin ninguna guarda, así que cualquier otro filtro vacío puede disparar el
mismo tipo de error contra cualquiera de los 11 webservices que el formulario consume.

## What Changes

- Se agrega una función `limpiarParametrosVacios(p)` en `eventos/100841194-FORM_SCRIPTS.js` que
  elimina del objeto de parámetros toda clave cuyo valor sea `''`, `null` o `undefined`.
- `llenarParametros()` pasa su objeto por esa función antes de devolverlo (`return` ≈ línea 898), con
  lo que quedan saneados sus tres únicos consumidores: `getDatos()` (línea 906), `consultarDatos()`
  (línea 925) y `mostrarReporte()` (línea 1030).
- El saneo elimina **solo** vacío/nulo. Los valores `0` y `"0"` se conservan: en este formulario todos
  los checkboxes y radios viajan como flags `0`/`1` (`INCLUIR_SALDO_ANTERIOR`,
  `VER_CODIGO_JERARQUICO`, `OCULTAR_SALDO_CERO`, `POR_CODIGO`, `MOSTRAR_COL`, `SOLO_MOVIMIENTO`,
  `EXCLUIR_IMPORTE_CERO`, entre otros) y un filtro por *falsy* genérico los borraría, cambiando el
  comportamiento de los listados.
- Con eso, `NIVEL_JERARQUIA` y `PNIVEL` (líneas 684 y 690, rama `estados_resultados`) dejan de
  llegar como `''` a `PROC_ENCAB_REPORT_CONTABLE` y el reporte de estados de resultados se imprime
  sin elegir nivel de jerarquía.
- No es **BREAKING** a nivel de contrato: ningún webservice ni procedure cambia de firma. Lo que
  cambia es qué parámetros se omiten en la llamada.

### Fuera de alcance

- `llenarparametrosAdic()`: no se sanea. Nunca se envía a un webservice — de todo lo que arma solo se
  leen `NOMBRE_METODO` (909, 939) e `ID_GRILLA` (977, 978, 982); el resto es código muerto que se
  calcula y se descarta. Queda anotado como observación en `design.md`.
- Los ~11 llamados sueltos a `WebserviceJKMT.Ejecutar` fuera de `llenarParametros()`: ya están
  defendidos individualmente (`SELEMP_ONSELECTITEM` con `if (value !== "")`, los `CHECK_*_CLICK` que
  mandan `{}` o un único valor de sesión, `PROC_GET_EMPRESA_X_COD` en `FORM_SCRIPTS:1321` con
  `if (CodEmpresa)`, y dos que ya aplican la convención a mano —
  `BTNEXPORTARCSV_CLICK.js:53` y `FORM_SCRIPTS.js:1266`).
- `api/cWebserviceJKMT.js`: `WebserviceJKMT.Ejecutar` reenvía `params` tal cual sin filtrar, pero es
  código de plataforma compartido por todos los formularios del sistema. No se toca.
- `PROC_ENCAB_REPORT_CONTABLE` y los 11 procedures de datos: no se modifican.

## Capabilities

### New Capabilities

- `mayor_contabilidad/filtros-opcionales-listados-contables`: cómo el formulario traduce los filtros
  de pantalla en parámetros de los webservices de datos y de encabezado de reporte, y qué debe pasar
  cuando un filtro opcional queda sin valor.

### Modified Capabilities

<!-- Ninguna: el formulario mayor_contabilidad no tiene specs previas en openspec/specs/. -->

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/100841194-mayor_contabilidad/eventos/100841194-FORM_SCRIPTS.js` — único archivo a
  editar. Evento `FORM_SCRIPTS` de ámbito formulario, ya existente: se edita el `.js` directamente
  (no corresponde `crear_evento_formulario`).
  - Alta de la función `limpiarParametrosVacios(p)`.
  - Modificación del `return` de `llenarParametros()` (≈ línea 898).

**Tools MCP para el cambio estructural**

- Ninguna. No se crean ni modifican controles, columnas de grilla ni eventos nuevos.
- Sí aplica el protocolo obligatorio de cierre: `compilar_y_previsualizar` + verificación en frío de
  `form.json` / `form.html`.

**Cambios de BD**

- Sin cambios de esquema. No hay DDL ni `INSERT`, así que no corresponde script en `db-scripts/`.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**

- Ninguna. El change no incorpora webservices, browsers ni reportes nuevos (el archivo hoy está
  vacío y sigue igual).

**Consumidores indirectos impactados (mismo objeto `parametros`)**

Al sanear en `llenarParametros()` cambian las llamadas a los 11 webservices de datos que el
formulario invoca según el valor de `FORM_ALIAS_HIDDEN`, además del webservice de encabezado
`PROC_ENCAB_REPORT_CONTABLE` (cod 112463, `DATASET_SQL`) que reciben los reportes Stimulsoft:
`PROC_BALANCE_COMPROBACION_JK3`, `PROC_LIST_MAYOR_TERCEROS_JK3`, `PROC_MAYOR_MODULOS_DET_JK3`,
`wsGetBalanceSumaSaldoJK3`, `PROC_GET_ESTADOS_RESUL_CC_X_NIV`, `PROC_LIST_ESTADOS_RESULTADOS`,
`PROC_LIST_CONTROL_MOV_CONTABLE`, `PROC_LIST_CONTROL_ASI_CONTABLE`, `wsListBalancePruebaTerceroJK3`,
`LIST_BALANCE_PRUEBA_3RO_CONTAB` y `ListarReporteLibroMayor`. Ninguno se modifica, pero todos deben
verificarse con filtros opcionales en blanco (ver `tasks.md`).
