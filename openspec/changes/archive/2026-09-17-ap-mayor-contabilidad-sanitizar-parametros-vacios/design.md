## Context

Ver `proposal.md` — Why para la motivación.

Estado actual relevante de `JK3-ADA/Forms/100841194-mayor_contabilidad/eventos/100841194-FORM_SCRIPTS.js`:

- `llenarParametros()` (línea 580) arma el objeto de parámetros con un `if/else if` de ~10 ramas
  según `FORM_ALIAS_HIDDEN`. Suma ~184 asignaciones a `parametros.*`, de las cuales ~81 son
  `$("#control").val()` directo sin guarda.
- El patrón defensivo ya existe pero aplicado a mano y salteado — conviven tres formas:
  `if ($('#ncliente').val()) { parametros.COD_CLIENTE = ...; }`,
  `filtroModulos == "" ? undefined : filtroModulos` (`BTNEXPORTARCSV_CLICK.js:53` y
  `FORM_SCRIPTS.js:1266`), y asignación cruda sin guarda (el caso de `NIVEL_JERARQUIA`).
- `llenarParametros()` tiene exactamente tres consumidores: `getDatos()` (906), `consultarDatos()`
  (925) y `mostrarReporte()` (1030).
- `mostrarReporte()` entrega el objeto completo a `ReporteJKMT.stimulsoft`. El reporte Stimulsoft lo
  reparte entre sus webservices linkeados: el de datos y el de encabezado
  `PROC_ENCAB_REPORT_CONTABLE`. Por eso un parámetro sucio rompe el encabezado aunque no le
  pertenezca a esa consulta.
- `api/cWebserviceJKMT.js` (`WebserviceJKMT.Ejecutar`, ≈ línea 59) reenvía `params` tal cual: solo le
  agrega `_nombreMetodo_`, `_COD_PROCESO_SISTEMA_` y `_coddesarrollador_`. No filtra nada.

Convención de la empresa (`convenciones-jkmate:jk3-javascript-conventions`): "Nulos como `undefined`
/ campo omitido, no `null` explícito". El change formaliza esa convención en un único punto del
formulario en lugar de repetirla control por control.

## Goals / Non-Goals

**Goals:**

- Un único punto donde se decide qué parámetro se omite, en vez de ~81 guardas manuales que se
  siguen olvidando al agregar un filtro nuevo.
- Que el criterio de omisión sea explícito y acotado (`''` / `null` / `undefined`), auditable de un
  vistazo.
- Que agregar un filtro nuevo a `llenarParametros()` quede cubierto por defecto, sin que el
  desarrollador tenga que acordarse de la guarda.

**Non-Goals:**

- No se unifica el estilo de las guardas manuales que ya existen (`if ($('#x').val())`,
  `== "" ? undefined :`). Quedan redundantes pero inocuas; tocarlas ampliaría la superficie de
  regresión sin beneficio funcional.
- No se limpia el código muerto de `llenarparametrosAdic()` (ver Decisión 3).
- No se corrige el saneo a nivel plataforma (`api/cWebserviceJKMT.js`), aunque sería el lugar
  conceptualmente correcto (ver Decisión 4).

## Decisions

### Decisión 1 — Sanear en el `return` de `llenarParametros()`, no en cada asignación

Se agrega `limpiarParametrosVacios(p)` y `llenarParametros()` pasa su objeto por ahí antes de
devolverlo (`return` ≈ línea 898).

*Por qué:* `llenarParametros()` es el cuello de botella natural — sus tres consumidores cubren el
100% de las llamadas afectadas, incluida la ruta del reporte donde aparece el bug. Un solo punto de
cambio, y las ~10 ramas del `if/else if` quedan cubiertas sin editarlas.

*Alternativas descartadas:*

- **Guarda puntual solo en `NIVEL_JERARQUIA` / `PNIVEL` (684, 690).** Arregla el síntoma reportado y
  nada más; los otros ~80 casos siguen latentes. Descartada explícitamente por el desarrollador.
- **Agregar la guarda en las ~81 asignaciones.** Mismo resultado funcional con ~81 oportunidades de
  equivocarse, y no protege al próximo filtro que se agregue.
- **Sanear dentro de `getDatos()`/`consultarDatos()`/`mostrarReporte()`.** Tres puntos en vez de uno,
  con el riesgo de que un cuarto consumidor futuro se olvide.

### Decisión 2 — Comparación estricta contra `''`, `null` y `undefined`; nunca *falsy*

```js
function limpiarParametrosVacios(p) {
    for (let k in p) {
        if (p[k] === '' || p[k] === null || p[k] === undefined) {
            delete p[k];
        }
    }
    return p;
}
```

*Por qué:* en este formulario todos los checkbox y radio viajan como flags `0`/`1`
(`INCLUIR_SALDO_ANTERIOR`, `VER_CODIGO_JERARQUICO`, `OCULTAR_SALDO_CERO`, `POR_CODIGO`,
`MOSTRAR_COL`, `SOLO_MOVIMIENTO`, `EXCLUIR_IMPORTE_CERO`, `SIN_TERCERO`, `REDONDEADO`…). Un
`if (!p[k])` borraría todos los `0` y volvería el listado inconsistente de forma silenciosa — el
peor tipo de regresión, porque no falla: devuelve datos distintos.

