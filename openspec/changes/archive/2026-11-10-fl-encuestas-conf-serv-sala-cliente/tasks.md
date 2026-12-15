## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/encuestas_conf_ser_fut/pendientes/proc-get-encuestas-conf-ser-fut-sala-cliente.sql`
  (`ALTER` de `PROC_GET_ENCUESTAS_CONF_SER_FUT` para agregar `SALA`, `LOCALIDAD_SALA_SEP`,
  `CLIENTE_NOMBRE`, `CLIENTE_TELEFONO`), con el respaldo del estado actual ya guardado en
  `db-scripts/encuestas_conf_ser_fut/rollback/proc-get-encuestas-conf-ser-fut-rollback.sql`.
  Requiere confirmación explícita del desarrollador antes de ejecutar (`jkmate-apply`).

## 2. Columna "Sala" en la grilla

- [x] 2.1 `agregar_columna_grilla` en `gridEncuestasConfServ` del formulario
  `abm/encuestas_conf_ser_fut` (ID `11258284`): columna "Sala" con `CAMPO: "SALA"`, agregada
  después de "FECHA DE CIERRE".
- [x] 2.2 **Corrección (2026-11-10):** se intentó vía `crear_evento_columna_grilla`
  (`ONPINTARCELDA`), pero verificado en navegador el evento nunca pinta la celda (el `<td>` queda
  con el valor crudo del campo). Se implementó mutando `fila.SALA` en `FORM_SCRIPTS.js`
  (`formatearSalaConLocalidad`, llamada dentro del `.map()` de `buscarEncuestasConfServFut` antes
  de `FuncionesGrillas.llenarGrilla`), igual que ya hace esa función con `FECHA_CIERRE` -
  replicando `formatearSalidaConMoviles` de `funeraria_calendario_cierre`. Arma el HTML de dos
  líneas (Sala arriba, `LOCALIDAD_SALA_SEP` debajo en `class="text-muted"`), omitiendo la segunda
  línea si `LOCALIDAD_SALA_SEP` viene vacío. Los `onPintarCelda` de columna quedaron creados pero
  inertes (`return valor;` - no hay tool para borrarlos).

## 3. Columna "Cliente del Servicio" en la grilla

- [x] 3.1 `agregar_columna_grilla` en `gridEncuestasConfServ`: columna "Cliente del Servicio" con
  `CAMPO: "CLIENTE_NOMBRE"`, agregada después de la columna "Sala".
- [x] 3.2 Mismo mecanismo que 2.2: `formatearClienteConTelefonos` en `FORM_SCRIPTS.js` muta
  `fila.CLIENTE_NOMBRE` armando el HTML de líneas (nombre del cliente arriba, `CLIENTE_TELEFONO`
  debajo, omitiendo la línea si viene vacío) - ver nota de corrección en 2.2.

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar` del formulario y esperar `exitoso: true`.
- [x] 4.2 Releer en frío `form.json`/`form.html` de `1125813956-encuestasConfSerFut` y confirmar
  que ambas columnas nuevas aparecen con su `CAMPO`; verificado además en navegador (no solo
  archivo) contra DESARROLLO con dos servicios reales (con y sin localidad) que el HTML se renderiza
  correctamente.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `abm/encuestasConfSerFut` ya está en
  `playwright/formularios.json`, cubierto por el smoke genérico
  (`playwright/specs/_smoke.spec.js`) — sin spec puntual que escribir. Correr
  `npm test -- -g "encuestasConfSerFut"`. Corrido desde la carpeta real de DESARROLLO
  (`--project=PLENITEST`): única falla es `pageerror: google is not defined`, error de consola
  preexistente de la plantilla compartida de PLENITEST (falla en todo formulario, no es
  regresión de este change).
- [x] 5.2 Verificación manual confirmada por el desarrollador: casos probados en navegador contra
  DESARROLLO (servicio `011016` con cliente fijo+celular sin sala; servicio `01996` con sala sin
  localidad), más el ajuste visual final (etiquetas "Tel:"/"Cel:" en texto atenuado) revisado y
  aprobado por el desarrollador.

## 6. Fix post-verificación: teléfono celular del cliente

Encontrado al validar 5.2: `CLIENTES.TELEFONO` (fijo) puede estar vacío con `TELEFONO_MOVIL`
(celular) cargado, dejando la columna "Cliente del Servicio" sin ningún teléfono. Ver "Cambio de
alcance" en `design.md`.

- [x] 6.1 Aplicar nuevo `ALTER PROCEDURE PROC_GET_ENCUESTAS_CONF_SER_FUT` agregando
  `CLIENTE_TELEFONO_MOVIL` (`CLIENTES.TELEFONO_MOVIL`) a `RETURNS`, script en
  `db-scripts/encuestas_conf_ser_fut/pendientes/`, con el estado previo (ya con las 4 columnas de
  este change) respaldado en `rollback/`. Requiere confirmación explícita del desarrollador antes
  de ejecutar.
- [x] 6.2 Editar `formatearClienteConTelefonos` en `FORM_SCRIPTS.js` (no el `onPintarCelda`, ver
  corrección en 2.2) para agregar una tercera línea con `CLIENTE_TELEFONO_MOVIL`, omitida si viene
  vacía (independiente de si `CLIENTE_TELEFONO` está presente o no).
- [x] 6.3 `compilar_y_previsualizar`, releer en frío `form.json`/`form.html`, y verificado en
  navegador contra DESARROLLO (servicio `011016`: cliente con fijo y celular, muestra las tres
  líneas).
