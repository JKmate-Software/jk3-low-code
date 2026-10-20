# Formato estándar — artículos conceptuales/de proceso en el HelpDesk

Este estándar aplica a artículos del HelpDesk JKmate (`ayudas.jakemate.net`, tabla
`ARTICULOS_HELPDESK` / `ARTICULOS_HELPDESK_VERSIONES`, importados vía `HD_IMPORTAR_ARTICULO`)
que explican un **concepto o proceso transversal** (cómo funciona la lógica contable, cómo se
relacionan dos módulos, un circuito de negocio de punta a punta) — a diferencia de la guía
**por formulario puntual** (8 secciones fijas: ¿Para qué sirve?/¿Cuándo usarlo?/Configuraciones
previas/Flujo general/Campos y secciones/Resultado esperado/Errores comunes/Recomendaciones),
que ya tiene su propio formato definido en la skill `jkmate-document-form-ayuda` y no cambia.

Caso de referencia con el que se validó este estándar: artículo `logica-contable`
(`COD_ARTICULO_HELPDESK=201`, categoría `contabilidad`), convertido desde el PDF interno
"Lógica Contable".

## El campo `CONTENIDO` acepta Markdown + HTML embebido sin sanitizar

Confirmado empíricamente (no es una suposición): se puede escribir texto en Markdown normal
(`## headings`, `**negrita**`, listas) y dentro del mismo campo abrir un bloque de HTML crudo
(`<div style="...">`) — el renderer del portal lo muestra tal cual, con el Markdown funcionando
antes y después del bloque. Esto permite reconstruir diagramas de flujo reales (cajas, flechas,
colores) en vez de aplanar todo a texto plano o pegar una imagen estática.

No usar Mermaid (` ```mermaid `) sin confirmar antes que el frontend lo soporta — no está
verificado, a diferencia del HTML embebido.

## Paleta: usar los tokens de marca del portal, no colores inventados

Tokens reales del portal (extraídos del CSS en vivo, no a ojo):

| Uso | Color | Token |
|---|---|---|
| Header / nodo "destino final" de un flujo | `#1c293c` | navy |
| Paso intermedio de una secuencia | `#334155` | slate-700 |
| Texto secundario / flechas | `#64748b` | slate-500 |
| Bordes neutros | `#e2e8f0` | — |
| Acento de marca (único) | `#dc3545` | `--primary` |
| Fondo de acento suave | `#fff0f1` | `--primary-light` |

Regla: **no inventar un color por módulo/concepto** (el error inicial en `logica-contable` v1
fue heredar directo la paleta del PDF origen — teal/oliva/marrón — que no tiene nada que ver
con la marca). El portal es mono-acento: navy + grises slate para estructura, rojo reservado
para lo que realmente merece destacarse.

Uso semántico recomendado del rojo (`#dc3545`): no decorativo — reservarlo para el nodo que
representa **el destino común al que convergen varios flujos** (en el caso de referencia, el
nodo final "Módulo de Contabilidad" se repite en rojo al final de cada secuencia de Ventas,
Compras y Fondos, reforzando visualmente que todo termina en el mismo lugar) o para una caja de
advertencia/nota importante (`--primary-light` de fondo + borde izquierdo `--primary`).

Para ramificaciones donde las ramas son conceptualmente paralelas (ej. Ventas/Compras/Fondos
como orígenes equivalentes) usar **un solo tono** (slate-700) para todas las ramas — no un color
distinto por rama — salvo que distinguir visualmente cada rama sea en sí mismo el punto que se
quiere comunicar.

## Componentes HTML reutilizables

**Secuencia de pasos** (cualquier proceso lineal: A → B → C → destino):

```html
<div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-family:sans-serif;margin:16px 0;">
  <div style="background:#334155;color:#fff;padding:10px 16px;border-radius:8px;text-align:center;font-size:13px;">Paso 1</div>
  <div style="font-size:18px;color:#64748b;">&rarr;</div>
  <div style="background:#334155;color:#fff;padding:10px 16px;border-radius:8px;text-align:center;font-size:13px;">Paso 2</div>
  <div style="font-size:18px;color:#64748b;">&rarr;</div>
  <div style="background:#dc3545;color:#fff;padding:10px 16px;border-radius:8px;text-align:center;font-size:13px;font-weight:600;">Destino común</div>
</div>
```

**Caja destacada / nota** (una aclaración, no una secuencia):

```html
<div style="background:#fff0f1;border-left:4px solid #dc3545;padding:10px 16px;margin:12px 0;border-radius:4px;">
<strong>Título corto</strong> — texto de la aclaración.
</div>
```

**Ramificación** (varios orígenes/caminos paralelos que convergen o se listan juntos):

```html
<div style="display:flex;flex-direction:column;align-items:center;gap:8px;font-family:sans-serif;">
  <div style="background:#1c293c;color:#fff;padding:10px 16px;border-radius:24px;text-align:center;">Etiqueta del grupo</div>
  <div style="display:flex;gap:12px;flex-wrap:wrap;justify-content:center;">
    <div style="background:#334155;color:#fff;width:90px;height:90px;border-radius:50%;display:flex;align-items:center;justify-content:center;text-align:center;font-size:13px;">Rama A</div>
    <div style="background:#334155;color:#fff;width:90px;height:90px;border-radius:50%;display:flex;align-items:center;justify-content:center;text-align:center;font-size:13px;">Rama B</div>
  </div>
</div>
```

Nota de layout: cuando dos bloques van lado a lado dentro de un `display:flex` y uno es mucho
más alto que el otro (ej. una caja con borde vs. una columna con varios elementos apilados),
agregar `align-items:flex-start` al contenedor — si no, flex estira el bloque corto para igualar
la altura del más alto y deja un hueco vacío feo dentro de él.

## Esqueleto de secciones

1. **Intro** (`##`) — qué es el concepto, en 1-2 párrafos, con el diagrama general si existe uno.
2. Un párrafo corto de **anticipo** después del diagrama general, si el documento converge en
   una idea central (ej. "todos los módulos terminan importándose a X") — no dejar esa idea
   enterrada solo al final.
3. Una `##` por cada sub-proceso/módulo — párrafo + su propio diagrama de secuencia si aplica.
4. Si un mismo mecanismo se repite dentro de varias secciones (ej. "esto también genera
   movimientos de fondos" aparece en Ventas y en Compras), **no lo repliques como diagrama
   completo en cada lugar** — explicalo una sola vez en su propia sección y referencialo desde
   las demás ("ver **Módulo de Fondos**"). Si el PDF/fuente original sí lo repetía, es
   normalmente una técnica de reveal de slides (iba revelando de a poco frente a una audiencia
   en vivo), no una repetición intencional para un documento estático — fusionar, no copiar tal
   cual.
5. **`## En síntesis`** de cierre — la idea central del documento entero en un párrafo, no un
   detalle que solo aparece como último comentario de la última sub-sección.

## Idioma

Escribir siempre con tildes y eñes correctas (`á é í ó ú ñ ¿ ¡`) — el campo es BLOB UTF-8 y las
soporta sin problema. No hay necesidad de simplificar a ASCII al armar el SQL del import.

## Flujo de publicación

`HD_IMPORTAR_ARTICULO` siempre crea una nueva versión en **Borrador** (nunca auto-publica,
aunque se reimporte sobre el mismo slug). La vista pública/admin del artículo muestra la última
versión en estado `Publicado`, no la última Borrador — para ver un borrador nuevo hay que
revisarlo desde la vista de versiones del admin antes de publicarlo con `HD_PUBLICAR_VERSION`.
