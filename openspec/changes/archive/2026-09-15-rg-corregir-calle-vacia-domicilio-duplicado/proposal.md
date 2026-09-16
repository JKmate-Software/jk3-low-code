**Tarea JKmate:** #5997 -- Corregir calle vacia y domicilio duplicado en Frame Domicilios (abm/clientes y Consulta General)

## Why

En `abm/frame_domicilios` (embebido en `abm/clientes` y consultado desde `abm/consultageneralcliente`),
un domicilio con `COD_CALLE` vinculado pero `CALLE` (texto libre) vacío muestra el campo "Calle" en
blanco, la dirección aparece duplicada en pantalla y en Consulta General, y el contrato impreso pierde
barrio/localidad/provincia. El dato de origen está correctamente vinculado (`COD_CALLE`, `COD_BARRIO`);
el problema es enteramente de armado/visualización de la dirección, tanto en el JS del frame como en
los stored procedures que persisten `DOMICILIOS.DIRECCION`.

## What Changes

- El campo "Calle" en `abm/frame_domicilios` muestra el nombre de calle resuelto (`NOMBRE_CALLE`) como
  fallback cuando `CALLE` (texto libre) viene vacío, en vez de quedar en blanco.
- La función de armado de dirección en pantalla (rama `else`, caso Argentina/Arevalo) deja de
  reconcatenar sobre un valor ya completo -- elimina el duplicado de texto.
- El guard que evita reconstruir la dirección durante la carga de un registro existente se resetea por
  cada carga de domicilio, en vez de decrementarse de forma acumulada entre registros en la misma
  sesión de navegador.
- `PROC_INSERT_DOMICILIO_WEB` y `PROC_MODIF_DOMICILIO_WEB` agregan barrio/localidad/provincia a
  `DIRECCION` también en la rama que corre cuando la calle resuelta queda vacía (hoy solo lo hace la
  rama con calle resuelta).
- Fuera de esta propuesta (a decidir por separado con el desarrollador, no bloquea el resto): limpieza
  de registros de `DOMICILIOS` donde `OBSERVACIONES` ya contiene una copia manual de la dirección.

## Capabilities

### New Capabilities
- `frame_domicilios/armado-direccion-domicilio`: armado correcto del nombre de calle visualizado y de
  la dirección completa (pantalla y persistida) de un domicilio, incluyendo el caso en que la columna
  de texto libre `CALLE` está vacía pero el domicilio tiene calle/barrio/localidad vinculados.

### Modified Capabilities
(ninguna -- no existe capability previa documentada para `frame_domicilios`, `abm/clientes` ni la
sección de domicilio de `consultageneralcliente`)

## Impact

- **Código/formulario afectado**:
  - `abm/frame_domicilios` (COD_PROCESO_SISTEMA 100384968), evento `FORM_SCRIPTS`: funciones
    `cargarDomicilioExistente`, `FDOMICILIO_armardireccion`, `InicializarFrameDomicilios` (JS de evento
    ya existente -- se edita directo el `.js`, no requiere tool MCP de estructura).
  - `abm/clientes` (COD_PROCESO_SISTEMA 1111111486): consume el frame embebido, sin cambios propios.
  - `abm/consultageneralcliente` (COD_PROCESO_SISTEMA 1002011519): sin cambios propios, refleja el dato
    ya corregido en `DOMICILIOS.DIRECCION`.
  - Contrato impreso (`gpaviotti.com.ar:9080/cliente/contrato/contratofuneriopdf`): sin cambios propios,
    se corrige al corregirse el dato de origen.
- **Tools MCP para el cambio estructural**: ninguna -- todo el cambio de frontend es edición directa de
  JS de eventos ya existentes.
- **Cambios de BD**: modificación de `PROC_INSERT_DOMICILIO_WEB` y `PROC_MODIF_DOMICILIO_WEB` (rama
  `ELSE` de cada uno). Son SPs compartidos -- ver sección de impacto ampliado más abajo
  (`JKMT_DONDE_SE_USA`). Sin cambios de esquema (tablas/columnas/constraints).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- los webservices
  `Get_Domicilio_Completo`, `Actualizar_Domicilio_Web` e `Insertar_Domicilio_Web` ya están en uso por
  estos formularios.

### Consumidores de `PROC_INSERT_DOMICILIO_WEB` / `PROC_MODIF_DOMICILIO_WEB` (`JKMT_DONDE_SE_USA`)

El cambio en ambos SPs modifica solo la lógica interna de la rama `ELSE` (misma firma: mismos
parámetros de entrada y mismos campos de salida) -- riesgo **MEDIO** para todos los consumidores
detectados, que en la práctica solo verán `DIRECCION` completarse con más datos cuando la calle
resuelta venga vacía (hoy ya reciben `DIRECCION` incompleta en ese caso, no es un campo nuevo).
`JKMT_DONDE_SE_USA` es búsqueda de texto (`CONTAINING`), no dependencia estructural garantizada --
evidencia fuerte, no verdad absoluta. Formularios afectados además de `abm/frame_domicilios` (ya
contemplado como código en alcance):

- `abm/actualizacion_clientes_publicos` (riesgo MEDIO): `InsertDomicilio` / `ModifDomicilio`.
- `abm/actualizacion_clientes_administrativos` (riesgo MEDIO): `InsertDomicilio` / `ModifDomicilio`.
- `abm/agregar_saldos_clientes_administrativos` (riesgo MEDIO): `InsertDomicilio`.
- `abm/proveedores` (riesgo MEDIO): `InsertDomicilio` / `ModifDomicilio`.
- `abm/ConsultaMostradorServiciosSociales` (riesgo MEDIO): `Insertar_Domicilio_Web` /
  `Actualizar_Domicilio_Web`.
- `abm/IngresoStock` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/alta_cuotas_periodicas_mant` (riesgo MEDIO): `Insertar_Domicilio_Web` /
  `Actualizar_Domicilio_Web`.
- `abm/cambio_medio_cobro` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/clientes_resumido` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/comercializadoras` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/contactos` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/crm_paso6` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/depositos` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/generacion_servicios_sociales` (riesgo MEDIO): `Insertar_Domicilio_Web` /
  `Actualizar_Domicilio_Web`.
- `abm/ingreso_contratos` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
- `abm/pruebamarcelo` (riesgo MEDIO): `Insertar_Domicilio_Web` / `Actualizar_Domicilio_Web`.