*Alternativas descartadas:*

- `if (!p[k]) delete p[k];` — borra los `0`, ver arriba.
- Asignar `undefined` en vez de `delete`. Funciona (`undefined` no se serializa), pero deja la clave
  presente en el objeto, lo que complica depurar qué se mandó realmente. `delete` deja el objeto
  igual a lo que viaja.
- Devolver una copia nueva en vez de mutar. `llenarParametros()` ya construye el objeto desde cero en
  cada llamada y nadie retiene una referencia previa, así que la copia solo agregaría indirección.

`let k` (no `const`) por la regla de estilo de `jk3-javascript-conventions`: variables siempre
`let`/`var`, nunca implícitas.

### Decisión 3 — `llenarparametrosAdic()` queda sin sanear

*Por qué:* su resultado nunca se envía a un webservice. De todo lo que arma, solo se leen
`NOMBRE_METODO` (909, 939) e `ID_GRILLA` (977, 978, 982). El resto (`FEC_DESDE`, `FEC_HASTA`,
`EJERCICIO`, `CUENTAS`, `DESDE`, `HASTA`, `POR_COD`, `COD_EMPRESA_ENTRADA`, `RAZON_SOCIAL`,
`NOMBRE_FANTASIA`, `CUIT_EMP`, `DESC_REPORTE`, `PERIODO_DESDE`, `PERIODO_HASTA`) se calcula y se
descarta: es código muerto.

Sanearlo no arreglaría nada y limpiarlo es una refactorización de otro alcance, con su propio riesgo
de verificación. Queda anotado acá como deuda técnica conocida, no como tarea de este change.

### Decisión 4 — No tocar `api/cWebserviceJKMT.js`

`WebserviceJKMT.Ejecutar` sería el lugar conceptualmente correcto para aplicar la convención una sola
vez para todo el sistema. Se descarta porque es código de plataforma compartido por todos los
formularios: cambiar ahí el contrato de envío impactaría cientos de llamadas fuera del alcance de
este change y fuera de lo que este equipo puede verificar.

Si el equipo quiere llevarlo a plataforma más adelante, este change no lo impide — el saneo local
pasa a ser redundante, no conflictivo.

### Decisión 5 — No modificar `PROC_ENCAB_REPORT_CONTABLE`

Hacer que el procedure tolere `''` como `NULL` sería defensa en profundidad, pero es un objeto
compartido por todos los reportes contables del sistema. Cambiarlo exige dimensionar consumidores y
clasificar riesgo, y el problema se resuelve completo del lado del formulario. Decisión ya tomada por
el desarrollador en la exploración.

## Risks / Trade-offs

- **[Regresión silenciosa: un SP que hoy depende de recibir `''`]** → Es el riesgo principal. Los 11
  webservices de datos (`PROC_BALANCE_COMPROBACION_JK3`, `PROC_LIST_MAYOR_TERCEROS_JK3`,
  `PROC_MAYOR_MODULOS_DET_JK3`, `wsGetBalanceSumaSaldoJK3`, `PROC_GET_ESTADOS_RESUL_CC_X_NIV`,
  `PROC_LIST_ESTADOS_RESULTADOS`, `PROC_LIST_CONTROL_MOV_CONTABLE`,
  `PROC_LIST_CONTROL_ASI_CONTABLE`, `wsListBalancePruebaTerceroJK3`,
  `LIST_BALANCE_PRUEBA_3RO_CONTAB`, `ListarReporteLibroMayor`) hoy reciben `''` en filtros opcionales
  y funcionan. Si alguno tiene lógica del tipo `if (:FILTRO = '')`, omitir la clave le cambia el
  camino de ejecución. → Mitigación: recorrer los 10 valores de `FORM_ALIAS_HIDDEN` con los filtros
  opcionales en blanco, en consulta **y** en impresión, comparando contra el resultado previo al
  cambio (ver `tasks.md`).

- **[El saneo se solapa con los `delete` de `consultarDatos()` (930-938)]** → Conceptualmente son
  independientes: uno quita claves vacías, el otro quita claves de encabezado que no van al
  webservice de datos. No deberían interferir, pero hay que verificarlo contra el código, no
  asumirlo.

- **[Un parámetro obligatorio que hoy llega vacío deja de llegar]** → Si algún SP declara obligatorio
  un parámetro que el formulario a veces manda vacío, hoy falla con un error de dato y después
  fallaría con un error de parámetro faltante. Cambia el mensaje, no el hecho de que falle. Se
  detecta en la misma pasada de verificación.

- **[Las guardas manuales quedan redundantes]** → Trade-off aceptado. `if ($('#ncliente').val())` y
  `== "" ? undefined :` siguen ahí sin hacer daño. Unificarlas ampliaría la superficie de regresión a
  cambio de estética.

## Migration Plan

Sin migración de datos ni de esquema. Despliegue = editar el `.js` del evento existente +
`compilar_y_previsualizar`.

Rollback: revertir el commit del `.js` y volver a compilar. El cambio es aditivo y está contenido en
un único archivo, sin estado persistido que deshacer.
