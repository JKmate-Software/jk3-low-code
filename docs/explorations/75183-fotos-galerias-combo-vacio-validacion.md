# Validación de ticket #75183 — Fotos Galerías: combo "Id. Galería" vacío - falta procedimiento PROC_MM_GET_GALERIA_MOV

**Veredicto:** Se resuelve sin desarrollo (la causa). Los ajustes de mejora pedidos quedan para confirmar
por separado.

Base: Jardines del Recuerdo Honduras (producción, `webjkmate.jardinesdelrecuerdo.hn`). Cliente
INMOBILIARIA DE CORTES S.A. DE CV, contacto Kevin Batres. Formulario `Fotos Galerias`
(`COD_PROCESO_SISTEMA` 1002011615, confirmado en el ticket, `abm/galerias_imagenes_mov`). Prioridad
BAJA, agendado para Roberto Gomez el 2026-10-29 12:00.

Historial leído completo (2026-10-28): un solo mensaje del cliente, igual al texto del pedido, sin
adjuntos ni notas internas. El resto son cambios de estado, prioridad y agenda. El cliente redactó un
ticket técnico (consola del navegador, consulta en la base de producción), así que el mensaje puede
ser directo.

## Pedido literal
> Crear o restaurar el procedimiento PROC_MM_GET_GALERIA_MOV, o corregir el webservice getGaleriasMov.
> Cargar el combo también al abrir el formulario en modo alta. Depurar los eventos duplicados. Hacer
> obligatoria la galería al guardar. Agregar aviso de error cuando falla la subida de la imagen.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Cinco ítems: restaurar el SP o corregir el webservice, cargar el combo en alta, depurar eventos duplicados, galería obligatoria, aviso si falla la subida. |
| **Solución implícita** | El primer ítem es la solución correcta (falta un objeto). Los otros cuatro son mejoras detectadas al revisar el formulario, no causa del problema. |
| **Objetivo / necesidad** | Poder cargar fotos en las 5 galerías activas (166 a 170: Fotos JDR, FDR, CREMACION, FSJ, JPC). |
| **Contexto y motivo** | El webservice `getGaleriasMov` hace `SELECT * FROM PROC_MM_GET_GALERIA_MOV`, y el SP no existe en la base del cliente (`-204 Table unknown`). |
| **Reglas o restricciones citadas** | Ninguna de negocio. |
| **Apertura** | "o corregir el webservice": deja elegir cómo resolverlo. |

## Señales de alerta
- **Reporta varios problemas, pero solo uno es la causa** (señal nueva, ver mejoras al skill): los
  ítems 2 a 5 son observaciones de revisión. Mezclarlos en un change amplía el alcance de un arreglo
  que es una publicación de un SP.
- **Reporta un error, pero puede ser otra interpretación** (ítem 2): el combo aparece sin "--- Seleccione
  un item ---" porque esa opción solo se agrega en el callback de éxito; con el SP faltante no se agrega
  nada. No prueba que `FORM_ONLOADRECORD` no corra en alta: el código ya contempla `row === null`
  (alta).
- **El pedido contradice otra parte del sistema** (ítem 4): en DESARROLLO `GALERIA_IMAGENES_MOV.ID_GALERIA`
  es `NOT NULL`, y `verificarControlCombo()` le quita el `name` al combo cuando vale `0`. Guardar sin
  galería debería fallar en la base, no dejar la foto huérfana. Si en el cliente quedó una foto sin
  galería, la tabla del cliente difiere de DESARROLLO.

## Verificación en el sistema

Constatado en DESARROLLO:
- `PROC_MM_GET_GALERIA_MOV` **existe**: recorre `GALERIA_MOV` y devuelve `COD_GALERIA_MOV, NOMBRE,
  FICHA, MOSTRAR, ORDEN, COD_GRUPO_GALERIA_MOV, CREADO`, sin filtros (no filtra por `MOSTRAR`).
