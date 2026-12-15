## Why

`abm/registrocliente` (registro de paciente de telemedicina) tiene un solo control `NOMBRE` para el
nombre completo, y la base necesita guardarlo separado en `CLIENTES.NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`,
`APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`. Hoy el backend C# manda el nombre completo como
`NOMBRE_SOLO` y `APELLIDO_SOLO = ''`, así que las partes quedan mal cargadas y el trigger
`TR_CLIENTES_NOMBRES` arma `CLIENTES.NOMBRE` mezclando ese valor con partes viejas que pudiera tener
el cliente.

## What Changes

- El control `NOMBRE` se reemplaza por cuatro campos en 2×2 al inicio del formulario: **Primer
  Nombre** (obligatorio), **Segundo Nombre**, **Apellido Paterno** (obligatorio) y **Apellido
  Materno**, con largo máximo igual al de cada columna (60/60/40/35).
- Los cuatro campos aceptan letras, espacio, ñ/Ñ y vocales acentuadas, y pasan a mayúsculas. Hoy
  `NOMBRE_KEYDOWN` bloquea el espacio, la ñ y los acentos.
- El formulario precarga las cuatro partes desde la sesión `registro.CLIENTE` y las envía separadas
  en el JSON de `registroContinuar`. Se quita la validación muerta de `data.APELLIDO`.
- `TR_CLIENTES_NOMBRES` recorta `NOMBRE` a 100 caracteres (las cuatro partes suman hasta 198) y omite
  las partes vacías (`''`). Hoy una parte vacía deja espacios dobles o un espacio al final.
- `PROC_ACT_CLIENTE_TELEMED` recibe `NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO` y la bandera
  `ACTUALIZA_NOMBRES`, los tres al final y con `DEFAULT NULL`. Solo con la bandera en 1 actualiza las
  dos partes nuevas, así los otros consumidores no las pisan. Deja de asignar `NOMBRE`, que ya arma
  el trigger y que con 60+1+40 podía truncar.
- `PROC_GET_DATOS_CLIENTE_TELEMED` devuelve, al final, las cuatro partes del nombre.
- El webservice `actClienteTelmed` suma los tres parámetros nuevos y actualiza su SSQL.
- **Fuera de JK3, a cargo del desarrollador:** el backend C# `webcliente` (clase `dataRegistro` y
  `registroFinalizar`).
- La sesión `registro.CLIENTE` la arma la función externa `registroBuscarCliente`
  (`COD_FUNCION_EXTERNA` 4353), a cargo del desarrollador: se le **agregan** las claves
  `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`, sin quitar ni
  renombrar `NOMBRE`.
- Fuera de alcance: la corrección de los datos históricos, los demás formularios consumidores, mover
  `FECHA_NACIMIENTO` (hoy con `ORDEN 11`, debajo de los botones) y documentar convenciones de títulos.

## Capabilities

### New Capabilities
- `registrocliente/nombre-desagregado-paciente`: carga, validación, precarga y persistencia del
  nombre del paciente en cuatro partes (dos nombres, apellido paterno y apellido materno) en el
  registro de telemedicina.

