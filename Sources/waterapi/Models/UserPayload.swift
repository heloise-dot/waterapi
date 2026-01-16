import Vapor
import JWT

struct UserPayload: JWTPayload, Authenticatable {
    // Standard payload fields
    var exp: ExpirationClaim
    
    // Custom payload fields
    var userID: UUID

    func verify(using signer: JWTSigner) throws {
        try self.exp.verifyNotExpired()
    }
}
