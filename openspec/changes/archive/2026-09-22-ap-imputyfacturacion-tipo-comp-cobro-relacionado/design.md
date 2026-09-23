## Context

Ver `proposal.md` — Why para la motivación. Lo que importa acá es la cadena real que decide el tipo
de comprobante al imputar, y dónde está el punto de cambio.

**Cadena completa (verificada en código):**

1. El operador selecciona cuotas en `GRILLACUOTAS` →
   `imputyfacturacion/FORM_SCRIPTS.js:1890` `cargarTiposCompSemiMostrador()`.
2. → `FORM_SCRIPTS.js:1908`
   `Talonario_SinJS.CargarTiposComprobantes_X_SemiMostrador(perfil, usuario, modulo, codEmpresa, 'Factura', SES_COD_TRANSACCION)`.
3. → `FrameTalonario_SinJS/FORM_SCRIPTS.js:201` arma los parámetros (con
   `IN_TIPO_COMPROBANTE = "Factura"` fijo) y llama al webservice `XPROC_GET_TIPOS_COMP_YF` con
   `IN_FILTRO = COD_TRANSACCION`.
4. → `XPROC_GET_TIPOS_COMP_YF` es un envoltorio: `SELECT DISTINCT ... FROM XPROC_GET_TC_TAL(...) WHERE SALIDA = 0`.
5. → **`XPROC_GET_TC_TAL`** es quien decide. El combo se llena con lo que devuelve.
6. El tipo elegido vuelve al procedure de proceso como `COD_TIPO_COMPROBANTE_FC_ENT`
   (`imputyfacturacion/FORM_SCRIPTS.js:2508` y `2547`).

**Estado actual de `XPROC_GET_TC_TAL`** (8 parámetros de entrada; salida
`COD_TIPO_COMPROBANTE`, `COD_TALONARIO`, `SALIDA`, `MOTIVO_SALIDA`):

1. Si las cuotas seleccionadas son de más de una empresa → `SALIDA = 1`,
   `'HAY EMPRESAS DISTINTAS SELECIONADAS'`.
2. `COD_TIPO_COMPROBANTE_SEMI = (SELECT FIRST 1 COD_TIPOCOMP_FACT_ASOCIADA FROM SEMI_PAGOS_MOSTRADOR WHERE COD_TRANSACCION = :IN_FILTRO AND SELECCION = 1)`.
3. `TMPINT` = `COUNT(1)` de tipos del usuario/perfil/módulo/talonario activo/categoría de IVA,
   **con `AND TM.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_SEMI`**.
4. Si `TMPINT > 1` → `SALIDA = 1`, `'HAY MAS DE UN RESULTADO'`.
5. Si `TMPINT < 1` → recuenta **sin** esa condición; si sigue `< 1` → `SALIDA = 1`,
   `'NO HAY RESULTADOS'`; si no, devuelve con `FOR SELECT` **todos** los tipos del usuario/perfil.
6. Si `TMPINT = 1` → `SELECT ... INTO` de ese único tipo y `SUSPEND`.

El paso 3 es la traducción incorrecta del join del Delphi. Acá va el cambio.

Restricciones que condicionan el diseño:

- La firma no puede cambiar: `XPROC_GET_TIPOS_COMP_YF` y `XPROC_GET_TALONARIOS_YF` invocan el
  procedure posicionalmente y proyectan sus cuatro campos de salida.
- El mismo cuerpo de procedure se distribuye a instalaciones que no son Honduras, así que el
  comportamiento nuevo tiene que quedar detrás de un guard de runtime.
- El procedure ya validó la coherencia de empresa entre cuotas antes de llegar al punto de cambio
  (paso 1).

## Goals / Non-Goals

**Goals:**

- Replicar la semántica del `{$IFDEF PRJ_HONDURAS}` de `FiltrarTiposComprobantes`
  (`UFacturacionMostrador.pas:3198` y la query de `:3208`) dentro de `XPROC_GET_TC_TAL`, incluidos
  sus filtros por usuario y por empresa.
- Que una instalación sin `PRJ_HONDURAS` se comporte byte por byte como hoy.
- Que una instalación con `PRJ_HONDURAS` pero sin filas aplicables en
  `TIPOS_COMPROBANTES_RELACIONADOS` también se comporte como hoy.

**Non-Goals:**

- No se replica el `MiMsgBox` del Delphi que avisa al operador cuando las empresas de los tipos de
  cobro predeterminados difieren entre cuotas. Ver "Open Questions".
- No se toca `PROC_VALIDAR_PROCESAR_PAGOS_YF`. Ver `proposal.md` — Fuera de alcance.
- No se toca `PROC_GET_TC_TAL` (la variante sin `X`, de los otros ~28 formularios).
- No se agrega parámetro de entrada al procedure: cambiaría la firma y los dos envoltorios.

