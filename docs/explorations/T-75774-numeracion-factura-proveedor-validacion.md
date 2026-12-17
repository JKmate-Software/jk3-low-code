# Validación de ticket #T-75774 — ERROR EN NUMERACION DE FACTURAS DE PROVEEDOR

**Veredicto:** Pedido bien planteado (regresión confirmada en el código)

Cliente: PROTECCION PLENITUD INC (contacto Camila Amaya; reporta Diego Quintana). Tipo ERROR,
prioridad MEDIA, asignado a DEV-OCAMPOA. Creado el 16/12/2026.

Fuente: capturas del portal de tickets que pasó la desarrolladora. El conector `tickets-jkmate-mcp`
devolvía 502, así que no se leyó el historial completo por MCP. Tampoco se vio el adjunto entero (la
captura del portal lo muestra recortado).

## Pedido literal
> "Hola, al momento de poner el numero de la factura no trae los ceros, es decir se pueden poner 8
> digitos si se pone 6 el trae por defectos 2 ceros, pero no lo esta haciendo."

Adjunto (recortado): el número de comprobante con el punto de venta en `0000` y el número en
**`FEVE221`**, resaltado en amarillo.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que el número de la factura de proveedor vuelva a completarse con ceros a la izquierda hasta 8 posiciones. |
| **Solución implícita** | No es una solución: es un reclamo por un comportamiento que existía y dejó de funcionar. |
| **Objetivo / necesidad** | Cargar facturas de proveedor sin tipear los ceros, con el número en el mismo formato de 8 posiciones que todas las anteriores. Eso mantiene funcionando la búsqueda y el control de duplicados. |
| **Contexto y motivo** | Carga de facturas de proveedor (menú "Factura proveedor"). Pasa con los números de proveedor que llevan letras, como `FEVE221`. |
| **Reglas citadas** | Número de 8 posiciones, completado con ceros a la izquierda. |
| **Apertura** | No aplica. |

## Formulario

**"Factura proveedor"** (`abm/facturaproveedor`, 111161068) es un **alias**: no tiene controles ni
eventos propios. En `PROCESOS_SISTEMAS` tiene `COD_PROCESO_SISTEMA_ALIAS = 1002011537` y
`PARAMETROS_ALIAS = 'MODALIDAD=FACTURACIONPROVEEDORES'`. El formulario real es **`abm/ordenescompra`
(1002011537)** en modalidad `FACTURACIONPROVEEDORES`. El campo del adjunto es el control
`NROTALONARIO` (tipo 40, número de comprobante), y el número es la caja `NRO_COMPROBANTE_VALOR_NROTALONARIO`.

## Señales de alerta

Se revisaron todas las del paso 3. Ninguna queda abierta:

- **El ejemplo tiene letras (`FEVE221`) y el cliente habla de "dígitos"**: no hay contradicción. En
  Plenitud, los números alfanuméricos se completaron siempre con ceros. Hay casos en
  `COMPROBANTES_PROVEEDORES` de `plenitud-test` (copia hasta oct-2026): `0-0000-0FE13195`,
  `0-0000-00FASU34`, `0-0000-000FE295`, `0-0000-SVFE1314`. `FEVE221` tendría que quedar `0FEVE221`.
- **Puede ser otra interpretación**: no, es una regresión (ver abajo).
- **Cambia el comportamiento para todos**: la corrección se acota a la rama `PRJ_PLENITUD` de
  `ordenescompra`; no toca la plataforma.

## Verificación en el sistema

**Causa:** el change archivado `2026-12-02-ap-ordenescompra-autocompletar-nro-comprobante` unificó el
completado con ceros de `ordenescompra` (`FORM_SCRIPTS`, evento SCRIPTS 1030):

- **Antes** (versión vigente en `plenitud-test`, 27/07/2026), con `if (existePrecompilador("PRJ_PLENITUD"))`:
  `String("00000000" + n).slice(-8)` al salir de la caja. Completa con ceros **cualquier** valor,
  letras incluidas, y trunca a 8 los más largos.
- **Ahora** (DESARROLLO, comentado el 2026-12-02): `completarCerosNroComprobante()` completa **solo si
  el valor es numérico** (`/^\d+$/`). Para Plenitud, `obtenerLargosNroComprobante()` devuelve 1-4-8. Un
  valor como `FEVE221` queda igual.