### Modified Capabilities
<!-- Ninguna: los specs de abm/actualizardatos no cambian de comportamiento. -->

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1000010177-registrocliente/`
- Control `NOMBRE` (`COD_PROCESO_SISTEMA_CONTROL` 10001371): pasa a `NOMBRE_SOLO`. Se suman los
  controles `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`.
- Eventos existentes: `eventos/1000010177-FORM_ONLOAD.js`, `eventos/1000010177-FORM_SCRIPTS.js`,
  `eventos/1000010177-10001384-SIGUIENTE_CLICK.js`, `eventos/1000010177-10001371-NOMBRE_KEYDOWN.js`
  y `eventos/1000010177-10001371-NOMBRE_KEYUP.js`. Los dos últimos quedan comentados.

**Tools MCP:** `modificar_control`, `crear_control` (x3), `mover_control`, `modificar_webservice`,
`agregar_parametro_webservice` (x3) y `compilar_y_previsualizar`. Los eventos existentes se editan
sobre el `.js`.

**Base de datos** (scripts en `db-scripts/registrocliente/pendientes/`, respaldo previo en
`rollback/`):
- `TR_CLIENTES_NOMBRES`: corre en toda escritura de `CLIENTES`. No cambia el resultado para nombres
  de hasta 100 caracteres.
- `PROC_ACT_CLIENTE_TELEMED`: agrega 3 parámetros de entrada, todos con `DEFAULT NULL`. La tabla de
  riesgo lo clasifica **ALTO** (parámetro de entrada nuevo), pero el default lo mitiga:
  - Webservice `actClienteTelmed` → `abm/actualizardatos` (`FORM_SCRIPTS`, `BTNGUARDAR_CLICK`)
    **(riesgo ALTO, mitigado)**: no manda los parámetros nuevos, así que le llegan NULL, la
    bandera vale 0 y el comportamiento no cambia.
  - Webservice `actualizar_cliente_loteria` → `abm/modificarDatos_loteria` (`GUARDAR_CLICK`)
    **(riesgo ALTO, mitigado)**: su SSQL llama con 13 argumentos posicionales y sigue
    funcionando gracias al `DEFAULT NULL`.
  - Backend C# `registroFinalizar`, vía `actClienteTelmed` **(riesgo ALTO)**: es el consumidor que se
    adapta para mandar la bandera en 1.
- `PROC_GET_DATOS_CLIENTE_TELEMED`: agrega 4 columnas de salida al final **(riesgo BAJO)**:
  - Webservice `getDatosClienteXDoc` → `abm/actualizardatos`, `abm/actualizacionclientes`,
    `abm/logincliente`, `abm/mostrardatosfactura`, `abm/arevalo_touch_teclado`,
    `abm/arevalo_turnos_especiales` y `abm/generar_carnet_odontos` (riesgo BAJO).
  - Webservice `getDatosClienteXDocumento` → `abm/mostrardatosfactura` y `abm/logincliente`
    (riesgo BAJO).
  - Reporte `carnetOdontos` (`SELECT *`) (riesgo BAJO).
  - Función externa `registroBuscarCliente` (4353), que arma la sesión `registro.CLIENTE` con
    `getDatosClienteXDoc` (riesgo BAJO): no copiaba las columnas nuevas y se le agregan.

**Consumidores de la sesión `registro.CLIENTE`** (revisado 2026-11-16 en eventos y funciones
externas de DESARROLLO):
- `abm/buscarPacientePromed` (1120810239, `CargarDatosAutoGestion` en `FORM_SCRIPTS`): lee
  `data.NOMBRE` para `#taNombre`. Sin impacto, porque solo se agregan claves; renombrar `NOMBRE` lo
  dejaría vacío.
- `registroFinalizar` (27) y `registroFinalizarMovil` (8): no leen el nombre de esa sesión. Sin impacto.
  - `getDatosClienteXDocArevalo` apareció en `JKMT_DONDE_SE_USA`, pero usa
    `PROC_GET_DATOS_CLIENTE_TELEMED2`: es un falso positivo y no se toca.

**Webservice modificado:** `actClienteTelmed` (`COD_METODO_WEBSERVICE` 10000101). El desarrollador
debe tomarlo en el IDE antes de modificarlo.

**Fuera de JK3:** backend C# `webcliente` / `FuncionesExternas` (`registroContinuar`,
`registroFinalizar`), a cargo del desarrollador.

**Dependencias nuevas en `dependencias.json`:** ninguna. El formulario sigue sin llamar
webservices JK3 para esto, solo a `FuncionExterna`.

**Efecto aceptado:** los clientes ya registrados verán el nombre completo en *Primer Nombre* y
*Apellido Paterno* vacío. Como es obligatorio, tienen que separarlo antes de seguir.
