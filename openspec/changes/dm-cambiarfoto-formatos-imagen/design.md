## Context

Ver proposal.md (Why). El flujo hoy tiene dos entradas y una sola salida:

```
input#fotoarchivo ──FileReader.readAsDataURL──┐
                                              ├─► split('data:image/png;base64,')[1] ─► EnviarFotoaBase(base64)
cámara: canvas.toDataURL('image/webp') ───────┘        (falla con cualquier otro tipo)       └─► SetFotoCliente
```

`EnviarFotoaBase` y `PROC_SET_FOTO_CLIENTE` no validan nada. `CargarImagenCliente` muestra la foto siempre con
`data:image/png;base64,`.

## Goals / Non-Goals

**Goals:**
- Que el tipo de la imagen deje de importar en la extracción del base64.
- Validar el tipo antes de enviar, con un mensaje claro.

**Non-Goals:**
- Límite de tamaño, redimensionado o conversión de formato de los archivos subidos (opción C de la exploración).
- Tocar `PROC_SET_FOTO_CLIENTE`/`SetFotoCliente` o `CargarImagenCliente`.
- Normalizar el resto del código existente (variables implícitas, `alert(error)` en `CargarImagenCliente`).

## Decisions

1. **Extraer el base64 por la primera `,` del dataURL** (`dataUrl.substring(dataUrl.indexOf(',') + 1)`), con una
   función auxiliar en `FORM_SCRIPTS`, por ejemplo `obtenerBase64(dataUrl)`, usada por los dos caminos.
   Alternativa descartada: un split por prefijo según cada tipo (frágil, repite la lógica).
2. **Validación por MIME con respaldo en la extensión**: se aceptan `file.type` en `image/png`, `image/jpeg`,
   `image/bmp` (y `image/x-ms-bmp`, que algunos navegadores reportan para BMP), o una extensión
   `.png/.jpg/.jpeg/.bmp` cuando `file.type` viene vacío. `accept` solo filtra el diálogo y el usuario puede
   saltearlo, así que la validación en JS es la que manda.
3. **La captura de cámara pasa a `image/png`**: es coherente con la leyenda y con el prefijo que usa
   `CargarImagenCliente`. Alternativa: `image/jpeg` (más liviana), descartada para no salir del formato que ya
   asume la visualización.
4. **La visualización no se toca**: los navegadores detectan el formato real del contenido de un `<img>` aunque
   el dataURL declare `image/png`, así que JPG y BMP se ven bien.
5. **Mensajes con `BSAlert`** (convención JK3; prohibido `alert`). Texto: "Formato no permitido. Formatos
   permitidos: PNG, JPG o BMP".
6. **Código nuevo con `let`**. El código existente que no se toca queda como está. La línea vieja del `split` se
   comenta con la fecha, en lugar de borrarla.
7. **Después de un rechazo se limpia `input#fotoarchivo`** (`.val('')`), así volver a elegir el mismo archivo
   dispara `change`.

## Risks / Trade-offs

- [Un BMP grande ocupa mucho en `CLIENTES.FOTO` y tarda en enviarse] → se acepta, porque no se definió un límite
  de tamaño. Si aparece, se resuelve en otro change (opción C).
- [La captura PNG de la cámara pesa más que WebP] → la resolución de la cámara es acotada. Se acepta.
- [`CargarImagenCliente` y otros consumidores de `CLIENTES.FOTO` asumen PNG] → la detección de formato del
  navegador cubre el `<img>`. Si otro proceso (un reporte, por ejemplo) decodifica la foto asumiendo PNG,
  podría fallar con un JPG/BMP. Para este change no se rastrean otros consumidores de la columna: queda
  anotado.
