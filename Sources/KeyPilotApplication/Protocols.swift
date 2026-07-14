import KeyPilotCore

public protocol EventSource: Sendable {
    func start() throws
    func stop()
}

public protocol ActionExecuting: Sendable {
    func execute(_ action: MappingAction) async throws
}

public protocol MappingRepository: Sendable {
    func load() async throws -> [KeyMapping]
    func save(_ mappings: [KeyMapping]) async throws
}

