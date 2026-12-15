## 1. Base de datos

- [x] 1.1 Escribir el script de la nueva versión de `PROC_GET_SALIDAS_FUN_DIA_INST` en `db-scripts/salidasFunerariaInstalacion/pendientes/PROC_GET_SALIDAS_FUN_DIA_INST_v2.sql`: quitar `ORIGEN` de `RETURNS` y de ambas ramas del `SELECT`, y cambiar la resolución de `DESTINO` en la rama "Cierre" a `CASE WHEN (SELECT SS2.NOMBRE FROM SALAS_SEPELIO SS2 WHERE SS2.COD_SALA = S.COD_SALA) = 'DOMICILIO PARTICULAR' THEN (SELECT L.NOMBRE FROM LOCALIDADES L WHERE L.COD_LOCALIDAD = S.COD_LOCALIDAD_SALA_SEP) ELSE (SELECT EN2.NOMBRE FROM ENTIDADES EN2 WHERE EN2.COD_ENTIDAD = S.COD_ENTIDAD_RET_INSTAL) END`.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Si el agente puede ejecutarlo (`query_database`), hacerlo tras la confirmación y mover el archivo a `db-scripts/salidasFunerariaInstalacion/aplicados/` con prefijo `AAAAMMDD-`. Si no, esperar a que el desarrollador confirme que lo aplicó manualmente y recién entonces mover el archivo.

## 2. Formulario — estructura

- [x] 2.1 Con `modificar_control`, actualizar el `TEXTO` del HTMLBOX `CONTROL_FORM_11258217` en `abm/salidasFunerariaInstalacion`: header "Origen — Instalación" → "Instalación", `--sf-grid-cols` de 5 a 4 medidas (quitar la de Origen), quitar `.sf-origen`/`.sf-flecha`/`.sf-trayecto` del markup de fila (el destino pasa a pintarse directo, sin envoltorio de trayecto).
- [x] 2.2 Editar directo `eventos/1125813954-FORM_SCRIPTS.js` (evento `SCRIPTS` ya existente — no hace falta `crear_evento_formulario`): en `sfPintarFilas`, quitar el fragmento que arma `.sf-origen`/`.sf-flecha` y pintar `.sf-destino` directo con `fila.DESTINO`.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` y confirmar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` del formulario buscando el `TEXTO` actualizado del HTMLBOX (no confiar en el estado previo a la compilación).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/salidas_funeraria_instalacion.spec.js`: quitar cualquier expectativa sobre `.sf-origen`/columna Origen, y agregar un caso que mockee `PROC_GET_SALIDAS_FUN_DIA_INST` devolviendo una fila con `DESTINO` igual al nombre de una localidad (simulando la rama domicilio particular) y verifique que `.sf-destino` la muestra tal cual.

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador (captura o descripción explícita) que el grid (se mantuvo en 5 columnas — Hora, Extinto, Vehículo/Empleado, Instalación, Tipo — ver nota en `design.md`) se ve completo y sin recortes/superposición en `abm/salidasFunerariaInstalacion`, igual de legible que antes de quitar Origen.
