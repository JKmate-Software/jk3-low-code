## Context

- `PROC_GET_COTIZACIONES_VEND_CRM` recorre al vendedor recibido y a los de los equipos que dirige
  (`EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`). Por cada uno llama a `PROC_GET_COTIZACIONES_TOOL_MOV`
  filtrando por ese vendedor, así que todas las filas de una vuelta son de ese vendedor
  (`COD_VENDEDOR_EQUIPO`, cuyo nombre ya sale en `VENDEDOR`).
- `TOOL_MOV` arma `TIPO_COTIZACION` (`VARCHAR(30)`, sin relleno): 'producto'/'pre contrato' desde
  `COTIZACIONES_MOV`, 'pre contrato' desde `PRE_CONTRATOS`, 'ss' desde `PRE_CONFIG_PENDIENTES`. En
  DESARROLLO los dos primeros bloques están comentados; en las bases de clientes (SANTAROSA64_IA,
  Jardines Paraguay) están activos.
- En `cargarCotizaciones()` el mismo marcador `[COD_CONTRATO]` se usa para el texto visible
  ("N° Pre contrato:") y dentro del `onclick` (`cerrarVenta([COD_COTIZACION_MOV], [COD_CONTRATO])`);
  igual con `[COD_COTIZACION_MOV]`. En la tarjeta SS, `[COD_CONTRATO]` es el texto "N° Cotización:" y
  el argumento de `cerrarVentaSS()`.
- `cerrarVenta()` usa `cotizaciones[COD_COTIZACION_MOV]` y hoy envía
  `COD_VENDEDOR: _usuario.COD_VENDEDOR_POR_DEFECTO` a `ws_crm_crear_precontrato_2`
  (`PROC_CREAR_PRE_CONTRAT_DESC_MOV`, que recibe `@COD_VENDEDOR`).

## Goals / Non-Goals

**Goals:** cambiar la condición de plantilla, el vendedor del precontrato y los textos vacíos, sin
tocar la lógica de creación y vinculación del precontrato.

**Non-Goals:** reescribir `cerrarVenta()` (sigue sincrónica); tocar `PROC_GET_COTIZACIONES_TOOL_MOV`.

## Decisions

### 1. La condición pregunta por 'ss', no por 'pre contrato'
Solo 'ss' → tarjeta SS; todo lo demás → tarjeta de pre contrato (implementado como
`if (TIPO_COTIZACION != 'ss')` → pre contrato, `else` → SS, sin mover los bloques). Así cualquier tipo que
no sea de servicios sociales ('producto', 'pre contrato' o uno nuevo de `COTIZACIONES_MOV`) cae en el
circuito de precontrato, que es el que sabe crear uno.
- **Alternativa descartada:** agregar `|| TIPO_COTIZACION == 'producto'`. Deja otra vez el `else`
  como destino por omisión de cualquier tipo nuevo, que es justo lo que causó el problema.

### 2. Vendedor de la cotización como salida del SP
Salida `COD_VENDEDOR_COTIZACION INTEGER` al final de `RETURNS`, asignada a `:COD_VENDEDOR_EQUIPO` al
inicio de cada vuelta del loop externo. Agregar un campo al final no rompe el webservice
(`SELECT *`) ni al único consumidor.
- Nombre: `COD_VENDEDOR` ya es parámetro de entrada (Firebird no permite repetirlo en la salida).
- **Alternativa descartada:** sacarlo en `TOOL_MOV` (de `COTIZACIONES_MOV.COD_VENDEDOR` o del usuario
  creador). Es un SP compartido, con versiones distintas por cliente, y el dato ya se conoce en
  `VEND_CRM`.
- **Alternativa descartada:** resolverlo en el JS con `COD_USUARIO_CREO`. Un usuario no siempre tiene
  vendedor por defecto y haría una llamada más por cierre.

### 3. Fallback al vendedor del usuario
`COD_VENDEDOR: (cotizacion.COD_VENDEDOR_COTIZACION || _usuario.COD_VENDEDOR_POR_DEFECTO)`. El JS puede
llegar a una base antes que el SP (o con una versión del SP propia del cliente) y en ese caso se
comporta como hoy.

### 4. Marcadores de texto separados de los del `onclick`
Se agregan marcadores solo de texto (`[NRO_COTIZACION]`, `[NRO_PRE_CONTRATO]`) para las líneas
visibles y se reemplazan con `valor ?? ""`; `[COD_COTIZACION_MOV]` y `[COD_CONTRATO]` quedan solo en
los `onclick` con su valor crudo (incluido `null`, que es un literal JS válido en
`cerrarVenta(80, null)`). `[CLIENTE]` y `[TELEFONO]` se reemplazan con `|| ""`. En la tarjeta SS,
`cerrarVentaSS([COD_CONTRATO])` no cambia (las filas 'ss' siempre traen `COD_CONFIGURACION`).
- **Alternativa descartada:** `|| ""` sobre `[COD_CONTRATO]`. Deja `cerrarVenta(80, )` en el `onclick`:
  error de sintaxis.

## Risks / Trade-offs

- [El script del SP reemplaza la versión de la base donde se aplique] → El `CREATE OR ALTER` parte de
  la versión de DESARROLLO. En DESARROLLO no hay problema; al llevarlo a un cliente con otra versión
  (SANTAROSA64_IA no devuelve `TELEFONO`; Jardines Paraguay llama a `TOOL_MOV` con 9 parámetros) hay
  que comparar antes de aplicar. El JS no depende de la columna nueva gracias al fallback (decisión 3).
- [Cambia qué plantilla recibe cada fila, en una función marcada "NO MODIFICAR SIN CONSULTAR"] →
  Avisar a Jonnathan Gutierrez antes de implementar.
- [En DESARROLLO no llegan filas 'producto'] → La prueba funcional se hace en la base del cliente
  (SANTAROSA64_IA, usuario VENTASCRM, cotizaciones 77, 78 y 80). En DESARROLLO solo se verifica que el
  SP devuelve `COD_VENDEDOR_COTIZACION` y que las tarjetas 'ss' siguen igual.
- [Cerrar la venta de prueba crea un precontrato real en la base del cliente] → Hacerlo en la base de
  test del cliente, no en producción.

## Migration Plan

1. Respaldar el SP (`rollback/`) y el `FORM_SCRIPTS.js` vigente (carpeta `respaldo/` del change).
2. Aplicar el script del SP en DESARROLLO (con confirmación) y después el JS.
3. Rollback: el script de `rollback/` restaura el SP (el JS nuevo sigue funcionando por el fallback);
   el respaldo del JS se vuelve a guardar en el evento y se compila.
