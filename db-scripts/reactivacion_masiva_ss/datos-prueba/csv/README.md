# CSV de prueba: reactivación masiva de solicitudes

Archivos para probar a mano el formulario `abm/reactivacion_masiva_ss` (111741719) en DESARROLLO.
Corresponden a las tasks 5.1 y 5.2 del change `dm-ticket-75335-reactivacion-masiva-solicitudes`.

Requisitos previos:

- Macros configuradas con `../reactivacion-masiva-macros-desarrollo.sql` (`ESTREACORI = 23,1014`, `ESTREACDES = 1`).
- Un usuario que vea el contrato **PRUEBA** (`COD_CONTRATO_SS` 2) en el combo. `PROC_GET_CONTRATOS_MASIVO_IMP`
  muestra todos los contratos solo si el usuario no tiene vendedor por defecto (o es vendedor de funeraria); si no,
  solo los de su vendedor. PRUEBA es del vendedor 474. El usuario `JAKEMATE` no lo ve.

Los datos de las solicitudes son los verificados el 2026-11-13; si alguien las modificó, el resultado esperado cambia.

| Archivo | Contrato / Identificar por | Resultado esperado |
|---|---|---|
| `5.1-cedulas-contrato2.csv` | PRUEBA / Cédula del titular | `734242342` válida (652201, 2 integrantes); `1075012` en rojo, sin integrantes que hayan salido con la solicitud (27905). Procesar pide confirmación "1 a reactivar, 1 omitida" y reactiva 652201. |
| `5.1b-solicitudes-contrato2.csv` | PRUEBA / Número de solicitud | `652201` válida (si ya se reactivó, error de estado); `643270` no pertenece al contrato; `652201` repetida (fila 2); `abc` número no válido. |
| `5.2-sin-filas-validas.csv` | PRUEBA / Cédula del titular | Las 2 filas en rojo (`1075012` sin integrantes, `99999999` sin solicitudes); Procesar avisa "No hay filas válidas para reactivar". |
| `5.2-plenitud-test-solicitudes-contrato25764.csv` | **plenitud-test** / Número de solicitud, contrato 25764 (COPROPIEDAD CTL MAYORISTA DE ANT) | `679713` (4 integrantes) y `681083` (2 integrantes), estado 5000, baja 17/09/2026, 2 cuotas a anular cada una, sin comprobantes (verificado 2026-11-19). Change `dm-ticket-75335-reactivacion-contacto`, task 5.2. Ya reactivadas: no reusar. |
| `5.2-plenitud-test-cedulas-contrato25764.csv` | **plenitud-test** / Cédula, contrato 25764 | `60320871` → solicitud 684044 (REY ELIZABET, 4 integrantes) y `43971643` → 681433 (VELEZ POSADA LEINNY YURANI, 2 integrantes); estado 5000, baja 17/09/2026, 2 cuotas a anular cada una, sin comprobantes, sin otra solicitud activa ni en baja en el contrato (verificado 2026-11-20). Para la prueba del cliente. |

## Formato del archivo (plantillas para el cliente)

`PROC_IMP_CSV_SEMI_REACT_MASIVA` lee **una sola columna**:

- La **primera fila es encabezado** y se ignora.
- De cada fila se toma **solo la primera columna** (corta en el primer `;`; si no hay, en la primera `,`); el resto de
  las columnas se descarta, así que se pueden agregar columnas de referencia para la empresa.
- Se quitan comillas y espacios; las filas vacías se ignoran; máximo 50 caracteres por valor; archivo de hasta 4 MB.
- El valor es la **cédula del titular** (`CLIENTES.NRO_DOCUMENTO`, comparada tal cual, sin normalizar puntos ni
  guiones) o el **número de solicitud** (`COD_CONFIGURACION`), según lo elegido en "Identificar por".
- El **contrato no va en el archivo**: se elige en el combo del formulario.

| Archivo | Para |
|---|---|
| `ejemplo-reactivacion-por-cedula.csv` | "Identificar por" = Cédula del titular (cédulas de ejemplo, ficticias) |
| `ejemplo-reactivacion-por-solicitud.csv` | "Identificar por" = Número de solicitud (números de DESARROLLO) |

Archivo de más de 4 MB (caso de 5.2): no se versiona para no pesar en el repo. Para generarlo (5 MB), desde Git Bash:

```bash
{ printf 'CEDULA\r\n'; i=0; while [ $i -lt 420000 ]; do printf '%010d\r\n' $i; i=$((i+1)); done; } > 5.2-mayor-4MB.csv
```

**Después de procesar**, volver 652201 a su estado previo con los valores `*_ANT` del lote en
`REACTIVACIONES_SOL_DETALLES` / `REACTIVACIONES_SOL_INTEGRANTES`, igual que en la task 3.5 del change.
