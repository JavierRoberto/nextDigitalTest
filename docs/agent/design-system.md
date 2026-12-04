# Sistema de diseño (SwiftUI nativo y pragmático)

> **Cuándo leer este fichero:** únicamente al crear o modificar vistas SwiftUI, componentes visuales, estilos, colores, tipografías o estados de pantalla.

## 1. Filosofía visual

El enunciado indica explícitamente que *"no hace falta un diseño avanzado ni implementar funcionalidades adicionales"*. El objetivo es una interfaz **limpia, nativa de iOS, coherente y muy legible**, sin florituras innecesarias.

- Sigue las convenciones nativas de iOS 17+ (`NavigationStack`, `.searchable`, `List`, `ContentUnavailableView`).
- Soporte automático para **Light Mode y Dark Mode** usando exclusivamente colores semánticos del sistema.
- Soporte para **Dynamic Type** usando estilos tipográficos nativos (evitar tamaños de fuente fijos).

## 2. Tokens básicos (`DesignSystem`)

Mantener un fichero ligero `Core/Presentation/DesignSystem/DesignTokens.swift` con constantes mínimas:

### Espaciado (`DesignTokens.Spacing`)
- `xs`: `4`
- `sm`: `8`
- `md`: `12`
- `lg`: `16`
- `xl`: `24`

### Radios (`DesignTokens.Radius`)
- `sm`: `8` (miniaturas en lista)
- `md`: `12` (tarjetas / contenedores de metadata en detalle)
- `lg`: `16` (carátula principal en detalle)

### Tamaños de imagen (`DesignTokens.Artwork`)
- Miniatura en fila de lista: `56 × 56` pt
- Carátula en pantalla de detalle: `220 × 220` pt (con proporción 1:1 y recorte limpio)

### Colores semánticos
- Texto principal: `.primary`
- Texto secundario / metadata: `.secondary`
- Fondo principal: `Color(.systemBackground)` / fondo nativo de `List`
- Superficie de tarjetas / filas agrupadas: `Color(.secondarySystemBackground)`
- Acento: `.accentColor` (tinte nativo del sistema)
- Placeholder de imagen: `Color(.tertiarySystemFill)`

### Tipografía
- Título principal (detalle): `.title2.bold()`
- Subtítulo / artista (detalle): `.title3` en `.secondary`
- Título de fila (lista): `.headline`, `.lineLimit(1)`
- Subtítulo de fila (artista · álbum): `.subheadline` en `.secondary`, `.lineLimit(1)`
- Metadatos / etiquetas: `.caption` en `.secondary`

## 3. Pantallas y estados obligatorios

### Pantalla 1: Búsqueda (`SearchView`)
- Título de navegación: `"Buscar música"` (en español).
- Campo de búsqueda integrado con `.searchable(text: ..., prompt: "Buscar canciones o artistas")` (o barra equivalente clara y accesible desde el primer instante).
- **Estados obligatorios de la pantalla:**
  1. **`.idle`**: `ContentUnavailableView` con icono `magnifyingglass`, título `"Busca tu música"` y descripción breve `"Escribe el nombre de una canción o artista para empezar."`.
  2. **`.loading`**: `ProgressView("Buscando...")` centrado (o superpuesto limpio si ya había vista, evitando saltos bruscos).
  3. **`.loaded([Track])`**: `List` de `TrackRowView` con `NavigationLink(value: track)`. Cada fila muestra: carátula (`56×56`), título, artista y álbum/duración.
  4. **`.empty(query)`**: `ContentUnavailableView.search(text: query)` (nativo de iOS 17).
  5. **`.error(message)`**: `ContentUnavailableView` con icono `exclamationmark.triangle`, título `"No se pudieron cargar los resultados"`, descripción con el mensaje en español y botón `"Reintentar"`.

### Pantalla 2: Detalle (`TrackDetailView`)
- Contenedor `ScrollView` para asegurar que nunca se recorte contenido con Dynamic Type grande.
- Encabezado centrado: carátula grande (`220×220` con sombra suave opcional), título y nombre del artista.
- Bloque de información detallada (mínimo 3 campos; incluir sección limpia de pares clave-valor):
  - **Álbum**
  - **Género**
  - **Duración** (formateada `m:ss`, ej. `3:45`)
  - **Lanzamiento** (fecha legible en español)
  - **Precio** (si está disponible y es ≥ 0)
- Si falta un campo opcional, omitirlo limpiamente o mostrar `"No disponible"` de forma consistente sin romper el layout.

## 4. Imágenes remotas (`ArtworkImageView`)

- Crear un pequeño componente reutilizable con `AsyncImage`:
  - Mientras carga: rectángulo redondeado con placeholder (`Color(.tertiarySystemFill)`) y `ProgressView` discreto.
  - Si falla o URL nula: placeholder con icono SF Symbol `music.note` en `.secondary`.
  - Si carga: `.resizable().scaledToFill()` recortado con `RoundedRectangle`.

## 5. Accesibilidad básica

- Añadir `accessibilityIdentifier` en los elementos principales (ej. `search_results_list`, `track_row_<id>`, `retry_button`, `track_detail_title`) para buenas prácticas y posible testing UI.
- Agrupar etiquetas en filas de metadata cuando mejore la lectura con VoiceOver.