## Decisions

### El guard es `TABLA_PRECOMPILADORES`, no un parámetro ni una variante de objeto

El equivalente en BD del `{$IFDEF PRJ_HONDURAS}` del Delphi es el patrón que ya usan otros
procedures de esta base (`CONSULTA_CAJA`, entre otros):

```sql
DECLARE VARIABLE ES_HONDURAS SMALLINT;
...
ES_HONDURAS = 0;
IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_HONDURAS')) THEN
  ES_HONDURAS = 1;
```

Se evalúa una sola vez al principio del procedure y se usa como condición en las sentencias
afectadas. En esta instancia `TABLA_PRECOMPILADORES` tiene exactamente una fila, `PRJ_HONDURAS`.

Razón: es el mecanismo ya establecido, se lee igual que el `IFDEF` original, y hace que el diff sea
revisable como "lo viejo sigue ahí, lo nuevo cuelga de una condición". No requiere insertar ninguna
fila: el dato ya está cargado.

Alternativa considerada: crear un `XPROC_GET_TC_TAL_HONDURAS` aparte y elegir cuál llamar. Se
descarta porque habría que bifurcar también los dos envoltorios, y deja dos cuerpos que hay que
mantener en paralelo — justamente lo que el precompilador evita.

### La condición de igualdad pasa a ser pertenencia al conjunto de relacionados

Donde hoy hay `AND TM.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_SEMI`, queda una condición que
cubre los dos casos sin duplicar la consulta:

```sql
AND ( ( :ES_HONDURAS = 0 AND TM.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_SEMI )
   OR ( :ES_HONDURAS = 1 AND EXISTS (
          SELECT 1
          FROM TIPOS_COMPROBANTES_RELACIONADOS TCR
          INNER JOIN TIPOS_COMPROBANTES A ON A.COD_TIPO_COMPROBANTE = TCR.COD_TIPO_COMPROBANTE
          WHERE TCR.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_SEMI
            AND TCR.COD_TIPO_COMPROBANTE_ASOCIADO = TC.COD_TIPO_COMPROBANTE
            AND A.COD_EMPRESA = TC.COD_EMPRESA ) ) )
```

El filtro por usuario ya está cubierto: la consulta parte de `TIPOS_COMPRO_USU_ASIG TC` con
`TC.COD_USUARIO = :IN_COD_USUARIO`. Lo que falta hoy y el Delphi sí tiene es la comparación de
empresa contra el tipo **origen** (`A.COD_EMPRESA = TC.COD_EMPRESA`), que se suma dentro del
`EXISTS`.

Alternativa considerada: un `INNER JOIN` a `TIPOS_COMPROBANTES_RELACIONADOS`, como el Delphi. Se
prefiere `EXISTS` porque el join tendría que ser condicional al precompilador —no se puede agregar un
`INNER JOIN` que solo aplique a veces sin duplicar la sentencia entera—, y porque evita multiplicar
filas cuando un tipo aparece como asociado de varias relaciones.

### Bajo Honduras, más de un resultado es lo normal, no un error

Hoy `TMPINT > 1` corta con `SALIDA = 1` / `'HAY MAS DE UN RESULTADO'`, y como los dos envoltorios
filtran por `SALIDA = 0`, el efecto neto es **combo vacío**. Con la igualdad eso era casi imposible;
con la relación es el caso corriente (en esta instancia, hasta 66 asociados para un mismo tipo
origen).

El propósito del combo es que el operador elija entre los tipos habilitados, así que bajo
`PRJ_HONDURAS` la rama de corte no debe dispararse:

```sql
IF (:TMPINT > 1 AND :ES_HONDURAS = 0) THEN
BEGIN
  SALIDA = 1;
  MOTIVO_SALIDA = 'HAY MAS DE UN RESULTADO';
  SUSPEND;
END
```

y el camino `TMPINT >= 1` devuelve las filas con un `FOR SELECT ... DO SUSPEND` en vez del
`SELECT ... INTO` de una sola fila. Con `TMPINT = 1` el `FOR SELECT` devuelve exactamente la misma
fila que hoy, así que el camino no-Honduras no cambia de comportamiento.

Sin este ajuste el change no tendría efecto observable: ampliar el conjunto de candidatos y a la vez
cortar cuando hay más de uno se cancelan entre sí.

### El `COUNT(1)` cuenta filas tipo×talonario, no tipos distintos

La consulta de conteo une `TALONARIOS_TIPOS_COMPROBANTES`, `TALONARIOS_ACTIVOS`,
`TALONARIOS_ALICUOTAS` y `DET_PERFIL_TALONARIO`, así que un mismo tipo con dos talonarios activos ya
cuenta 2. En el camino actual eso alcanza para disparar `'HAY MAS DE UN RESULTADO'` y vaciar el
combo, sin que haya dos tipos en juego.