- Webservice `getGaleriasMov` (10020447, `DATASET_SQL`): `SELECT * FROM PROC_MM_GET_GALERIA_MOV`. Correcto.
- Conclusión: en el cliente falta publicar un SP que ya existe. No hay que crearlo ni tocar el webservice.
- Eventos de 1002011615: `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`
  y `FORM_SCRIPTS` tienen **23 filas cada uno** en DESARROLLO (en el cliente, 5), todas con
  `COD_MODIFICACION = 1` y código del mismo largo (copias idénticas, entre 2021-12-14 y 2026-09-03).
  Parece un efecto de publicaciones o importaciones repetidas. Al ser idénticas, no cambian el
  comportamiento; depurarlas es limpieza de metadatos y no existe tool para borrar eventos.
- `subirArchivo()` usa `WebapiJKMT.llamada` sin manejo de error y sube a `FOLDER: "telemedicina"`
  (parece copiado de otro formulario).
- `GALERIA_IMAGENES_MOV.ID_GALERIA` es `NOT NULL` en DESARROLLO.

Sin verificar (la base de Jardines del Recuerdo Honduras no está registrada en `firebird-clientes`):
- La definición de `GALERIA_MOV` y `GALERIA_IMAGENES_MOV` en el cliente (si coinciden con DESARROLLO,
  el SP compila tal cual).
- Si `ID_GALERIA` es nullable en el cliente y si ya hay fotos sin galería.
- Si los eventos del cliente son idénticos a los de DESARROLLO.

## Alternativas

| Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|
| **Publicar en el cliente el SP `PROC_MM_GET_GALERIA_MOV` de DESARROLLO** (recomendada) | El combo vacío y la carga de fotos | Bajo: comparar antes que `GALERIA_MOV` tenga las mismas columnas | Solo la base del cliente |
| Lo pedido tal cual (SP + 4 mejoras en un solo change) | Todo lo listado | Amplía el alcance; el ítem 2 puede no hacer falta; el ítem 3 no tiene tool y es solo limpieza | Todos los clientes con el formulario |
| Mejoras puntuales en un change aparte, después de publicar el SP: aviso de error en la subida, mensaje claro si no hay galería (en vez del error de base) y revisar la carpeta `telemedicina` | La experiencia del usuario | Bajo | Todos los clientes con el formulario |
| Corregir el webservice para que no dependa del SP (`SELECT` directo) | El combo | Diverge de DESARROLLO y de otros clientes | Solo el cliente si se edita allá |

## Mensaje al cliente

> Hola. Encontramos la causa: en su base falta un procedimiento que el formulario usa para listar las
> galerías. Ya existe en nuestra versión estándar, así que no hace falta desarrollarlo: lo vamos a
> publicar en su base y con eso el combo "Id. Galería" vuelve a mostrar las 5 galerías y pueden cargar
> fotos.
>
> Las otras observaciones (avisar si falla la subida de la imagen, exigir la galería al guardar) las
> vamos a revisar aparte, para no demorar la solución principal. Para eso les consultamos:
> 1. Después de publicar el procedimiento, ¿el combo carga bien también al crear una foto nueva? (Creemos
>    que sí: hoy no aparece nada porque falla la consulta.)
> 2. ¿Tienen fotos ya guardadas sin galería? Si es así, ¿nos pasan algún ejemplo?
> 3. ¿Les sirve que, si la subida de la imagen falla, el sistema avise y no deje guardar?

## Respuesta del cliente (2026-10-28)
> Si, es que estábamos queriendo cargar las imágenes para el CRM y nos da error nunca carga la imagen
> en los formularios correspondientes.

**Necesidad real:** que las fotos de las galerías se vean en el CRM, no solo poder cargarlas en Fotos
Galerías. La cadena completa (verificada en DESARROLLO):

```
Menu Galerías (GRUPOS_GALERIA_MOV) ─┐
Galerías Mov (GALERIA_MOV) ─────────┼─► CRM "Crm galerias cat" (abm/crm_galerias, 112335127)
                                     │     PROC_GET_MENU_CRM_JK3 (CATEGORIA_IN = 'GALERIA')
                                     │     → lista galerías con COD_GRUPO_GALERIA_MOV no nulo y MOSTRAR = 1
                                     │     → irGaleria() → /abm/crm_galeria?ID_GALERY=<COD_GALERIA_MOV>
Fotos Galerías (GALERIA_IMAGENES_MOV)┴─► CRM "CRM Galeria Jk3" (abm/crm_galeria, 112335126)
   combo: getGaleriasMov                   ver_galeria_blas → PROC_MM_GET_IMAGESGALLERY(ID_GALERY)
   → PROC_MM_GET_GALERIA_MOV ✗             src = ABMForm.webservice + "/" + IMAGEN
```

