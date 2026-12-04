# Arquitectura y decisiones técnicas

> **Cuándo leer este fichero:** al crear o reorganizar carpetas/ficheros, definir contratos entre capas, configurar inyección de dependencias, navegación, concurrencia/cancelación o caché.

## 1. Estructura de carpetas

Separación *feature-first* con capas Clean Architecture (`Domain`, `Data`, `Presentation`) dentro de cada feature y piezas compartidas en `Core/`:

```text
NextDigitalTest/
├── App/
│   ├── NextDigitalTestApp.swift      # Entry point (propietario de @State raíz)
│   └── AppContainer.swift            # Composition Root (fábrica de dependencias)
├── Core/                             # Compartido entre features
│   ├── Domain/
│   │   ├── Entities/Track.swift      # Entidad de dominio compartida
│   │   └── Errors/SearchError.swift  # Errores de dominio
│   ├── Data/
│   │   └── Network/HTTPClient.swift  # Cliente HTTP protocolo + URLSessionHTTPClient
│   └── Presentation/
│       └── DesignSystem/             # DesignTokens, ArtworkImageView, TrackFormatters
├── Features/
│   ├── Search/
│   │   ├── Domain/
│   │   │   ├── Repositories/TrackSearchRepository.swift
│   │   │   └── UseCases/SearchTracksUseCase.swift
│   │   ├── Data/
│   │   │   ├── Cache/                # SearchCache + InMemorySearchCache (actor con TTL)
│   │   │   ├── DTOs/                 # ITunesSearchResponseDTO
│   │   │   ├── Mappers/              # TrackDTOMapper
│   │   │   ├── Network/              # ITunesSearchEndpoint
│   │   │   └── Repositories/         # DefaultTrackSearchRepository
│   │   └── Presentation/             # SearchView, SearchViewModel, SearchState, TrackRowView
│   └── TrackDetail/
│       └── Presentation/             # TrackDetailView
└── Resources/
    └── Assets.xcassets
```

## 2. Regla de dependencias

```text
Presentation ──▶ Domain ◀── Data
         ▲                   ▲
         └─────── App ───────┘  (Composition Root)
```

- **`Domain`**:
  - Solo importa `Foundation` (nunca `SwiftUI` ni tipos de red/DTOs).
  - Define entidades inmutables (`struct`, `Sendable`, `Equatable`, `Identifiable`, `Hashable`), errores de dominio, protocolos de repositorio y casos de uso.
- **`Data`**:
  - Implementa los protocolos definidos en `Domain`.
  - Encapsula networking (`URLSession`), decodificación de DTOs, mapeo a entidades de dominio y caché en memoria con TTL.
  - Nunca expone DTOs ni errores crudos de decodificación hacia `Presentation`.
- **`Presentation`**:
  - Importa `SwiftUI` y conoce únicamente `Domain` (casos de uso, entidades y errores de dominio).
  - Nunca importa ni instancia implementaciones concretas de `Data`.
- **`App`**:
  - Único lugar donde se cablean las implementaciones concretas (`AppContainer`) e inyectan hacia `Presentation`.

## 3. Diseño de concurrencia y cancelación

La cancelación es un pilar de la prueba y debe funcionar de extremo a extremo sin condiciones de carrera:

1. **Aislamiento en `Presentation`:**
   - `SearchViewModel` está anotado con `@MainActor` y `@Observable`.
   - Mantiene una referencia `private var searchTask: Task<Void, Never>?` y un identificador monotónico o verificación de la query activa (`activeQuery`) para defensa en profundidad.
2. **Al cambiar la query o lanzar nueva búsqueda:**
   - Cancelar inmediatamente `searchTask?.cancel()`.
   - Normalizar la query (`trimmingCharacters(in: .whitespacesAndNewlines)`). Si queda vacía, limpiar a `.idle` y retornar sin lanzar `Task`.
   - Crear una nueva `Task` que:
     1. Aplique un *debounce* breve configurable (ej. 300 ms por defecto, inyectable en el ViewModel para tests rápidos sin esperas).
     2. Compruebe `try Task.checkCancellation()` antes de pasar a `.loading` y antes de invocar el caso de uso.
     3. Llame a `try await searchTracksUseCase.execute(query: query)`.
     4. Compruebe `!Task.isCancelled` antes de mutar `state` con los resultados o con un error.
3. **Propagación cooperativa en `Data`:**
   - `URLSession.data(for:)` soporta cancelación cooperativa en Swift Concurrency.
   - Comprobar `try Task.checkCancellation()` antes y después de la llamada de red (y antes de guardar en caché si conviene) para evitar trabajo innecesario.
4. **Manejo de errores de cancelación:**
   - Capturar `CancellationError` y `URLError` con `code == .cancelled` y tratarlos como salida limpia (nunca pasar la UI a `.error` por una cancelación).

## 4. Diseño de la caché en memoria con TTL

- **Implementación:** `actor InMemorySearchCache` (o genérica `actor ExpiringMemoryCache<Key: Hashable & Sendable, Value: Sendable>`) detrás de un protocolo `SearchCache` (`Sendable`) para facilitar testing e intercambio.
- **Clave normalizada:** `query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()`.
- **TTL:** configurable por constructor; valor por defecto **180 segundos (3 minutos)** (dentro del rango de 2 a 5 minutos pedido).
- **Reloj inyectable:** pasar `now: @Sendable () -> Date = Date.init` al inicializador de la caché. Esto garantiza tests 100% deterministas y instantáneos sin usar `Task.sleep`.
- **Política de lectura y escritura en el repositorio (`DefaultTrackSearchRepository`):**
  1. Consultar la caché con la clave normalizada.
  2. Si existe entrada y `now() < entry.expirationDate` → devolver el valor cacheado **sin tocar el `HTTPClient`**.
  3. Si la entrada existe pero expiró → eliminarla (eviction perezosa) y continuar a red.
  4. Llamar a red, mapear DTOs a `Domain` y comprobar cancelación.
  5. Guardar en caché con `expirationDate = now().addingTimeInterval(ttl)` y devolver los resultados.
  6. Si la llamada de red falla o se cancela → **no** escribir en caché.

## 5. Navegación

- Usar `NavigationStack` en la vista raíz con navegación basada en valor:
  - `NavigationLink(value: track)` en cada fila de la lista.
  - `.navigationDestination(for: Track.self) { track in TrackDetailView(track: track) }`.
- Mantener la navegación simple y declarativa (sin routers complejos innecesarios para 2 pantallas).
