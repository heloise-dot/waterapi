import Fluent
import Vapor
import JWT

struct AuthController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        auth.post("register", use: register)
        auth.post("login", use: login)
        
        // Example of a protected route
        let tokenProtected = auth.grouped(UserPayload.guardMiddleware())
        tokenProtected.get("me", use: me)
    }

    // POST /auth/register
    func register(req: Request) async throws -> HTTPStatus {
        let registerRequest = try req.content.decode(RegisterRequest.self)
        
        // Simple email validation
        guard registerRequest.email.contains("@") else {
            throw Abort(.badRequest, reason: "Invalid email format")
        }
        
        // Simple password strength check
        guard registerRequest.password.count >= 8 else {
            throw Abort(.badRequest, reason: "Password must be at least 8 characters long")
        }

        let passwordHash = try Bcrypt.hash(registerRequest.password)
        let user = User(email: registerRequest.email, passwordHash: passwordHash)
        
        try await user.save(on: req.db)
        return .ok
    }

    // POST /auth/login
    func login(req: Request) async throws -> LoginResponse {
        let loginRequest = try req.content.decode(LoginRequest.self)
        
        guard let user = try await User.query(on: req.db)
            .filter(\.$email == loginRequest.email)
            .first() else {
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }
        
        guard try Bcrypt.verify(loginRequest.password, created: user.passwordHash) else {
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }
        
        let payload = UserPayload(
            exp: .init(value: Date().addingTimeInterval(24 * 60 * 60)), // 24 hours
            userID: try user.requireID()
        )
        
        return LoginResponse(
            token: try req.jwt.sign(payload)
        )
    }

    // GET /auth/me
    func me(req: Request) async throws -> UserDTO {
        let payload = try req.auth.require(UserPayload.self)
        guard let user = try await User.find(payload.userID, on: req.db) else {
            throw Abort(.notFound)
        }
        return try UserDTO(id: user.requireID(), email: user.email, createdAt: user.createdAt)
    }
}

// DTOs for Auth
struct RegisterRequest: Content {
    var email: String
    var password: String
}

struct LoginRequest: Content {
    var email: String
    var password: String
}

struct LoginResponse: Content {
    var token: String
}

struct UserDTO: Content {
    var id: UUID
    var email: String
    var createdAt: Date?
}