Para que una foto se vea en el CRM hace falta, además del SP del combo:
- Que la galería tenga **grupo** (`COD_GRUPO_GALERIA_MOV`, cargado en Menu Galerías) y **Mostrar = 1**;
  si no, no aparece en el menú de galerías del CRM.
- Que existan en el cliente `PROC_GET_MENU_CRM_JK3` (con sus dependencias) y `PROC_MM_GET_IMAGESGALLERY`,
  y los webservices `ver_galeria_blas`, `PROC_GET_MENU_CRM_JK3`.
- Que la ruta guardada (`Files/attachments/telemedicina/...`, relativa) sea accesible desde
  `ABMForm.webservice` del cliente.

"Nunca carga la imagen" es ambiguo: puede ser que no la pueden guardar (combo vacío, consecuencia del SP
faltante) o que la imagen guardada no se ve en el CRM (otro problema: SP, galería sin grupo/Mostrar o
ruta). Hay que preguntarlo.

## Diagnóstico en la base del cliente (2026-10-28)

Consultas de `docs/explorations/75183-diagnostico-crm-galerias.sql`, corridas por el desarrollador en
la base de Jardines del Recuerdo Honduras:

| # | Resultado | Conclusión |
|---|---|---|
| 1 | Existen 5 de los 6 SPs; falta solo `PROC_MM_GET_GALERIA_MOV` | El resto de la cadena del CRM está |
| 2 | Los 4 webservices existen, con el mismo SSQL que DESARROLLO | Sin cambios |
| 3 | `GALERIA_MOV`, `GALERIA_IMAGENES_MOV` y `GRUPOS_GALERIA_MOV` idénticas a DESARROLLO (`ID_GALERIA` NOT NULL) | El SP compila tal cual |
| 4 | 166 a 170 con grupo 11 "Fotografias" y `MOSTRAR = 1`: las 5 aparecen en el CRM, **0 fotos cada una**; 166 a 168 tienen portada | Configuración correcta |
| 5 | Un grupo: 11 "Fotografias", raíz | Correcto |
| 6 | `GALERIA_IMAGENES_MOV` **vacía** | Nunca se pudo guardar una foto |
| 7 | El menú del CRM devuelve las 5 galerías como `NODE` y el grupo como `GROUP` | El CRM ya está listo |

**Conclusión:** la única causa es `PROC_MM_GET_GALERIA_MOV`. "Nunca carga la imagen" significa que no
pudieron guardar ninguna (sin galerías en el combo, el insert falla por `ID_GALERIA` NOT NULL). La
observación "la foto queda sin galería" no se confirma: no hay fotos. Las portadas de 166 a 168 usan la
misma ruta `Files/attachments/telemedicina/...`; si se ven en el menú de galerías del CRM, la ruta
(punto 4) también está bien.

**Veredicto final:** se resuelve sin desarrollo, publicando el SP. Mejora opcional, en un change aparte:
mensaje claro si no se elige galería y aviso si falla la subida.

## Pendiente
- Soporte/desarrollo: publicar `PROC_MM_GET_GALERIA_MOV` en la base del cliente (fuera de `db-scripts/`).
- Cliente: confirmar que el combo lista las 5 galerías, que puede guardar una foto y que se ve en el CRM.
- Desarrollo: decidir si se hace el change de mejoras.
- Soporte/desarrollo: publicar `PROC_MM_GET_GALERIA_MOV` en Jardines del Recuerdo Honduras (producción),
  comparando antes la estructura de `GALERIA_MOV`. Se hace fuera de `db-scripts/` (es base de cliente).
- Cliente: confirmar que el combo carga en alta tras publicar el SP y responder las preguntas 2 y 3.
- Desarrollo: decidir si las mejoras (aviso en la subida, galería obligatoria con mensaje, carpeta
  `telemedicina`, eventos duplicados) van en un change aparte.
- Soporte/desarrollo: revisar en el cliente si también falta `PROC_GET_ARBOL_GALERIA_MOV`
  (webservice `getArbolGalerias`, que usan los otros formularios de galerías).
