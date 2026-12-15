# Validación de ticket #73852 — CAMBIO DE DOMICILIO EN LOS ESTADOS DE CUENTA

**Veredicto:** Pedido bien planteado. La reapertura ("no quedó") se explica porque el cambio está hecho
solo en DESARROLLO y nunca se migró a Tepic, y además el SP de DESARROLLO toma mal el medio de cobro.

> **Exploración 25/11/2026 (`jkmate-explore`) — reemplaza la alternativa recomendada:**
> - El cambio lo hizo el desarrollador (RG) el 24/08 en DESARROLLO: `ReporteCuotasCredito` agrega la
>   etiqueta "Domicilio Medio de Cobro" (Text62) y el campo Text105 =
>   `{getDetalleCreditoXCod.DIRECCION_MEDIO_COBRO}`, y mantiene "Domicilio" (Text11) con el particular.
> - **Diff completo del reporte DESARROLLO vs Tepic v7** (normalizado, sin GUIDs): solo ese cambio
>   (columna `DIRECCION_MEDIO_COBRO` en el datasource, Text62, Text105, `WordWrap` en Text11, Text101
>   "Referencias" angostado a 9.2 y alturas +0.2 en la banda y lo que sigue). Migrarlo no arrastra nada
>   ajeno al ticket.
> - **No está en Tepic**: ni en `tepic-test` ni en `tepic-remote-test` (192.168.70.19, al día al 13/11):
>   el reporte sigue en v7 del 05/06, los webservices no cambian desde 2025 y `DB_AUDITORIA_CAMBIOS` no
>   registra nada de domicilio o medio de cobro desde julio.
> - **Bug en DESARROLLO**: `PROC_GET_DET_CRE_X_COD` calcula `DIRECCION_MEDIO_COBRO` como
>   `FIRST 1 … FROM LUGAR_COBROS_CLIENTES(CR.COD_CLIENTE) ORDER BY COD_MEDIO_COBRO DESC`: el **último medio
>   del cliente**, no el del crédito. En Tepic filtra por `CR.COD_MEDIO_COBRO` (correcto, pero null con
>   los 1.678 medios sin `COD_CLIENTE`). El crédito 146772 no lo detecta (el último medio coincide con el
>   del crédito).
> - **Consumidores** (`JKMT_DONDE_SE_USA`, DESARROLLO): el SP solo lo usa `getDetalleCreditoXCod`, y este
>   4 reportes (`ReporteCuotasCredito`, `ReporteCuotasCreditoDescuento`, `ReporteCuotasCreditoIvanMartinez`,
>   `reporteEstadoMantenimiento_RepDom`). `ReporteCuotasCredito` lo abren 5 formularios (Consulta General
>   de Cliente, Lista de créditos, Autorizar contrato, Confirmación de precontratos, Info parcelas).
> - **Recomendada (A)**: `DIRECCION_MEDIO_COBRO = LUGAR_COBRO_SEGUN_MEDIO(CR.COD_MEDIO_COBRO).DETALLE`
>   (misma firma, riesgo MEDIO; mejora a los 4 reportes) + migrar a Tepic el SP y la versión del reporte
>   de DESARROLLO (muestra ambos domicilios, sin cambiar "Domicilio" para otros clientes).

Cliente: Desarrollo Urbano de Tepic (contacto Mireya). Presupuesto de 2 h aprobado el 13/07/2026.
Se dio por resuelto el 06/11/2026 ("Para validar") y se reabrió el 24/11/2026 con nota interna de
soporte: *"no aparece el domicilio del medio de cobro (no quedó)"*. Agendado 25/11/2026 12:00.

> Revisión del 25/11/2026 sobre `tepic-test` (registro nuevo: `127.0.0.1 C:\JAKEMATE\BASE\JARDINESTEPIC_TEST.FDB`,
> con cambios hasta el 24/11/2026). Reemplaza la versión anterior, que apuntaba a `reporteEstadoCredito`.

