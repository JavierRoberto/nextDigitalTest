# Estándares de código (Swift 6 / Clean Code / Seguridad básica)

> **Cuándo leer este fichero:** siempre que vayas a escribir, editar o refactorizar código `.swift`.

## 1. Idioma y convenciones de nombres

- **Código en inglés:** nombres de tipos, propiedades, métodos, parámetros, casos de `enum` y comentarios técnicos.
- **UI en español:** literales visibles por el usuario en vistas y mensajes de error presentables (centralizados o claros, sin mezclar idiomas en pantalla).
- Sigue las [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/): nombres claros en el punto de uso, sin abreviaturas crípticas (`resp`, `mgr`, `arr`).
- Un tipo principal por fichero con el mismo nombre del tipo.

## 2. Swift 6 y concurrencia segura

- Todo tipo que cruce límites de concurrencia (`Domain` entities, protocolos de repositorio/cliente/caché, errores) debe conformar `Sendable`.
- Usa `@MainActor` exclusivamente en la capa de presentación (`SearchViewModel`, helpers de UI), nunca en `Domain` ni en `Data`.
- Evita `Task.detached` salvo justificación explícita; prefiere concurrencia estructurada y herencia de prioridad/cancelación.
- Nunca silencies `CancellationError` dentro de un `catch` genérico que lo convierta en un error de red o UI: trátalo explícitamente primero.
- Evita `@unchecked Sendable` en código de producción; si hace falta estado mutable compartido, usa un `actor`.

## 3. Clean Code y mantenibilidad

- **Sin force unwraps en producción:** prohibido `!`, `as!`, `try!` (salvo constantes de compile-time imposibles de fallar si no hay alternativa, preferiblemente ni eso).
- **Funciones pequeñas y con una sola responsabilidad:** extrae helpers privados con nombres autoexplicativos cuando un método supere ~25-30 líneas o mezcle niveles de abstracción.
- **Inyección por constructor:** todas las dependencias pasan por `init(...)` mediante protocolos; prohibido usar singletons globales ocultos (como `URLSession.shared` cableado dentro de métodos sin permitir inyección).
- **Manejo de errores tipado:** mapea errores de transporte/HTTP/decodificación a un `SearchError: Error, Equatable, Sendable` de dominio claro. Nunca devuelvas `[]` silenciosamente ante un fallo de red real.
- **Sin ruido residual:** nada de `print(...)`, código comentado, `TODO`s sin resolver o imports sin usar.

## 4. Buenas prácticas de SwiftUI

- Las vistas (`View`) son declarativas y tontas: **cero lógica de negocio, cero networking y cero lógica de caché** en vistas.
- Divide vistas grandes en subvistas privadas o componentes pequeños cuando el `body` pierda legibilidad.
- Usa `@State` para el ciclo de vida del `@Observable` ViewModel en la vista propietaria y pásalo según necesidad.
- Evita trabajo pesado dentro de `body` (formateadores de fecha/duración/precio deben ser ligeros o `static` reutilizables).

## 5. Seguridad e higiene básica

- **HTTPS obligatorio:** todas las URLs deben usar `https://` (no relajar App Transport Security en `Info.plist`).
- **Construcción segura de URLs:** usa siempre `URLComponents` y `URLQueryItem`; nunca concatenes strings para formar queries.
- **Validación de respuestas HTTP:** verifica el código de estado (`200..<300`) antes de intentar decodificar.
- **Sin secretos en el repositorio:** no incluir tokens, claves ni URLs privadas.
- **Logging seguro:** si se usa `Logger` (`OSLog`), no registrar payloads completos ni datos sensibles; mantener logs mínimos y útiles solo para diagnóstico.
