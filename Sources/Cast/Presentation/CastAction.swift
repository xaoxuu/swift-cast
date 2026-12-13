import SwiftUI

public struct CastAction: Identifiable {
    public let id = UUID()
    public let identifier: String?
    var identity: AnyHashable { identifier.map(AnyHashable.init) ?? AnyHashable(id) }
    public var isEnabled: Bool
    public var title: String
    public let role: ButtonRole?
    let handler: @MainActor (CastHandle) -> Void

    public init(_ title: String, role: ButtonRole? = nil, id: String? = nil,
                isEnabled: Bool = true,
                perform: @escaping @MainActor (CastHandle) -> Void = { $0.dismiss() }) {
        self.title = title
        self.identifier = id
        self.isEnabled = isEnabled
        self.role = role
        self.handler = perform
    }
}
