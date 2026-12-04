# AGENTS.md

Orquestador de contexto para desarrollo asistido por IA en este repositorio iOS.
**Principio clave:** no cargues todos los documentos por defecto. Lee **solo** los ficheros de `docs/agent/` cuya condición aplique a tu tarea actual.

## Contexto rápido del proyecto

- **Objetivo:** App iOS sencilla de búsqueda y detalle contra la **iTunes Search API** (sin API key) para prueba técnica, enfocada en arquitectura limpia, cancelación de concurrencia, caché en memoria con TTL y tests.
- **Stack:** iOS 17+, Swift 6 (strict concurrency), SwiftUI (`@Observable`), Swift Concurrency (`async/await`, `actor`), Swift Testing (`import Testing`).
- **Arquitectura:** Clean Architecture orientada a features (feature-first) dentro del target principal: `App/`, `Core/{Domain,Data,Presentation}` y `Features/{Search,TrackDetail}/{Domain,Data,Presentation}`.
- **Idiomas:** Código fuente y tests en **inglés**; textos de la UI, documentación del agente y `README.md` en **español**.

## Enrutamiento de contexto (carga bajo demanda)

Antes de planificar, escribir o revisar código, **lee obligatoriamente** los documentos que correspondan:

| Tarea o rutas afectadas | Fichero obligatorio |
| :--- | :--- |
| Planificar features, validar alcance, edge cases o revisión final antes de entregar | `docs/agent/requirements.md` |
| Crear/modificar capas, carpetas, DI, navegación, concurrencia/cancelación o caché | `docs/agent/architecture.md` |
| Escribir o refactorizar cualquier fichero `.swift` | `docs/agent/coding-standards.md` |
| Crear o modificar vistas SwiftUI (`*/Presentation/`, componentes, estilos, estados UI) | `docs/agent/design-system.md` |
| Crear, modificar o depurar tests (`*Tests/`) | `docs/agent/testing.md` |

## Reglas globales inviolables

1. **Dependencias estrictas:** `Domain` no importa `SwiftUI` ni conoce DTOs, `URLSession` ni caché. El flujo de dependencias es `Presentation -> Domain <- Data`.
2. **Cancelación sin condiciones de carrera:** Toda búsqueda nueva debe cancelar la anterior y garantizar que una respuesta obsoleta nunca sobrescriba el estado actual.
3. **Caché determinista y thread-safe:** La caché en memoria con TTL (2–5 min) debe ser segura en concurrencia (`actor`) y recibir un reloj inyectable para testear expiración sin `sleep`.
4. **Simplicidad intencional:** No añadir librerías de terceros ni funcionalidades fuera de alcance (sin persistencia en disco, sin reproductor de audio complejo, sin sobreingeniería visual).
5. **Verificación obligatoria:** Ninguna tarea de código se da por terminada sin compilar sin warnings nuevos y pasar los tests relevantes.

## Comandos de verificación

```bash
# Compilar app y target de tests sin requerir simulador instalado
xcodebuild build-for-testing \
  -project NextDigitalTest.xcodeproj \
  -scheme NextDigitalTest \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO

# Compilar y ejecutar tests unitarios (requiere runtime de iOS Simulator)
xcodebuild test \
  -project NextDigitalTest.xcodeproj \
  -scheme NextDigitalTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Convención de entrega

- Al completar una feature o cambio relevante, verifica el checklist de `docs/agent/requirements.md`.
- Mantén `README.md` sincronizado con cualquier decisión técnica importante (API elegida, arquitectura, cancelación, caché y cómo ejecutar el proyecto).
