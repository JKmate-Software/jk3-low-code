## Context

Motivación en proposal.md ("Why").

- `ReporteConfigCuotasPeriodicas` (1008416) tiene dos datasets: `PROC_GET_CUOTAS_PERIODICAS`
  (COD_METODO_WEBSERVICE 1111651) y `PROC_GET_EMPRESA_X_COD` (100801062).
- Los importes tienen `StiNumberFormatService` con `DecimalDigits: 0` y `DecimalSeparator: ","`:
  - filas: `Text5` MONTO, `Text41` TOTAL y `Text50` DESCUENTO;
  - pie: `Text70` Sum(TOTAL), `Text34` Sum(TOTAL_CANCELADO), `Text40` Sum(TOTAL_PEND) y `Text43`
    Sum(TOTAL_PEND_FECHA);
  - `Text42` PUNITORIO no tiene formato.
- El nombre del dataset aparece 33 veces en el JSON: Dictionary, `DataSourceName` de la banda de datos
  y expresiones `{PROC_GET_CUOTAS_PERIODICAS.*}`.
- El reporte también referencia `CATEGORIA`, `COBRADOR_CAB` y `FECHA_RENDICION`, que el SP no devuelve
  en ninguna de las dos bases: hoy salen vacíos.
- Todos los importes del SP son `NUMERIC(13,3)`.
- El patrón `_FMT` ya existe en DESARROLLO (`PROC_LIST_DIARIO_FMT`, `LIST_LIBRO_IVA_ARG_FMT`,
  `LIST_LIBRO_IVA_COMPRA_ARG_FMT`): envuelve al SP base y formatea con `FORMATO_IMPORTES_CON_SEP`.
- `FORMATO_IMPORTES_CON_SEP` tiene la misma firma en DESARROLLO y en tepic-test. Parámetros de entrada,
  en orden: `NUMERO`, `TAMANIO`, `SEPARADOR_DECIMAL_IN`, `SEPARADOR_MILES_IN`, `CANT_DECIMALES_IN`,
  `NEGATIVO_ENTRE_PARENTESIS_IN`, `PREFIJO_IN`, `SUFIJO_IN` y `COD_MONEDA`. Devuelve `SALIDA
  VARCHAR(50)`. Con los separadores y decimales en NULL, los toma de `MONEDAS` para `COD_MONEDA`, y si
  faltan ahí, de `CONFIGURACION_GENERAL`.
- En tepic-test, `PROC_GET_CUOTAS_PERIODICAS` devuelve además `COD_PROPUESTA` y `COD_VENDEDOR`: la
  versión difiere de la de DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Que el formato de los importes salga de la configuración de moneda de la base.
- No tocar `PROC_GET_CUOTAS_PERIODICAS` ni los formularios que abren el reporte.

**Non-Goals:**
- Respetar los 0 decimales de Futuro y Odontos (`PRJ_FUTURO`/`PRJ_ODONTOS`): se descartó por decisión
  del desarrollador.
- Completar `CATEGORIA`, `COBRADOR_CAB` y `FECHA_RENDICION`, que siguen vacíos como hoy.
- Formatear otras pantallas, como la grilla de cuotas del formulario.

## Decisions

1. **SP envoltorio en vez de modificar el original.**
   - `PROC_GET_CUOTAS_PERIODICAS_FMT` (30 caracteres) hace `FOR SELECT` sobre
     `PROC_GET_CUOTAS_PERIODICAS(:PCOD_CONFIGURACION)` y reexpone sus columnas, con los mismos
     nombres y tipos, más las `*_FMT`.
   - Lista explícita de columnas, limitada a las comunes a DESARROLLO y Tepic. Así el mismo script
     compila en las dos bases, sin `COD_PROPUESTA` ni `COD_VENDEDOR`.
   - Alternativa descartada: formatear dentro del SP original. Rompe a los consumidores que esperan
     números (grillas, `toFixed`).
2. **El parámetro de entrada se llama `PCOD_CONFIGURACION`, sin el prefijo `P_` de la convención.**
   Es el mismo nombre que el SP original y que la variable que mandan los formularios
   (`parametros.PCOD_CONFIGURACION`). Con eso, el reporte no cambia de parámetros.
3. **Sin contrato `RESULTADO`/`MENSAJE_ERROR`.**
   - Es un SP de lectura que alimenta un dataset de reporte y no tiene validaciones de negocio propias.
   - Ni el original ni los `_FMT` de referencia lo usan, y agregarlo metería columnas ajenas en el
     dataset.
   - Sin `WHEN ... DO`: los errores se propagan.