## Pedido literal
> Se solicita que en los estados de cuenta de los créditos, si el medio de cobro es diferente a
> **domicilio** que siga mostrando el domicilio donde vive, en caso contrario debe mostrar el
> domicilio donde se la [le] va a cobrar. Adjunto archivo de ejemplo.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | En el estado de cuenta del crédito, mostrar el domicilio de cobro cuando el medio de cobro es "domicilio"; si no, el domicilio particular. |
| Solución implícita | Es una regla de presentación concreta, no un rodeo: cambia qué dirección imprime el reporte. |
| Objetivo / necesidad | Que el estado de cuenta (que usa el cobrador) indique dónde se cobra realmente al cliente. Inferido, no explícito. |
| Contexto y motivo | Clientes cuyo domicilio de cobranza difiere del particular. Adjunto (`workspace/medio de cobro en el estado de cuenta.docx`): estado de crédito del contrato C-0000-00083027 (cliente 251115) que imprime el particular (Flores Magón 822, Senderos del Monte) y marca en la ficha, solapa Medio de cobro, el que debería salir (Flores Magón 458, Ojo de Agua). |
| Reglas citadas | Ninguna regla del sistema; define la regla de negocio de selección del domicilio. |
| Apertura | No deja otra alternativa abierta. |

## Señales de alerta
- **Ticket reabierto sobre una solución entregada fuera del flujo**: no hay change, script ni versión
  nueva de webservice/reporte de estado de cuenta en `tepic-test` posterior al 03/07. Lo del 06/11 no
  está en esta base (o se hizo en otro objeto).
- **El cambio pudo hacerse en el reporte equivocado**: hay dos reportes de "estado de crédito"
  (`reporteEstadoCredito` y `ReporteCuotasCredito`); el que Tepic tiene vinculado en Consulta General
  de Cliente es el segundo, y el análisis anterior apuntaba al primero.
- **Supone 1 a 1 cliente–medio de cobro, pero es 1 a N**: el cliente del adjunto tiene 7 medios de
  cobro a domicilio en `tepic-test` (3 visibles en la captura, varios con la misma dirección). El
  domicilio correcto es el del medio **del crédito** (`CREDITOS.COD_MEDIO_COBRO`), no "el medio de
  cobro del cliente": no hay que elegir entre los del cliente.
- **"Distinto domicilio" engaña al probar**: muchos créditos tienen un `COD_DOMICILIO` de cobro distinto
  del particular pero con la misma dirección (copia). Para probar hay que elegir un crédito cuya
  dirección de cobro sea realmente otra.

## Verificación en el sistema (`tepic-test`)

