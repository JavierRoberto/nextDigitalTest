# Requisitos y alcance del desafío técnico

> **Cuándo leer este fichero:** al planificar una feature, resolver dudas de alcance, revisar *edge cases* o hacer la auditoría final antes de entregar.

## 1. Objetivo

Construir una app iOS sencilla que consuma la **iTunes Search API** y demuestre claridad de código, separación de responsabilidades, manejo correcto de concurrencia/cancelación, caché en memoria con expiración (TTL) y testing unitario sólido.

## 2. API pública elegida

- **Endpoint:** `https://itunes.apple.com/search`
- **Parámetros base:**
  - `term`: texto buscado por el usuario (URL-encoded mediante `URLComponents`).
  - `media=music`
  - `entity=song`
  - `limit=25`
- **Autenticación:** ninguna (el evaluador debe poder clonar y ejecutar sin configurar claves).
- **Campos relevantes mapeados a `Domain` (supera el mínimo de 3 campos en detalle):**
  - `id` (`trackId`)
  - `title` (`trackName`)
  - `artistName` (`artistName`)
  - `albumName` (`collectionName`)
  - `genre` (`primaryGenreName`)
  - `releaseDate` (`releaseDate`)
  - `durationMillis` (`trackTimeMillis`)
  - `price` y `currency` (`trackPrice`, `currency`)
  - `artworkThumbnailURL` (`artworkUrl100`) y `artworkLargeURL` (derivada a `600x600` para detalle)

## 3. Requisitos funcionales

### RF-1: Pantalla de búsqueda
- Primera pantalla de la app con un campo de texto para buscar contra la API.
- Los resultados se muestran en una lista clara y escaneable.
- Estados visuales bien resueltos:
  - Inicial (sin búsqueda aún): indicación breve al usuario.
  - Cargando: indicador de progreso no bloqueante.
  - Con resultados: listado de elementos.
  - Sin resultados: mensaje claro de búsqueda vacía.
  - Error: mensaje entendible en español + acción de reintentar.

### RF-2: Cancelación de búsquedas en curso
- Si el usuario inicia una nueva búsqueda antes de que termine la anterior:
  - La petición/tarea en curso debe cancelarse.
  - Los resultados de búsquedas anteriores **nunca** deben mostrarse ni sobrescribir los actuales.
- Un error de cancelación (`CancellationError` / `URLError.cancelled`) **no** debe mostrarse como un error en la UI.

### RF-3: Pantalla de detalle
- Al pulsar un elemento de la lista, navegar a la pantalla de detalle.
- Mostrar información relevante del elemento seleccionado (mínimo 3 campos; aquí mostraremos carátula, título, artista, álbum, género, duración, fecha de lanzamiento y precio si está disponible).

## 4. Requisitos técnicos

### RT-1: Arquitectura
- Separación clara en carpetas `Domain`, `Data` y `Presentation` (más `App` como *Composition Root*).

### RT-2: UI
- 100% SwiftUI (iOS 17+).

### RT-3: Concurrencia y asincronía
- Swift Concurrency (`async/await`, cancelación cooperativa).
- Soportar cancelación explícita de tareas de búsqueda y evitar *race conditions*.

### RT-4: Caché en memoria con TTL
- Almacenar resultados por query normalizada durante un tiempo limitado entre **2 y 5 minutos** (valor por defecto recomendado: **3 minutos / 180 segundos**).
- Si existe un resultado cacheado válido (no expirado), devolverlo **sin realizar llamada de red**.
- Si la caché ha expirado, obtener los datos desde red y actualizar la caché.
- Caché en memoria es suficiente (persistencia en disco explícitamente fuera de alcance).

### RT-5: Tests
- **Obligatorios:**
  - Tests de `Domain` usando repositorios mockeados.
  - Tests de `Data` validando el comportamiento de la caché (cache hit, cache miss, expiración por TTL y actualización tras expiración).
- **Opcionales muy valorados (incluir):**
  - Tests de `Presentation` (`SearchViewModel`), incluyendo la verificación explícita de cancelación y ausencia de resultados obsoletos.

## 5. Edge cases a contemplar

- Query vacía o solo espacios: no disparar petición de red; volver al estado inicial y cancelar cualquier búsqueda en curso.
- Normalización de query en caché: `"  Queen  "` y `"queen"` deben compartir la misma entrada de caché.
- Caracteres especiales / acentos / espacios en la búsqueda: codificación segura con `URLComponents`.
- Campos opcionales ausentes en la respuesta JSON de iTunes (por ejemplo, `trackPrice` negativo o ausente, `collectionName` nil, `releaseDate` nil): decodificación defensiva sin fallar toda la lista.
- Fallo de red cuando no hay caché válida: propagar error y **no** guardar un resultado vacío en caché.

## 6. Fuera de alcance (No hacer)

- Persistencia en disco (SwiftData / CoreData / UserDefaults para resultados).
- Paginación infinita, filtros avanzados, favoritos o reproducción de audio.
- Dependencias de terceros (ni networking ni DI ni mocks externos).
- Animaciones complejas o sistema de diseño recargado.

## 7. Checklist antes de entregar

- [ ] Compila sin errores ni warnings de concurrencia estricta.
- [ ] Todos los tests de `Domain`, `Data` y `Presentation` pasan de forma determinista.
- [ ] Búsqueda, cancelación, detalle y caché verificados manualmente en simulador.
- [ ] `README.md` en español explicando API elegida, cómo ejecutar el proyecto y decisiones técnicas (arquitectura, concurrencia/cancelación y caché).
