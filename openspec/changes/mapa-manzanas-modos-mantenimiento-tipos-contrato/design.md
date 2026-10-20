## Context

Ver `proposal.md` — Why. Lo que condiciona el diseño:

- `PROC_DATOS_MAPA_PARC_X_MAN2` ya calcula `COD_ESTADO_MANT` y `COD_ESTADO_TIPO_CONT` por parcela; nadie
  los consume. El trabajo de datos ya está hecho.
- Todo el render del mapa vive en `JK3-ADA/Forms/1002011517-mapaManzanas/eventos/1002011517-FORM_SCRIPTS.js`
  (774 líneas). `DibujarManzana()` arma el SVG como un string concatenado y lo inyecta en el `HTMLBOX`
  `TablaDatos`. Cada parcela queda como `<a id="P_<cod>"><polygon id="<cod>" style="fill:...">`.
- El parque tiene 179 manzanas, con 240 parcelas en promedio y un máximo de 2406.
- `ESTADOS_PARCELA` tiene `COLOR` (TColor de Delphi) y `COLOR_WEB` (hex). `ESTADOS_DEUDAS` y
  `TIPOS_CONTRATOS` sólo tienen `COLOR`.
- `ESTADOS_DEUDAS` incluye la fila `COD_ESTADO_DEUDA = -1`, `ESTADO = 'SIN MANT'`, blanca; el procedure
  ya fuerza `COD_ESTADO_MANT = -1` para las parcelas sin propuesta o sin estado de deuda activo.
  `TIPOS_CONTRATOS` no tiene fila análoga: el procedure deja `COD_ESTADO_TIPO_CONT` en `NULL`.

## Goals / Non-Goals

**Goals:**

- Que el criterio de coloreado sea un único punto de decisión en el JS, para que agregar un cuarto modo
  más adelante no obligue a tocar el render.
- Que cambiar de modo sea instantáneo y no altere el estado visual del mapa (zoom, desplazamiento,
  parcela resaltada).

**Non-Goals:**

- No se replica la grilla de estados con checkboxes de filtrado por estado del Delphi
  (`dbestadosCheckBoxClick`, botones `todos` / `ningun`). La leyenda web es y sigue siendo de sólo
  lectura; agregar filtrado por estado es otra capability.
- No se toca `getPtoMzaXParque` ni el coloreado de la vista de todas las manzanas.
- No se regulariza `dependencias/dependencias.json`, hoy vacío pese a los diez webservices que el
  formulario consume.

## Decisions

### Repintado en el cliente, no recarga del webservice

El Delphi resuelve el cambio de modo recargando el dataset y repintando el plano
(`LlenarGrillaEstadosMant` + `MostrarEstadosMant`). En web eso significaría re-ejecutar
`PROC_DATOS_MAPA_PARC_X_MAN2` en cada toggle, para traer exactamente los mismos registros.

Se cachea el array de la respuesta de `datosMapaPacXMan` en una variable de módulo y el cambio de modo
sólo recorre esa caché aplicando `.css("fill", ...)` sobre cada `<polygon>` por su `id`. Para 2406
parcelas es la diferencia entre un repintado inmediato y una llamada de red más la reconstrucción
completa del string del SVG.

Efecto lateral buscado: al no reconstruirse el SVG, el zoom y el desplazamiento del Panzoom sobreviven al
cambio de modo. Reconstruyéndolo se perderían.

*Alternativa descartada:* pre-generar tres atributos `data-fill-*` en cada `<polygon>` y alternar por
CSS. Evita recorrer el array en JS, pero triplica el tamaño del string del SVG — que en manzanas grandes
ya es considerable — para ahorrar un bucle que corre una vez por click.

### Leyenda derivada del dataset, sin webservices nuevos

Si el procedure devuelve nombre y color hex de los tres criterios por parcela, la leyenda de cualquier
modo se obtiene deduplicando la caché ya cargada. No hace falta ningún webservice nuevo, ni traer tres
catálogos al inicio, ni una llamada por cambio de modo.

Consecuencia deliberada: la leyenda muestra sólo lo presente en la manzana dibujada. El modo `ESTADOS`
hoy hace lo contrario — `getEstados` trae el catálogo completo de `ESTADOS_PARCELA` una sola vez al
arrancar. Se acepta la inconsistencia de criterio entre modos: con 83 tipos de contrato y un contenedor
`col-md-3`, el catálogo completo no es legible, y en toda la base sólo 26 tipos aparecen efectivamente en
contratos vigentes sobre parcelas.

`getEstados` y su llamada inicial se conservan intactos: siguen siendo la leyenda del modo `ESTADOS`.

*Alternativa descartada:* un webservice parametrizado por modo. Agrega una dependencia y una llamada de
red para reproducir información que ya viajó en la respuesta anterior.

### "Sin contrato" resuelto en el cliente, no con fila centinela

Para `MANTENIMIENTOS` el caso "sin dato" ya está modelado en la base: la fila `-1 / SIN MANT`. Se usa tal
cual.

Para `TIPOS_CONTRATO` no existe equivalente y no se crea. `TIPOS_CONTRATOS` es una maestra que alimenta
altas de contrato, facturación, comisiones y liquidaciones en decenas de procesos; insertarle una fila
`-1` para que un mapa pinte gris sería contaminar datos maestros compartidos por un problema de
presentación de un solo formulario, con riesgo cierto de que aparezca en combos de alta donde no
corresponde. La etiqueta `SIN CONTRATO` y el gris se definen como constantes en el JS.

