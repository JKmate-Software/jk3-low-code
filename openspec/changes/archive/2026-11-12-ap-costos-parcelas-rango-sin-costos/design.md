# Design

## Context

Ver `proposal.md` (Why). El formulario `abm/costos_parcelas` (`111741392`) tiene dos solapas dentro de
`CONTROL_FORM_1124637`: "Costos variables" (`CONTROL_FORM_1124638`) y "Costos fijos"
(`CONTROL_FORM_1124639`). Comparten un mismo filtro (`ZONA_PARQUE`, `MANZANA`, `txtLetraDesde`/`Hasta`,
`txtNumeroDesde`/`Hasta`) y un único `btnBuscar`. Ese botón, según `PanelActivo()`, llama a
`BuscarCostosVariables()` o a `BuscarCostosFijos()`, las dos definidas en `FORM_SCRIPTS`.

Los cuatro SP (`PROC_GET_COSTOS_PARCELAS`, `PROC_INS_COSTOS_PARCELAS`,
`PROC_GET_COSTOS_FIJOS_PARCELAS`, `PROC_INS_COSTOS_FIJOS_PARCELAS`) usan el mismo filtro de rango:
`BETWEEN` sobre `PARCELA.UBICACION_LETRA` / `UBICACION_NUMERO`, con `BUSCAR_LETRA`/`BUSCAR_NUMERO`
para ignorar el criterio cuando falta el "desde". Una parcela con esas columnas en NULL nunca entra en
un rango que filtra por letra o número.

## Análisis de calidad del código actual

| # | Hallazgo | Dónde | Severidad | En este change |
|---|---|---|---|---|
| 1 | Guardar sobre un rango sin parcelas devuelve `RESULTADO = 1`: el usuario ve "Costos guardados" y no se grabó nada | `PROC_INS_COSTOS_PARCELAS`, `PROC_INS_COSTOS_FIJOS_PARCELAS` | Alta (caso real `tepic-prod`) | Sí |
| 2 | Sin resultados, `BuscarCostosFijos` limpia `grillaCostosParcelas` (la de la otra solapa) y deja `grillaCostosFijos` con datos viejos | `FORM_SCRIPTS` | Media | Sí |
| 3 | `resultados[0].RESULTADO` sin chequear vacío: con una respuesta sin filas, la excepción corta el callback, el spinner queda visible y no hay mensaje | `BTN_GUARDAR_CLICK`, `BTNGUARDARCOSTOSFIJOS_CLICK` | Media | Sí |
| 4 | `alert(error)` en los callbacks de error (prohibido; va `BSAlert`) | `FORM_SCRIPTS` (x2), `BTN_GUARDAR_CLICK`, `BTNGUARDARCOSTOSFIJOS_CLICK` | Baja | Sí |
| 5 | El mensaje "No hay parcelas con costos" no distingue "rango sin parcelas" de "parcelas sin costos" | `FORM_SCRIPTS` | Baja (UX) | Sí, texto pedido |
| 6 | Después de guardar no se refresca la grilla, y además se limpian zona y manzana: el usuario no ve lo que grabó | `BTN_GUARDAR_CLICK`, `BTNGUARDARCOSTOSFIJOS_CLICK` | Media (UX) | No, deuda |
| 7 | Eventos huérfanos de controles eliminados (`selZonaParqueCF`, `selManzanaCF`, `btnBuscarCostosFijos`): `1124655`, `1124656`, `1124657`. No hay tool para borrar eventos | `eventos/` | Baja (ruido) | No, deuda |
| 8 | `$("#COSTO_TERRENO").val('')` apunta a un control que no existe | `BTN_GUARDAR_CLICK` | Baja | No, deuda |
| 9 | Costos fijos se guarda sin validar que haya al menos un importe: pone en 0 los seis costos de todo el rango | `BTNGUARDARCOSTOSFIJOS_CLICK` / SP | Media (riesgo de pisar datos) | No, deuda; requiere regla de negocio |
| 10 | Validaciones y armado de parámetros duplicados entre GET/INS y entre solapas; filtro de rango copiado 4 veces en cada SP | SP y JS | Baja (mantenibilidad) | No, deuda |
| 11 | `dependencias/dependencias.json` vacío aunque el formulario usa 4 webservices | `dependencias/` | Baja | No, deuda (se linkea solo a pedido) |
| 12 | Variables `COD_PARCELA` declaradas y sin uso en `PROC_INS_COSTOS_FIJOS_PARCELAS`; parámetros sin prefijo `P_` | SP | Cosmética | No; renombrar parámetros rompe la firma de los webservices |

