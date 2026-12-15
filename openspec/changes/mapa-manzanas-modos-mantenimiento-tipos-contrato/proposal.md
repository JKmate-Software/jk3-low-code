## Why

El formulario Delphi `UGraficoParque` permite ver el mapa del parque coloreando las parcelas por tres
criterios distintos: estado de parcela, estado de deuda de mantenimiento (`CheckMantenimientos`) y tipo
de contrato (`checktiposcontr`). El formulario web `abm/mapaManzanas` (proceso `1002011517`) sólo
implementa el primero, así que quien necesita ver la mora de mantenimiento o la distribución de tipos de
contrato sobre el mapa sigue obligado a abrir el Delphi.

El dato ya está: `PROC_DATOS_MAPA_PARC_X_MAN2` — el procedure que alimenta el mapa web — ya calcula
`COD_ESTADO_MANT` y `COD_ESTADO_TIPO_CONT` por parcela y no los usa nadie. Falta exponer el nombre y el
color web de cada uno, y darle al usuario la forma de cambiar de criterio.

## What Changes

- Dos controles `INPUT CHECK` nuevos en el formulario `1002011517-mapaManzanas`, dentro del div
  `Div_Lateral`, inmediatamente antes del `HTMLBOX Estados`: **Visualizar Mantenimientos** y
  **Visualizar Tipos Contratos**.
- Los dos checks son **mutuamente excluyentes**: tildar uno destilda el otro. Resultan tres modos de
  coloreado — `ESTADOS` (por defecto), `MANTENIMIENTOS`, `TIPOS_CONTRATO`. Esto **corrige** el
  comportamiento del Delphi, donde los dos checks son independientes y tildar ambos deja el mapa y la
  leyenda desincronizados.
- Al cambiar de modo se repintan los `<polygon>` ya dibujados **en el cliente**, sin volver a llamar al
  webservice. Con un promedio de 240 parcelas por manzana y un máximo de 2406, recargar en cada toggle
  no es viable.
- La leyenda del `HTMLBOX Estados` se regenera con cada cambio de modo, derivada del mismo dataset de la
  manzana dibujada. Muestra los valores efectivamente presentes en esa manzana, no el catálogo completo
  (83 tipos de contrato en una columna `col-md-3` es inusable). **No hacen falta webservices nuevos.**
- `PROC_DATOS_MAPA_PARC_X_MAN2` pasa a devolver tres campos más: `ESTADO_MANT`, `COLOR_MANT_WEB` y
  `COLOR_TIPO_CONT_WEB`.
- Columna `COLOR_WEB` nueva en `ESTADOS_DEUDAS` y en `TIPOS_CONTRATOS`, más la migración de los TColor
  existentes que sean convertibles.
- Las parcelas sin contrato vigente se pintan con una etiqueta y un color sintéticos definidos en el
  cliente (`SIN CONTRATO`, gris). No se inserta fila centinela en `TIPOS_CONTRATOS`.
- Los dos checks se deshabilitan mientras está activa la vista "Todas las Manzanas"
  (`BuscarTodasLasManzanas()`), donde el color es de la manzana y no de la parcela.
- Corrección colateral en `Alerta()`: hoy restaura el color de la parcela resaltada con
  `"#" + colorAnterior`, lo que produce `##c7c2c2` cuando el `COLOR_WEB` de la tabla ya trae el `#`
  (ocurre con el estado `LIBRE`). Además el color guardado debe re-sincronizarse al cambiar de modo.

### Fuera de alcance (follow-up conocido)

Los ABM web **Tipos de Contratos** (`1002011687`) y **Estados de Deudas** (`1111111479`) no se tocan en
este change. Consecuencia aceptada explícitamente: al terminar, el modo Mantenimientos funciona con los
14 colores migrados, pero **el modo Tipos Contratos pinta las 83 filas en gris y no hay pantalla donde
cargar los colores** — sólo `UPDATE` manual. Se necesita un follow-up que agregue un control
`COLORPICKER` (tipo 41) sobre `COLOR_WEB` en ambos ABM. Esto es un final esperado del change, no un
defecto a reportar al probarlo.

## Capabilities

### New Capabilities
- `mapa_manzanas/modos-coloreado-parcelas`: criterio de coloreado de las parcelas del mapa de manzanas —
  los tres modos, su exclusividad mutua, la leyenda asociada a cada uno y el tratamiento de las parcelas
  sin dato para el criterio activo.

### Modified Capabilities

Ninguna: no hay spec previa para `mapa_manzanas`.

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1002011517-mapaManzanas/eventos/1002011517-FORM_SCRIPTS.js` — caché del dataset,
  funciones de repintado y de leyenda por modo, corrección de `Alerta()`, deshabilitar checks en la
  vista global.
- Dos eventos `onChange` nuevos, uno por cada `INPUT CHECK` creado.
- `form.json` / `form.html` se regeneran solos; son de sólo lectura.

**Tools MCP para el cambio estructural**

- `crear_control` ×2 (`COD_TIPO_CONTROL = 2`, padre `Div_Lateral`, `RESPONSIVE = col-md-12`).
- `crear_evento_control` ×2 para los `onChange`.
- `compilar_y_previsualizar` obligatorio después de la tanda, esperando `exitoso: true` antes de releer
  `form.json`/`form.html`.

**Cambios de BD** — ninguno se ejecuta sin confirmación explícita del desarrollador. Scripts en
`db-scripts/mapaManzanas/pendientes/`:

- `ALTER TABLE ESTADOS_DEUDAS ADD COLOR_WEB VARCHAR(7)` y lo mismo sobre `TIPOS_CONTRATOS`.
- `UPDATE` de `ESTADOS_DEUDAS.COLOR_WEB` con los 14 valores hex ya calculados. Los TColor se convierten
  de una vez en el script (son 14 filas) en vez de escribir una función SQL: Firebird no tiene
  conversión entero→hexadecimal nativa y no compensa. `CANCELADO` (`COLOR = 536870911`) queda en `NULL`
  porque el valor está fuera del rango de 24 bits. Para `TIPOS_CONTRATOS` no hay nada que migrar: de 83
  filas sólo una tiene `COLOR`, y su valor (`233154196`) también está fuera de rango.
- `ALTER PROCEDURE PROC_DATOS_MAPA_PARC_X_MAN2` agregando `ESTADO_MANT`, `COLOR_MANT_WEB` y
  `COLOR_TIPO_CONT_WEB` a los parámetros de salida.

**Riesgo de tocar el procedure** — bajo.
`SELECT * FROM JKMT_DONDE_SE_USA('PROC_DATOS_MAPA_PARC_X_MAN2', NULL, NULL, NULL)` devuelve un único
consumidor: webservice `datosMapaPacXMan` → proceso `abm/mapaManzanas` → `FORM_SCRIPTS`. Sólo se agregan
parámetros de salida, no se modifican ni se quitan los existentes.

**Dependencias nuevas a declarar en `dependencias.json`** — ninguna: no se crean webservices, browsers ni
reportes. Nota aparte: `dependencias/dependencias.json` del formulario está hoy vacío pese a que
`FORM_SCRIPTS` consume al menos `getEstados`, `datosMapaPacXMan`, `getPuntosManzana`,
`getManzanaXParque`, `getZonasParques`, `getPtoMzaXParque`, `getHabilitarManzana`, `insertArchManzana`,
`deleteArchManzana` y `getArchManzana`. Regularizar eso excede este change y requiere confirmación
explícita antes de linkear nada.