La asimetría entre los dos modos es deliberada: el `-1` de `ESTADOS_DEUDAS` preexiste y el procedure ya
lo emite; no lo introduce este change.

### Conversión TColor → hex hecha una vez en el script, no en SQL

`ESTADOS_DEUDAS.COLOR` y `TIPOS_CONTRATOS.COLOR` guardan TColor de Delphi: un entero en orden BGR, donde
`R = n & 0xFF`, `G = (n >> 8) & 0xFF`, `B = (n >> 16) & 0xFF`.

Firebird no tiene conversión entero→hexadecimal nativa, así que hacerlo en SQL exige una UDF o un
`CASE` armado a mano. Como sólo hay 14 valores convertibles en total, el script de migración lleva los
hex ya calculados como literales:

| COD_ESTADO_DEUDA | ESTADO | COLOR | COLOR_WEB |
|---|---|---|---|
| 22 | A - AL DIA | 8421376 | `#008080` |
| 0 | ACTIVA | 32768 | `#008000` |
| 23 | B - MORA 1 - 60 DIAS | 4227327 | `#FF8040` |
| 24 | C - MORA 61 - 90 DIAS | 12615808 | `#8080C0` |
| 31 | CANCELADO | 536870911 | `NULL` |
| 25 | D - MORA 91 - 180 DIAS | 16723759 | `#2F2FFF` |
| 26 | E - MORA 181 - 365 DIAS | 4194432 | `#800040` |
| 27 | F - MORA 366 EN ADELANTE | 255 | `#FF0000` |
| 10 | FINANCIADA | 12615680 | `#0080C0` |
| 28 | G - MORA 7 - 360 DIAS | 16776960 | `#00FFFF` |
| 29 | H - MORA 8 - MAS DE 360 DIAS | 15780518 | `#A6CAF0` |
| 4 | LIQ POR SINIESTRO | 56 | `#380000` |
| 1 | PAGADA | 65280 | `#00FF00` |
| -1 | SIN MANT | 16777215 | `#FFFFFF` |
| 21 | UTILIZADO | 32896 | `#808000` |

`CANCELADO` queda en `NULL` porque `536870911` (`0x1FFFFFFF`) excede los 24 bits de un TColor RGB: no es
un color, es un valor corrupto.

`TIPOS_CONTRATOS` no lleva `UPDATE` de migración: de sus 83 filas sólo una tiene `COLOR`, y su valor
(`233154196`) también está fuera de rango. La columna nace enteramente en `NULL`.

### Dos INPUT CHECK excluyentes en vez de un RADIOLIST

Un `RADIOLIST` (tipo 9) de tres opciones expresaría la exclusividad sin código. Se eligen igualmente dos
`INPUT CHECK` (tipo 2) para que el formulario web se parezca al Delphi que el usuario ya conoce; la
exclusividad se implementa en los handlers `onChange`.

## Risks / Trade-offs

- **El modo Tipos Contratos nace inutilizable** (83 tipos en gris, sin pantalla donde cargar el color) →
  Está aceptado y documentado en `proposal.md` como follow-up sobre los ABM `1002011687` y `1111111479`.
  El escenario "Valor sin color cargado en la tabla" del spec garantiza que la leyenda igual liste los
  nombres, así que la pantalla es pobre pero no engañosa.
- **Los colores migrados desde TColor pueden resultar contraintuitivos** — `A - AL DIA` queda teal y
  `G - MORA 7 - 360 DIAS` cian, porque así están cargados en Delphi → Se migra fielmente lo que hay; si
  el cliente los quiere distintos, los reasigna desde el ABM una vez exista el `COLORPICKER`.
- **`Alerta()` puede dejar una parcela con el color del modo anterior** al cambiar de modo mientras hay
  una parcela resaltada → Cubierto por requisito de spec; el repintado debe actualizar `colorAnterior`
  además de los polígonos.
- **`ALTER PROCEDURE` sobre un procedure compartido** → El impacto medido con `JKMT_DONDE_SE_USA` da un
  único consumidor (`datosMapaPacXMan` → `abm/mapaManzanas`), y sólo se agregan parámetros de salida.
  Riesgo residual: `JKMT_DONDE_SE_USA` sólo ve objetos JK3, no consumidores Delphi. No se encontró
  referencia al procedure en los `.pas` disponibles en `workspace/`, pero ese directorio no es el
  código Delphi completo.
- **El SVG usa `id` numérico puro en los `<polygon>`** (`id="1234"`), técnicamente inválido en HTML →
  Ya es así hoy y `$("#1234")` funciona; el repintado se apoya en ese comportamiento existente en vez de
  renumerar los ids, lo que obligaría a tocar los cinco buscadores.

## Migration Plan

Los scripts van a `db-scripts/mapaManzanas/pendientes/` y **no se ejecutan sin confirmación explícita del
desarrollador**. Una vez aplicados se mueven a `aplicados/` con prefijo `AAAAMMDD-`.

Orden obligatorio, porque el procedure lee las columnas nuevas:

1. `ALTER TABLE` de las dos columnas `COLOR_WEB`.
2. `UPDATE` de migración sobre `ESTADOS_DEUDAS`.
3. `ALTER PROCEDURE PROC_DATOS_MAPA_PARC_X_MAN2`.
4. Controles y eventos vía tools MCP, y después `compilar_y_previsualizar` esperando `exitoso: true`.

Rollback: los pasos 1 y 2 son aditivos y no rompen nada si se dejan puestos. Revertir el paso 3 a la
versión anterior del procedure deja el formulario en su comportamiento actual aunque los controles ya
estén creados, siempre que el JS trate como opcionales los tres campos nuevos.
