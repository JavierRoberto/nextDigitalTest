import Foundation

extension SearchError {
    var localizedUserMessage: String {
        switch self {
        case .invalidURL:
            return "La búsqueda contiene caracteres no válidos. Inténtalo con otro texto."
        case .networkUnavailable:
            return "No hay conexión a internet o el servidor no responde. Comprueba tu red e inténtalo de nuevo."
        case .invalidResponse:
            return "El servicio de búsqueda devolvió una respuesta inesperada. Inténtalo de nuevo más tarde."
        case .decodingFailed:
            return "No se pudieron procesar los datos recibidos del servidor."
        case .unexpected:
            return "Ha ocurrido un error inesperado al realizar la búsqueda."
        }
    }
}