Se deja constancia pero **no se corrige acá**: cambiar el `COUNT(1)` a
`COUNT(DISTINCT TC.COD_TIPO_COMPROBANTE)` alteraría el comportamiento del camino no-Honduras, que
este change se compromete a no tocar. Bajo `PRJ_HONDURAS` el punto queda neutralizado igual, porque
la rama de corte no se evalúa. Si se confirma que es un defecto real en los otros entornos, va como
change aparte.

### Fallback: la rama `TMPINT < 1` se conserva tal cual

Si el tipo de la factura no tiene ningún relacionado válido, `TMPINT` da 0 y se entra a la rama que
recuenta sin la condición y, si hay resultados, lista todos los tipos del perfil. Es exactamente el
comportamiento de hoy cuando el tipo de la cuota no está habilitado para el usuario. No se modifica:
garantiza que una instalación con `PRJ_HONDURAS` pero sin relaciones cargadas siga funcionando igual.

## Risks / Trade-offs

- **[El combo pasa a ofrecer varios tipos donde hoy ofrece uno]**
  → Es el objetivo del change, pero cambia lo que ve el operador sin que nadie toque configuración.
  En esta instancia los tipos origen presentes en `SEMI_PAGOS_MOSTRADOR` tienen entre 27 y 66
  asociados, así que el combo puede pasar de 1 opción a decenas. Mitigación: confirmar con el
  desarrollador, antes de aplicar, que ese es el comportamiento esperado —es el del Delphi— y revisar
  si el orden de la lista necesita un criterio explícito.

- **[Un combo largo es un cambio de UX, no solo de datos]**
  → El Delphi ordena por `TC.DESCRIPCION`. `XPROC_GET_TIPOS_COMP_YF` hace `SELECT DISTINCT` sin
  `ORDER BY`. Mitigación: verificar en la prueba manual que el combo sea usable; si no lo es, el
  orden se resuelve en el envoltorio, no acá.

- **[Riesgo MEDIO por cambio de lógica interna con firma intacta]**
  → Dos consumidores directos, un solo formulario ejercitándolo (ver `proposal.md` — Impact), y todo
  detrás del precompilador. Mitigación: rollback = reejecutar el `ALTER PROCEDURE` con el cuerpo
  anterior, guardado antes de aplicar.

- **[El encoding del `ALTER PROCEDURE` puede romper literales]**
  → La base es `ISO8859_1`. Verificado al extraer el respaldo de `PROC_VALIDAR_PROCESAR_PAGOS_YF`:
  ese procedure tiene 29 literales acentuados, 4 de los cuales se **comparan** contra datos
  (`'Nota de débito'`, `'Nota de crédito'`), y reguardarlos en UTF-8 los rompería.
  `XPROC_GET_TC_TAL` hoy no tiene literales acentuados —sus mensajes son
  `'HAY EMPRESAS DISTINTAS SELECIONADAS'`, `'HAY MAS DE UN RESULTADO'`, `'NO HAY RESULTADOS'`—, así
  que el riesgo es menor, pero el script debe seguir la convención del repo: **sin acentos**, y
  ejecutarse con charset de conexión `ISO8859_1`.

## Migration Plan

1. Extraer y guardar el cuerpo actual de `XPROC_GET_TC_TAL` como respaldo de rollback.
2. Escribir el `ALTER PROCEDURE` en `db-scripts/imputyfacturacion/pendientes/`.
3. Mostrar el script al desarrollador y esperar confirmación explícita. No ejecutarlo antes.
4. Tras la confirmación y la ejecución, mover el script a `db-scripts/imputyfacturacion/aplicados/`
   con prefijo de fecha (`AAAAMMDD-nombre.sql`).
5. Rollback: reejecutar el `ALTER PROCEDURE` del paso 1.

No hay migración de datos: el esquema no cambia, `TIPOS_COMPROBANTES_RELACIONADOS` ya está poblada y
`TABLA_PRECOMPILADORES` ya tiene la fila `PRJ_HONDURAS`.

## Open Questions

- **¿Hace falta avisarle al operador cuando una relación queda excluida por diferencia de empresa?**
  El Delphi muestra un `MiMsgBox` cuando las empresas de los tipos de cobro predeterminados de las
  cuotas seleccionadas difieren entre sí. El filtro por empresa dentro del `EXISTS` ya impide ofrecer
  un tipo de otra empresa —simplemente no aparece en el combo—, así que no hay riesgo de cruzar
  empresas. Lo que queda abierto es si ese descarte debe ser silencioso o avisado. Es decisión de
  negocio; si la respuesta es que hace falta el aviso, va como change aparte, porque agregaría un
  `MOTIVO_SALIDA` nuevo al contrato.

- **¿El combo necesita un orden explícito?** Ver Risks. Depende de cuántas opciones termine
  mostrando en la práctica.
