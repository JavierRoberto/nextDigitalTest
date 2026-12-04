# Estrategia de testing (Swift Testing)

> **Cuándo leer este fichero:** al escribir, modificar, organizar o depurar tests unitarios.

## 1. Framework y convenciones

- Framework: **Swift Testing** (`import Testing`).
- Agrupar tests por componente con `@Suite("...")`.
- Usar `@Test("descripción clara del comportamiento esperado")` en inglés (siguiendo la convención de idioma del código).
- Usar `#expect(...)` y `#require(...)` en lugar de `XCTAssert*`.
- Estructura interna de cada test: **Arrange / Act / Assert** claramente separados.

## 2. Principios de calidad en tests

- **100% deterministas y rápidos:** prohibido usar `Task.sleep` real para probar expiración de caché o timeouts largos.
  - Para TTL de caché: inyectar un `TestClock` mutable y seguro (`@Sendable () -> Date`).
  - Para cancelación en `SearchViewModel`: usar un debounce inyectable de `.zero` (o mínimo) y un mock con `CheckedContinuation` / `AsyncStream` que permita controlar exactamente cuándo se suspende y resuelve cada llamada.
- **Sin red real:** ningún test unitario debe hacer peticiones HTTP reales.
- **Dobles de prueba ligeros:** mocks y spies manuales que conformen los protocolos de `Domain` y `Data`, seguros bajo Swift 6 (`actor` o estado aislado en `@MainActor` según corresponda).

## 3. Cobertura obligatoria por capa

### A. `DomainTests` (Obligatorio por enunciado)
Tests de `SearchTracksUseCase` usando `MockTrackSearchRepository`:
1. Devuelve las canciones del repositorio cuando la búsqueda tiene éxito.
2. Normaliza/recorta espacios en la query antes de delegar (o rechaza/retorna vacío en query vacía o solo espacios sin invocar al repositorio).
3. Propaga el error de dominio si el repositorio falla.
4. Propaga `CancellationError` si la tarea se cancela.

### B. `DataTests` (Obligatorio por enunciado)
Tests de `InMemorySearchCache` y `DefaultTrackSearchRepository` (usando `MockHTTPClient` + `TestClock`):
1. **Cache miss:** la primera búsqueda llama a red una vez, mapea los DTOs correctamente y almacena el resultado en caché.
2. **Cache hit (dentro del TTL):** una segunda búsqueda con la misma query antes de expirar el TTL devuelve los resultados cacheados **con 0 llamadas adicionales a red**.
3. **Normalización de clave en caché:** buscar `"  Beatles "` tras haber buscado `"beatles"` produce un *cache hit* sin llamada de red.
4. **Expiración de caché (TTL):** avanzar `TestClock` más allá del TTL provoca una nueva llamada de red y actualiza la caché con los datos frescos.
5. **No envenenamiento de caché:** si la llamada de red falla, el error se propaga y no se almacena un resultado vacío en caché.
6. **Mapeo DTO → Domain:** valida el mapeo de campos presentes y manejo defensivo de campos opcionales ausentes o inválidos (ej. precio negativo).

### C. `PresentationTests` (Opcional en enunciado, incluido por alto valor)
Tests de `SearchViewModel` (`@MainActor`) con `MockSearchTracksUseCase`:
1. Estado inicial es `.idle`.
2. Búsqueda exitosa transiciona a `.loaded(tracks)`.
3. Búsqueda sin resultados transiciona a `.empty(query)`.
4. Fallo de búsqueda transiciona a `.error(message)` y la acción `retry()` reintenta la última query.
5. Limpiar el texto de búsqueda cancela la tarea activa y vuelve a `.idle`.
6. **Test clave de cancelación y race condition:**
   - Se lanza búsqueda `"A"` que queda suspendida en el mock.
   - Antes de que termine `"A"`, se lanza búsqueda `"B"`.
   - Se verifica que la tarea de `"A"` recibe cancelación.
   - Aunque `"A"` resolviera o fallara con `CancellationError` después, el estado final del ViewModel muestra exclusivamente los resultados de `"B"` (nunca los de `"A"` ni un estado de error por cancelación).

## 4. Organización de ficheros de test

```text
NextDigitalTestTests/
├── Helpers/
│   ├── TestClock.swift
│   └── Track+Fixtures.swift
└── Features/
    └── Search/
        ├── Domain/
        │   └── SearchTracksUseCaseTests.swift
        ├── Data/
        │   ├── InMemorySearchCacheTests.swift
        │   ├── DefaultTrackSearchRepositoryTests.swift
        │   └── TrackDTOMapperTests.swift
        └── Presentation/
            └── SearchViewModelTests.swift
```
