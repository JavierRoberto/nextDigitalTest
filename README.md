# NextDigitalTest — Buscador de Música (iOS)

Aplicación iOS desarrollada en **SwiftUI** y **Swift 6** como solución al desafío técnico: búsqueda de canciones contra una API pública, pantalla de detalle, cancelación de búsquedas en curso, caché en memoria con expiración (TTL) y suite de tests unitarios.

## API pública elegida

Se ha elegido la **iTunes Search API** (`https://itunes.apple.com/search`) por los siguientes motivos:

- **Sin API key ni configuración previa:** se puede clonar y ejecutar directamente.
- **Rápida y estable**, con soporte nativo para búsqueda por texto (`term`, `media=music`, `entity=song`, `limit=25`).
- **Metadatos ricos** para la pantalla de detalle: carátula, título, artista, álbum, género, duración, fecha de lanzamiento y precio.

## Requisitos y cómo ejecutar el proyecto

- **Xcode 16+** (Swift 6) con un runtime de **iOS Simulator (iOS 17+)**.
- **Sin dependencias externas** (0 librerías de terceros).

### Desde Xcode
1. Abrir `NextDigitalTest.xcodeproj`.
2. Seleccionar el esquema `NextDigitalTest` y un simulador iOS (por ejemplo, iPhone 16).
3. Pulsar `Cmd + R` para ejecutar la app o `Cmd + U` para ejecutar los tests unitarios.

### Desde terminal
```bash
# Compilar app y tests para iOS Simulator
xcodebuild build-for-testing \
  -project NextDigitalTest.xcodeproj \
  -scheme NextDigitalTest \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO

# Ejecutar tests unitarios (requiere simulador iOS instalado)
xcodebuild test \
  -project NextDigitalTest.xcodeproj \
  -scheme NextDigitalTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Decisiones técnicas

### 1. Arquitectura (Feature-first + Clean Architecture)
Se ha optado por una **Clean Architecture orientada a features** dentro del target principal, manteniendo el flujo estricto de dependencias `Presentation → Domain ← Data` y aislando cada funcionalidad en su propio espacio:

- **`App/`**: punto de entrada (`NextDigitalTestApp`, propietario del `@State` raíz) y *Composition Root* (`AppContainer`, fábrica de dependencias sin estado de UI).
- **`Core/`**: piezas compartidas entre features divididas por capa (`Core/Domain` con `Track` y `SearchError`; `Core/Data` con `HTTPClient` / `URLSessionHTTPClient`; `Core/Presentation/DesignSystem` con `DesignTokens`, `ArtworkImageView` y `TrackFormatters`).
- **`Features/Search/`**: encapsula sus tres capas propias:
  - **`Domain/`**: `TrackSearchRepository` y `SearchTracksUseCase` (solo importa `Foundation`).
  - **`Data/`**: `ITunesSearchEndpoint` (`URLComponents`), `ITunesSearchResponseDTO`, `TrackDTOMapper`, caché en memoria `InMemorySearchCache` (`actor`) y `DefaultTrackSearchRepository`.
  - **`Presentation/`**: `SearchView` (`@Bindable`), `SearchViewModel` (`@Observable`, `@MainActor`), `SearchState`, `SearchError+Localization` y `TrackRowView`.
- **`Features/TrackDetail/`**: capa `Presentation/` con `TrackDetailView`, sin capas vacías innecesarias al renderizar directamente la entidad `Track` compartida desde `Core/Domain`.

### 2. Concurrencia y cancelación
Para garantizar que una búsqueda anterior nunca sobrescriba una más reciente:

- `SearchViewModel` almacena la `Task` activa y la cancela inmediatamente (`searchTask?.cancel()`) ante cada cambio de query, envío manual o limpieza del campo.
- Aplica un *debounce* breve de 300 ms (inyectable como `.zero` en tests) para evitar llamadas innecesarias mientras el usuario escribe.
- Usa un identificador monotónico (`latestRequestID`) junto con comprobaciones de `!Task.isCancelled` como defensa en profundidad contra *race conditions*.
- `URLSession.data(for:)` y el repositorio propagan la cancelación cooperativa (`Task.checkCancellation()`). Los errores `CancellationError` / `URLError.cancelled` se descartan limpiamente sin mostrar un estado de error en la UI.

### 3. Caché en memoria con TTL
- Implementada como un `actor` (`InMemorySearchCache`) para garantizar *thread-safety* bajo Swift 6 sin bloqueos manuales.
- **TTL por defecto:** 180 segundos (3 minutos, configurable por constructor).
- **Normalización de clave:** recorta espacios y pasa a minúsculas (`"  Queen  "` y `"queen"` comparten entrada).
- **Reloj inyectable (`@Sendable () -> Date`):** permite testear la expiración de forma instantánea y determinista sin usar `sleep`.
- **Política de fallo:** los errores de red, HTTP o decodificación nunca escriben en caché.

### 4. Testing (`Swift Testing`)
Incluye tests unitarios deterministas y sin llamadas de red reales en las tres capas:

- **`DomainTests`**: `SearchTracksUseCaseTests` (búsqueda válida, normalización/query vacía, propagación de errores y cancelación).
- **`DataTests`**: `InMemorySearchCacheTests`, `DefaultTrackSearchRepositoryTests` (cache miss, cache hit sin llamada de red, normalización de clave, expiración tras TTL con `TestClock`, no envenenamiento ante error), `TrackDTOMapperTests` y `ITunesSearchEndpointTests`.
- **`PresentationTests`**: `SearchViewModelTests` (transiciones de estado, reintento, limpieza de búsqueda y verificación explícita de cancelación de búsquedas en vuelo sin sobrescritura de resultados obsoletos).
