import Vapor
import JWT

struct JWTAuthMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        // This middleware ensures that a valid JWT is present and authenticates the UserPayload
        try request.jwt.verify(as: UserPayload.self)
        return try await next.respond(to: request)
    }
}

// Extension to make it easier to use
extension UserPayload {
    static func authenticator() -> JWTAuthMiddleware {
        return JWTAuthMiddleware()
    }
}
