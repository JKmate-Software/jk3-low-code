## Context

Ver `proposal.md` - Why. Parte del change archivado `2026-10-13-amo-alta-masiva-mantenimiento-criptas`
(su `design.md` es la referencia de las Decisiones 1 a 10 que se citan acá).

Estado actual relevante:
- `PROC_INS_MANT_CRIPTAS_MASIVO` v3 (`aplicados/20261001-...-v3.sql`) graba `FECHA_INICIO` =
  `PRIMER_CUOTA` = 01/01 del año siguiente (A) e `IMPORTE` = precio anual, más
  `CONFIG_CUOTAS_PER_FECHAIMPORTE (A, precio anual)` y la cuota 1 (F a 31/12, primer cargo).
- `abm/consultageneralcliente` muestra, en la grilla de créditos y cuotas (`consCredCuoperPar` →
  `PROC_CONS_CRED_CUOPER_PAR`), `CO.FECHA_INICIO` y `CO.IMPORTE` de la configuración. Por eso el
  cliente ve 01/01/2027 y 1575. Una configuración del alta individual (en la misma captura, C-011)
  muestra la fecha y el importe cargados.
- El proceso anual `GENERAR_CUOTAS_PERIODICAS` (DDL leído el 2026-10-13):
  - parte de `FECHA_HASTA + 1` de la última cuota no anulada;
  - si la configuración no tiene cuotas, usa `PRIMER_CUOTA`, no `FECHA_INICIO`;
  - con `USAR_PRECIOS_CATEGORIA = 0`, toma el importe de `CONFIG_CUOTAS_PER_FECHAIMPORTE` vigente a
    la fecha de la cuota, y solo si no hay usa `CONFIG_CUOTAS_PERIODICAS.IMPORTE`.

  `CUOTAS_PERIODICAS_HASTA` (proyección que usa la consulta) tiene la misma regla de importe.
- El JS limpia la grilla ante cualquier cambio de cabecera (`MANT_CRIPTAS_limpiarGrilla`) y
  `MANT_CRIPTAS_generar` exige `MANT_CRIPTAS_ultimaBusqueda`.
- `PRIMER_CARGO` es una columna editable de una `SELGRID` paginada (DataTables). La API documentada
  de `FuncionesGrillas` (`skills/api/api-grillas.md`) no tiene forma de escribir una celda ni de
  seleccionar una fila por clave.

## Goals / Non-Goals

**Goals:**
- Que la configuración del alta masiva se vea en la consulta general igual que la del alta
  individual, sin cambiar lo que se cobra en los años siguientes.
- Que la cabecera nunca deje la grilla vacía si había una búsqueda.

**Non-Goals:**
- Modificar `PROC_CONS_CRED_CUOPER_PAR`, `abm/consultageneralcliente`, el proceso anual o el alta
  individual.
- Corregir en este change el alert "error" de la consulta general: solo se diagnostica (tarea 5.1).
- Cambiar la firma de los SP o de los webservices.

## Decisions

**1. Configuración con primer cargo: `FECHA_INICIO` = F e `IMPORTE` = primer cargo;
`PRIMER_CUOTA` sigue en A.**
En v4, el valor de `FECHA_INICIO` se resuelve una vez por tanda:
`V_FECHA_INICIO_CONF = IIF(V_INICIAR_SIG = 1, A, F)`. `IMPORTE` se resuelve por línea:
`IIF(V_INICIAR_SIG = 1, precio anual, primer cargo)`.
- `PRIMER_CUOTA` queda en A en los dos casos. Así, si la cuota 1 se anula, el proceso anual arranca
  igual el 01/01 y no vuelve a cobrar el año en curso por el precio anual.
- `CONFIG_CUOTAS_PER_FECHAIMPORTE (A, precio anual)` no cambia. Como es la fila vigente para toda
  cuota desde A, las cuotas de 2027 en adelante salen por el precio anual y no por `IMPORTE`.
- `FECHA_BAJA` por estado de deuda inactivo pasa a ser `V_FECHA_INICIO_CONF`, para conservar la regla
  "baja en su misma fecha de inicio".

Alternativa descartada: cambiar `PROC_CONS_CRED_CUOPER_PAR` para mostrar la cuota 1. Es un SP
compartido de la consulta general y cambiaría lo que se ve para todas las configuraciones.

**2. Redondeo a entero en `PROC_LIST_CRIPTAS_INI_MANT` v4.**
`PRIMER_CARGO = ROUND(:PRECIO_ANUAL * :V_MESES / 12, 0)`. Cambia la Decisión 9 del change
anterior. El SP masivo sigue aceptando decimales en el BLOB, porque el operador puede editar la fila.

**3. Corrección de datos con un `UPDATE` acotado e idempotente (`UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql`).**
Solo toca las configuraciones que cumplen todo esto:
- tienen su aviso en `MENSAJES_CLIENTES`:
  `MENSAJE = 'Alta masiva de mantenimiento de cripta (configuracion ' || COD_CONFIGURACION || ')'`
  (Decisión 5 del change anterior);
- todavía tienen `FECHA_INICIO = PRIMER_CUOTA`, es decir, el valor que grabó la v3 y que nadie cambió
  a mano;
- tienen la cuota 1, pago 1, no anulada.