- **Reporte que usa Tepic**: `ReporteCuotasCredito` (COD_REPORTE_WEB 1008414, "Reporte estado de
  crédito", última versión 7 del 05/06/2026, anterior al ticket), vinculado a **Consulta General de
  Cliente** (proceso 1002011519). `reporteEstadoCredito` (1002026) no está vinculado a ningún proceso
  en esta base.
- **De dónde sale "Domicilio" hoy**: `Text11` = `{datosPersonalClientes.DIRECCION}` →
  webservice `datosPersonalClientes` (1002049) → `PROC_DATOS_PERSONAL_CLIENTES(@COD_CLIENTE)`. Es dato
  del cliente, sin contexto del crédito: siempre el domicilio particular. **El pedido no está
  implementado.**
- **El dato ya existe**:
  - `getDetalleCreditoXCod` (10084345) → `PROC_GET_DET_CRE_X_COD(@COD_CREDITO)`, que el reporte ya
    usa, devuelve `DIRECCION_MEDIO_COBRO` (vía `LUGAR_COBROS_CLIENTES`), pero el reporte no lo muestra.
    **Falla** cuando el medio de cobro no tiene `COD_CLIENTE` cargado: `LUGAR_COBROS_CLIENTES` recorre
    los medios por cliente y devuelve null (créditos 148944 y 148945).
  - `LUGAR_COBRO_SEGUN_MEDIO(COD_MEDIO_COBRO)` devuelve `TIPO = 'DOMICILIO'` y `DETALLE` con la
    dirección completa en los tres casos probados. Es la fuente confiable.
- Prueba con créditos reales:

  | Crédito | Domicilio que imprime hoy | `DIRECCION_MEDIO_COBRO` | `LUGAR_COBRO_SEGUN_MEDIO.DETALLE` |
  |---|---|---|---|
  | 148943 | GUADALAJARA 164, CENTRO, TEPIC… | GUADALAJARA, NUM 164… CP 63000 | ídem |
  | 148944 | GUERRERO, ALT 61 - LOC VILLA HIDALGO | **null** | GUERRERO, NUM 61… SANTIAGO IXCUINTLA CP 63550 |
  | 148945 | VICTORIA 94, CENTRO, TEPIC… | **null** | VICTORIA, NUM 94… CP 63000 |

- **Caso del adjunto** (cliente 251115, único crédito 146772): `COD_MEDIO_COBRO` 2133431, tipo
  DOMICILIO. `LUGAR_COBRO_SEGUN_MEDIO.DETALLE` y `DIRECCION_MEDIO_COBRO` devuelven *"CTO RICARDO FLORES
  MAGON 458 OJO DE AGUA, TEPIC, NAYARIT LONCHERIA CECY - OJO DE AGUA - TEPIC -CP 63023"*, exactamente la
  fila resaltada por el cliente. Confirma la alternativa 1 y sirve como **crédito de prueba** (dirección
  de cobro distinta en texto del particular). Sin verificar: la captura muestra zona "RUTA 12-HERIBERTO"
  y el medio del crédito tiene `COD_ZONA_COBRANZA` 2 en `tepic-test` (puede ser diferencia entre la base
  de test y producción; no afecta la dirección).
- Medios de cobro a domicilio usados por créditos: 64.252; sin `COD_CLIENTE` en el medio: **1.678**
  (ahí `DIRECCION_MEDIO_COBRO` falla); de otro cliente: 36.
- Sin verificar: qué se modificó el 06/11 y en qué base; qué otros reportes/formularios usan
  `PROC_GET_DET_CRE_X_COD` y `getDetalleCreditoXCod` (`JKMT_DONDE_SE_USA` dio error de parámetros con
  un solo argumento: revisar su firma).

## Alternativas

| # | Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|---|
| 1 ★ (confirmada por el adjunto) | **Lo pedido, en `ReporteCuotasCredito`**: que "Domicilio" muestre `DETALLE` de `LUGAR_COBRO_SEGUN_MEDIO(CR.COD_MEDIO_COBRO)` si `TIPO = 'DOMICILIO'`, si no el particular. Implementarlo con un campo nuevo (p. ej. `DOMICILIO_ESTADO_CUENTA`) en un webservice por crédito y cambiar solo la expresión de `Text11`. | La necesidad completa, incluidos los 1.678 medios sin cliente. | Bajo si el campo es nuevo (no se pisa `DIRECCION` ni `DIRECCION_MEDIO_COBRO`). Si se agrega a `PROC_GET_DET_CRE_X_COD`, revisar antes quién más lo usa. | Estado de cuenta de Consulta General de Cliente (Tepic). |
| 2 | Usar `{getDetalleCreditoXCod.DIRECCION_MEDIO_COBRO}` en el reporte, sin tocar BD. | Rápido. | Queda en blanco en los medios sin cliente (~1.678). Descartada salvo con fallback. | Ídem. |
| 3 | Mostrar **ambos** domicilios (particular y de cobro). | Lo mismo, sin perder el particular. | No es lo pedido; cambia el diseño. | Ídem. |
| 4 | Sin desarrollo. | — | No aplica: el reporte que usan no tiene el cambio. | — |

## Mensaje al cliente
No aplica (pedido bien planteado). Al entregar, avisar con qué crédito probar (uno con dirección de
cobro realmente distinta) y que el cambio se ve en el estado de cuenta de Consulta General de Cliente.

## Pendiente
- ~~Qué se tocó el 06/11~~: el cambio es de RG en DESARROLLO (24/08), nunca migrado a Tepic.
- ~~Dónde se usa `PROC_GET_DET_CRE_X_COD`~~: ver "Exploración 25/11/2026" arriba.
- Cliente (opcional): confirmar que le sirve ver ambos domicilios (particular y de cobro) en lugar de
  reemplazar uno por otro. El adjunto no exige reemplazo.
- ~~Elegir un crédito de prueba~~: usar el **146772** (cliente 251115, el del adjunto) más los 148944/148945
  (medio sin `COD_CLIENTE`, donde `DIRECCION_MEDIO_COBRO` falla).
- ~~Cliente: reenviar el adjunto~~: recibido; confirma que el formato es reemplazar el domicilio, no
  mostrar ambos.
