# Tasks

Todo es de solo lectura. Las consultas sobre Oasis van por `firebird-clientes` con
`base: "oasis"`; las de DESARROLLO, por `firebird-desarrollo`. Entregable:
`docs/explorations/70792-actualizacion-pagos-reversion-oasis.md`.

## 1. Inventario y diff de SPs

- [ ] 1.1 Cerrar la lista de objetos. Partir de los 21 de `design.md` (Context) y completarla con
  `get_dependencies` de `PROC_UPD_PAGOS_PROVEEDORES`, `PROC_SET_REVERTIR_MOV_FONDO_JK3` y
  `PROC_GUARDAR_SEMI_COMPPROVEEDOR` en DESARROLLO (SPs y triggers de `CUOTAS_PROVEEDORES`,
  `SALDOS_A_FAVOR_PROV` y `MOVIMIENTOS_FONDOS`). Verificar que cada objeto agregado se compara en
  ambas bases.
- [ ] 1.2 Por cada objeto, extraer de las dos bases la fuente y la firma de parámetros
  (`RDB$PROCEDURE_SOURCE`, `RDB$PROCEDURE_PARAMETERS`, y `RDB$TRIGGER_SOURCE` para triggers) a
  archivos en el scratchpad. Compararlos normalizando espacios y saltos de línea. Verificar que
  ningún "difiere" de la exploración resulta solo formato sin quedar marcado así.
- [ ] 1.3 Clasificar cada diferencia según D1 (corrige el problema / otro cambio / solo formato).
  Escribir en el documento un resumen funcional por objeto, citando las líneas clave. En especial:
  - Qué hace `PROC_SET_REVERTIR_MOV_FONDO_JK3` con `SALDOS_A_FAVOR_PROV` y con `CUOTAS_PROVEEDORES`
    en cada versión: explica el saldo a favor 137 y el crédito 3993.
  - Qué cambia en `PROC_GUARDAR_SEMI_COMPPROVEEDOR`.

## 2. Formularios y origen del ×100

- [ ] 2.1 Inspeccionar sin tomar (`jkmate-form-catalogo`) `modificarComprobantesProveedores`,
  `ordenescompra` y `pagoaproveedores` en DESARROLLO. Liberar la inspección al terminar.
- [ ] 2.2 Leer por SQL en `oasis` los eventos de esos formularios y de `RevertirMovimientosFondos`.
  Compararlos con DESARROLLO (`JK3-ADA/Forms/1111210262-RevertirMovimientosFondos/eventos/` y las
  inspecciones).
- [ ] 2.3 Ubicar la función que arma `MONTO_CUOTA` antes de `InsertarSemiCuotasProveedores` en la
  versión de Oasis y en la de DESARROLLO. Reproducir el cálculo de Oasis en DESARROLLO con un monto
  con decimales (D4), registrando la evidencia (salida de consola o captura). Verificar con
  `CREDITOS_PROVEEDORES` de `oasis` que los créditos afectados tienen la forma que predice la
  función (decimales, fecha de carga, formulario de origen si queda registrado).

## 3. Mapeo al repositorio central

- [ ] 3.1 Consultar `--pendientes` de ClienteFlutterMigraciones (`_shared/migraciones-pendientes.md`)
  filtrando por los objetos de 1.1. Por cada coincidente, registrar `codScript` y qué objetos toca.
- [ ] 3.2 Por cada objeto que difiere, identificar el script central que lo deja igual a
  DESARROLLO, revisando #38, #51 y #55 y los demás coincidentes. Marcar como hueco el que no tenga
  script o cuyo script deje una versión distinta.
- [ ] 3.3 Por cada script central involucrado, resumir qué más toca fuera de estos circuitos y si
  es seguro aplicarlo solo (riesgo de D2/Risks).

## 4. Plan de despliegue y documento

- [ ] 4.1 Armar el orden según D5:
  - Scripts centrales, con el orden justificado por dependencias.
  - Formularios a enviar por el VCS, con su versión en DESARROLLO.
  - Corrección de datos con `correccion_saldos_proveedores`.
  - Marcar personalizaciones o precompiladores de Oasis (D6) y huecos bloqueantes.
- [ ] 4.2 Escribir `docs/explorations/70792-actualizacion-pagos-reversion-oasis.md` con estas
  secciones:
  - Resumen.
  - Tabla de objetos (estado, clasificación, script central).
  - Origen del ×100.
  - Plan de ejecución.
  - Verificación posterior en Oasis: consultas para confirmar versiones y repetir la detección de
    `PRV_GET_INCONS_SALDOS_PROV` sin casos nuevos.
  - Riesgos.
  - Huecos y seguimiento.
- [ ] 4.3 Releer el documento contra las tasks 1–3 y verificar que cada objeto de 1.1 figura en la
  tabla con su clasificación y su script o hueco.

## Testing automatizado (Playwright)

No aplica: el change no modifica formularios ni comportamiento. Los formularios involucrados se
cubren cuando se desplieguen.

## Testing con Claude in Chrome

- Solo si la reproducción de 2.3 necesita el formulario en ejecución: abrir
  `modificarComprobantesProveedores` en DESARROLLO y ejecutar el cálculo de Oasis en la consola, sin
  grabar. Dejar constancia de lo ejecutado en el documento.

## Workflow follow-up

- Huecos: subirlos al repositorio central (ClienteFlutterMigraciones) con ok explícito sobre la
  previsualización.
- Ejecución en Oasis y envío de formularios por el VCS (`jkmate-form-checkout`), cada uno con su
  confirmación.
- Archivar con `jkmate-archive`.