`FECHA_INICIO` y `IMPORTE` se toman de esa cuota. Las configuraciones sin cuota ("Iniciar el año
siguiente") no se tocan, porque ya cumplen la regla nueva. Si se corre dos veces, la segunda no
encuentra filas, porque `FECHA_INICIO` ya no es igual a `PRIMER_CUOTA`.
- Es una excepción a "acceso solo vía SP" (`firebird-conventions`): es un script de migración de una
  sola vez, aplicado por el flujo de `db-scripts`, no lógica de negocio.

**4. Repetir la búsqueda al cambiar la cabecera, en lugar de limpiar la grilla.**
`MANT_CRIPTAS_limpiarGrilla` se reemplaza en los tres disparadores (`PLANTILLA_ONSELECTITEM`,
`CHK_INICIAR_ANIO_SIGUIENTE_CHANGE` y el `change` de `FECHA_INICIO` en `onLoad`) por
`MANT_CRIPTAS_cabeceraCambiada()`:
- si hay `MANT_CRIPTAS_ultimaBusqueda` y `MANT_CRIPTAS_validarCabecera()` da vacío, ejecuta
  `MANT_CRIPTAS_ejecutarBusqueda` con los filtros de la última búsqueda y la cabecera nueva. No avisa
  si queda vacía, como en el refresco posterior a generar;
- si no, limpia la grilla como hoy.

Los filtros salen de la última búsqueda y no de los controles, para que un filtro tipeado y no buscado
no se aplique sin que el operador lo sepa. El sugerido se sigue calculando solo en el SP (Decisión 8
del change anterior).
- Alternativa descartada: poner `PRIMER_CARGO` en 0 en JS sin volver a consultar. Duplica la regla
  del SP y, al destildar, no hay de dónde recuperar el sugerido.

**5. Leyenda de la casilla con la fecha concreta.**
`MANT_CRIPTAS_actualizarLeyenda()` escribe en el `<small>` del contenedor de la casilla
(`$("#CHK_INICIAR_ANIO_SIGUIENTE").closest(".form-group").find("small")`) el texto
"El mantenimiento empieza el 01/01/AAAA, sin primer cargo." (AAAA = año de `FECHA_INICIO` + 1).
Se llama en `onLoad` y en cada cambio de `FECHA_INICIO`.
- La `AYUDA` estática del control queda como respaldo, con el mismo texto sin año.
- El `TITULO` de la casilla pasa a "Sin primer cargo (empieza el año siguiente)".

**6. Carga en serie sobre los datos de la grilla, no sobre el DOM.**
`MANT_CRIPTAS_aplicarPrimerCargo()` hace esto:
- valida `PRIMER_CARGO_SERIE` con `MANT_CRIPTAS_importe` (> 0);
- toma `FuncionesGrillas.data(GRILLA).filas` (todas las páginas), pone `PRIMER_CARGO` en cada fila y
  vuelve a llenar la grilla con `FuncionesGrillas.llenarGrilla`, manteniendo
  `modoEdicionCompleta("1")`.

Se descartó escribir los `<input>` de la grilla, porque DataTables solo tiene en el DOM la página
visible. Se pierde la selección: la spec lo acepta y el operador selecciona después.
- Con `CHK_INICIAR_ANIO_SIGUIENTE` marcada, `PRIMER_CARGO_SERIE` y `BTN_APLICAR_PRIMER_CARGO` se
  deshabilitan.
- Antes de rellenar, cada fila se limpia de las propiedades internas que agrega la grilla (por
  ejemplo `_valores`), si `llenarGrilla` no las tolera. Se verifica en la tarea 4.6.

**7. Filtros de fecha de construcción: `eliminar_control`.**
Se eliminan los dos controles y se quitan `P_FECHA_CONS_DESDE` y `P_FECHA_CONS_HASTA` de
`MANT_CRIPTAS_parametrosBusqueda`. Para el webservice son opcionales y se omiten. El SP no cambia su
firma. La lógica del filtro queda sin uso, pero no estorba.

## Risks / Trade-offs

- **[`IMPORTE` muestra el primer cargo aunque desde 2027 se cobre el anual]** → Es el mismo
  comportamiento del alta individual, y el cliente lo pidió así (exploración, 2026-10-13). El precio
  real sale de `CONFIG_CUOTAS_PER_FECHAIMPORTE`.
- **[Repetir la búsqueda pierde las ediciones y la selección]** → Se acepta: la cabecera cambia el
  sugerido. Con la carga en serie (Decisión 6), volver a cargar el importe es un clic.
- **[`llenarGrilla` con filas ya pintadas]** → La tarea 4.6 lo verifica en DESARROLLO. Si falla, se
  rearma el arreglo con solo las columnas del SP.
- **[El `UPDATE` alcanza configuraciones de otro origen]** → El filtro por el texto exacto del aviso
  con el código de la configuración solo coincide con las del alta masiva.
- **[El alert "error" sigue mientras no se diagnostique]** → La tarea 5.1 lo documenta. Si la causa
  está en un SP compartido, se abre otro change.

## Migration Plan

1. Con confirmación del desarrollador, aplicar en DESARROLLO, en este orden:
   `PROC_LIST_CRIPTAS_INI_MANT-v4.sql`, `PROC_INS_MANT_CRIPTAS_MASIVO-v4.sql` y
   `UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql`. En DESARROLLO el `UPDATE` no debería afectar filas.
2. Cambiar los controles y el JS y compilar.
3. En Tepic: aplicar los dos SP y después el `UPDATE`. Antes y después, correr el `SELECT` de control
  que trae el script.

Rollback:
- volver a aplicar `aplicados/20261005-PROC_LIST_CRIPTAS_INI_MANT-v3.sql` y
  `aplicados/20261001-PROC_INS_MANT_CRIPTAS_MASIVO-v3.sql`;
- revertir los datos con el `UPDATE` inverso que trae comentado el script
  (`FECHA_INICIO = PRIMER_CUOTA`, `IMPORTE` = `CONFIG_CUOTAS_PER_FECHAIMPORTE.IMPORTE` en
  `PRIMER_CUOTA`).