- El `design.md` de ese change describe el comportamiento de Plenitud ("completa letras con `0`
  adelante antes del `slice`"), pero en "Risks" solo registra que deja de truncar la letra. El cambio
  para los números alfanuméricos de Plenitud no quedó contemplado.

Últimas versiones del evento en DESARROLLO: 10/12 (desarrollador 1117419), 14/12 (-1 y 111746). El
ticket es del 16/12.

Sin verificar:
- **Si esa versión ya está en producción de Plenitud.** `plenitud-prod` responde "I/O error … Error
  while trying to open file", y `plenitud-test` tiene la versión vieja (27/07). Por la fecha del
  ticket, es lo más probable.
- El adjunto completo.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| 1 | **Lo pedido (recomendada)**: en `completarCerosNroComprobante`, para la rama `PRJ_PLENITUD` aceptar valores alfanuméricos (completar si `0 < largo <= destino`, sin exigir `/^\d+$/`). No truncar los más largos: el código viejo cortaba con `slice(-8)`, y ese cambio fue intencional en el change del 02/12. | Vuelve al comportamiento que Plenitud tenía, sin reintroducir el truncado. | Bajo. Hay que probar las otras ramas (Honduras exige dígitos en `armarNroComprobanteHonduras`; Paraguay valida después del blur). | Solo Plenitud, en FC/NC/ND de proveedor. |
| 2 | **Sin desarrollo**: tipear el número completo con los ceros (`0FEVE221`). | Destraba la carga mientras tanto. | Si alguien lo carga sin ceros, se rompe la búsqueda y el control de duplicados contra los históricos. | Usuarios de Plenitud. |
| 3 | Completar alfanuméricos para todas las ramas. | Unifica criterio. | Cambia el comportamiento de clientes que no lo pidieron (en Honduras, por ejemplo, el número debe ser numérico). | Todos los clientes de `ordenescompra`. |

## Mensaje al cliente

17/12/2026: como la web de test no reproduce el error, se le pide al cliente que confirme pantalla,
ambiente y caso. Borrador (pendiente de publicar: el conector de tickets da 502):

> Hola Diego, gracias por el reporte. Estuvimos revisando el completado con ceros del número de
> factura de proveedor. En nuestro ambiente de pruebas, al ingresar "FEVE221" y pasar al campo
> siguiente, el sistema lo completa como "0FEVE221", que es lo esperado. Para reproducir lo que les
> pasa a ustedes necesitamos confirmar algunos datos:
>
> 1. ¿Desde qué opción del menú cargan la factura? Si pueden, envíennos una captura de la pantalla
>    completa donde se vea la dirección del navegador.
> 2. ¿Les pasa en el sistema de producción o en el de pruebas? ¿Con qué usuario?
> 3. Después de escribir el número, ¿cómo salen del campo: con la tecla Tab, haciendo clic en otro
>    campo o presionando directamente un botón?
> 4. Si escriben un número solo con dígitos, por ejemplo "221", ¿lo completa como "00000221"?
> 5. ¿Desde qué fecha aproximada notaron que dejó de completarlo?
>
> Mientras tanto, pueden ingresar el número completo con los ceros adelante para no frenar la carga.

## Pendiente

- ~~Confirmar si la versión del 02/12 de `ordenescompra` ya se desplegó en producción de Plenitud~~
  **Confirmado el 17/12/2026** en la web de producción de Plenitud, menú "Factura proveedor": con un
  número solo de dígitos más corto que 8, el Tab completa con ceros; con letras o mixto (p. ej.
  `FEVE221`) no completa. Se reproduce el error del ticket: producción tiene la versión del 02/12.
  `plenitud-prod` sigue sin abrir por `firebird-clientes` (I/O error), así que no se pudo revisar por
  SQL qué facturas se cargaron sin ceros.
  - 17/12/2026: en la web de test de Plenitud (`192.168.100.5:8090`, base `PLENITUD_TEST`, usuario
    JAKEMATE 246, menú "Factura proveedor", perfil COMPRAS MEDELLIN) `FEVE221` queda `0FEVE221`: tiene
    la versión de julio y **no reproduce** el error. Para probar ahí la corrección hay que desplegar
    primero la versión corregida.
  - 17/12/2026, más tarde: `plenitud-test` recibió hoy una versión nueva del SCRIPTS
    (`PROCESOS_SISTEMAS_EVENTOS` 45688, 08:30 hora local, largo 189094), igual en largo a la vigente de
    DESARROLLO y con `completarCerosNroComprobante` y el código del ticket 75203. Desde entonces la web
    de test también reproduce el error, y sirve para probar la corrección cuando se publique.
  - En Plenitud, "ordenes de compra", "Factura proveedor", "Nota de crédito", "Nota de debito" y
    "Nota de pedido" son el mismo formulario (`abm/ordenescompra`); los cuatro últimos son alias con
    `MODALIDAD=...` y "ordenes de compra" abre sin modalidad. El blur de `PRJ_PLENITUD` de la versión
    de julio no mira la modalidad (completa en todas); la función del 02/12 completa letras en
    ninguna. Según la desarrolladora, el cliente probó desde "ordenes de compra".
  - Para entrar al formulario hay que usar el menú "Factura proveedor" (alias con
    `MODALIDAD=FACTURACIONPROVEEDORES`). Abriendo `abm/ordenescompra` directo, Perfil y los combos
    que dependen de él quedan vacíos.
- Revisar si se cargaron facturas sin ceros desde el despliegue (`COMPROBANTES_PROVEEDORES` de Plenitud
  con un número alfanumérico de menos de 8 posiciones). Si las hay, quedarían distintas de las
  históricas y fuera del control de duplicados. Consulta (solo lectura):
  ```sql
  SELECT c.COD_COMPROBANTE_PROVEEDOR, p.RAZON_SOCIAL, c.NRO_COMPROBANTE, c.FECHA, c.FECHA_HORA_CARGA
  FROM COMPROBANTES_PROVEEDORES c
  LEFT JOIN PROVEEDORES p ON p.COD_PROVEEDOR = c.COD_PROVEEDOR
  WHERE c.FECHA_HORA_CARGA >= '2026-12-01'
    AND CHAR_LENGTH(TRIM(SUBSTRING(c.NRO_COMPROBANTE FROM 8))) < 8
  ORDER BY c.FECHA_HORA_CARGA
  ```
  17/12/2026: no se pudo correr. `PLENITUD.fdb` no abre ni por `firebird-clientes` (I/O error) ni por
  SQLHammer en "Plenitud Base 1" (error de plugin Engine12 / Win32 193, que tapa el error de red) ni en
  "Plenitud Base 2". Era la task 5.2 del change `amo-ticket-75774-ceros-nro-comprobante-alfanumerico-plenitud`;
  el desarrollador la descartó el mismo día. Las facturas cargadas sin ceros entre el despliegue de la
  versión del 02/12 y la corrección (17/12) no se revisaron; la consulta queda acá por si hace falta.
- Siguiente paso: `jkmate-explore` / `jkmate-propose`, referenciando el change archivado
  `2026-12-02-ap-ordenescompra-autocompletar-nro-comprobante`.