## Goals / Non-Goals

**Goals:**
- Que el formulario nunca informe éxito sin haber grabado nada.
- Que un error o una respuesta vacía siempre lleguen al usuario por `BSAlert` y liberen el spinner.

**Non-Goals:**
- Corregir los datos de ubicación de las parcelas (en `tepic-prod` ya se hizo a mano y no se versiona).
- Refactorizar los SP para unificar el filtro de rango.
- Cualquier cambio de firma de SP o webservice.

## Decisions

### D1: El chequeo de rango vacío va en el SP, no en el JS
El SP ya conoce el rango y es quien decide (BD-01, la lógica va en la base). Se agrega un
`IF (NOT EXISTS (...))` con el mismo filtro, justo después de validar zona/manzana y antes de las
validaciones de obra finalizada, para que el mensaje sea el más específico.
*Alternativa descartada*: contar filas afectadas (`ROW_COUNT`) después del `UPDATE OR INSERT`/`MERGE`.
Detecta lo mismo, pero después de pasar por las validaciones de obra finalizada, y mezcla "no hay
parcelas" con "no cambió nada".

### D2: Misma firma, `CREATE OR ALTER`
Los scripts de `pendientes/` parten del código de DESARROLLO. El 2026-11-12 se comparó contra
`tepic-prod` (la versión más actual): cuerpo y firma (tipos de cada parámetro) de
`PROC_INS_COSTOS_PARCELAS` y `PROC_INS_COSTOS_FIJOS_PARCELAS` son idénticos. Lo mismo vale para los
`PROC_GET_*`. Solo cambia la lógica interna. Los webservices no se tocan y el riesgo para los consumidores es
MEDIO. Se respalda el cuerpo previo en `rollback/` antes de aplicar.

### D3: El mensaje de búsqueda vacía es común a las dos solapas
Pedido explícito: "Este rango de parcelas aun no tiene costos cargados", sin tilde en "aún", tal
como lo pidió el desarrollador. El texto se escribe literal en cada función. Factorizarlo en una
constante agregaría indirección por dos usos.

### D4: Respuesta vacía al guardar
Si `!resultados || !resultados.length`: se oculta el spinner y se muestra
`BSAlert("No se recibió respuesta del servidor")`. Así se evita el corte silencioso (hallazgo 3)
sin cambiar el flujo normal.

### D5: Código reemplazado
Se cambia en el lugar: mensaje, grilla y `alert` → `BSAlert`. La convención de comentar en vez de
borrar apunta a lógica que se retira, no a corregir un literal o un identificador.

## Risks / Trade-offs

- [Algún proceso masivo podría llamar a los SP con rangos vacíos a propósito y esperar
  `RESULTADO = 1`] → `JKMT_DONDE_SE_USA` solo muestra este formulario como consumidor. El efecto
  sería un mensaje de error donde antes había un éxito vacío, sin pérdida de datos.
- [`JKMT_DONDE_SE_USA` no encontró consumidores de `PROC_INS_COSTOS_PARCELAS`, aunque
  `BTN_GUARDAR_CLICK` lo usa] → la búsqueda es por texto y puede fallar. Se toma este formulario como
  consumidor conocido.
- [El cambio de SP llega a los clientes por migración] → hasta que se aplique en cada base, el
  formulario nuevo funciona con el SP viejo. Los cambios de JS no dependen del SP.

## Migration Plan

1. Respaldar el cuerpo actual de los dos SP en `db-scripts/costos_parcelas/rollback/`.
2. Aplicar los dos `pendientes/` en DESARROLLO, con confirmación (`jkmate-apply`).
3. Editar los eventos y compilar.
4. Al archivar, el DDL viaja al repositorio central de migraciones. Para volver atrás, se aplica el
   `rollback/` correspondiente.