4. **Moneda.**
   - `SELECT COD_MONEDA FROM CONFIG_CUOTAS_PERIODICAS WHERE COD_CONFIGURACION = :PCOD_CONFIGURACION`,
     una vez antes del recorrido.
   - Una llamada inicial `FORMATO_IMPORTES_CON_SEP(0, 0, NULL, NULL, NULL, NULL, '', NULL,
     :V_COD_MONEDA)` resuelve separadores, decimales y paréntesis de negativos. Si `COD_MONEDA` es
     NULL, la propia función usa `MONEDA_COR`.
   - Cada importe se formatea después con esos valores resueltos y `PREFIJO_IN = ''`, sin símbolo,
     igual que `PROC_LIST_DIARIO_FMT`.
   - Alternativa descartada: `PROC_GET_CANT_DECIMALES_REPCONT` (`DECREPCONT`). Es la configuración de
     reportes contables; para cuotas manda la moneda.
5. **Totales en una primera pasada.**
   - Un `SELECT SUM(TOTAL), SUM(TOTAL_CANCELADO), SUM(TOTAL_PEND), SUM(TOTAL_PEND_FECHA) FROM
     PROC_GET_CUOTAS_PERIODICAS(:PCOD_CONFIGURACION)` antes del `FOR SELECT`. Se formatean una vez y se
     repiten en cada fila (`*_GRAL_FMT`).
   - `TOTAL_GRAL_FMT` suma todas las filas, anuladas incluidas, igual que hoy el `Sum(TOTAL)` del pie.
     `TOTAL_PEND` y `TOTAL_CANCELADO` ya vienen en 0 para las anuladas.
   - Alternativa descartada: una fila extra de totales con `TIPO_BANDA`, como el diario. Obliga a
     rediseñar las bandas y filtrar esa fila en el detalle.
6. **Columnas formateadas.**
   - `MONTO_FMT`, `PUNITORIO_FMT`, `DESCUENTO_FMT`, `TOTAL_FMT`, `TOTAL_PEND_FMT`,
     `TOTAL_PEND_FECHA_FMT`, `TOTAL_CANCELADO_FMT` y los cuatro `*_GRAL_FMT`, todos `VARCHAR(50)`, que
     es el largo de `SALIDA`.
   - No se formatean `GASTOS`, `PUNITORIO_CALCULADO` ni `VALOR_CAP`, porque el reporte no los usa.
     Quedan numéricos.
7. **Reporte.**
   - Alta del webservice con `crear_webservice_desde_procedure` (nombre igual al SP, por convención).
     `agregar_webservice_reporte` lo asigna y `quitar_webservice_reporte` saca
     `PROC_GET_CUOTAS_PERIODICAS` del reporte; el webservice sigue existiendo.
   - En el JSON:
     - renombrar el dataset `PROC_GET_CUOTAS_PERIODICAS` → `PROC_GET_CUOTAS_PERIODICAS_FMT` (`Name`,
       `Alias`, `NameInSource`, `DataSourceName`) y todas las expresiones;
     - agregar las columnas nuevas al Dictionary;
     - `Text5`, `Text41`, `Text42` y `Text50` → `{…_FMT}` sin `TextFormat`;
     - `Text70`, `Text34`, `Text40` y `Text43` → `{…_GRAL_FMT}` sin `Sum()` ni `TextFormat`;
     - mantener `HorAlignment: Right`.
   - Anchos: hoy las columnas de fila miden 1.2 cm (Monto y Total), 1.4 cm (Punitorio) y 1.6 cm
     (Descuento), con font 6. Se ensanchan las de importes, tomando espacio de columnas de texto
     (Cobrador), para que entre `99,999.99`.

## Risks / Trade-offs

- [Clientes con importes enteros, como Futuro, empiezan a ver centavos] → Se aceptó. Queda registrado
  en el Impact de proposal.md.
- [El reporte de Tepic difiere del de DESARROLLO] → Antes de instalar en Tepic, comparar el JSON de
  tepic-test con el de DESARROLLO (task 4.1). Si difieren en algo más que el formato, ajustar sobre la
  copia de Tepic.
- [Un importe largo se corta en el PDF] → Ensanchar las columnas y verificar en vista previa con
  importes de 5 cifras y centavos.
- [`PROC_GET_CUOTAS_PERIODICAS` se ejecuta dos veces] → Son unas 30 filas por configuración, así que
  es despreciable.
- [El dataset se renombra y alguna expresión queda apuntando al nombre viejo, y Stimulsoft la imprime
  vacía] → Después de editar, contar 0 ocurrencias de `PROC_GET_CUOTAS_PERIODICAS.` y
  `"PROC_GET_CUOTAS_PERIODICAS"` en el JSON.

## Migration Plan

- **DESARROLLO**:
  - aplicar el script (`jkmate-apply`, con ok);
  - dar de alta el webservice;
  - asignarlo al reporte y quitar el anterior;
  - editar el JSON;
  - verificar en vista previa.
- **Tepic** (tepic-test y después producción):
  - aplicar el SP a mano en cada base;
  - instalar el webservice y el reporte (central / VCS, a mano).
- **Rollback**:
  - devolverle al reporte el dataset `PROC_GET_CUOTAS_PERIODICAS` y restaurar el JSON previo, que se
    guarda antes de editar (task 3.1);
  - el SP nuevo se puede dejar o borrar con `DROP PROCEDURE PROC_GET_CUOTAS_PERIODICAS_FMT`.
