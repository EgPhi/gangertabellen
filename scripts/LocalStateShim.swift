// Används bara av scripts/build-local.sh (bygge utan Xcode). Xcode-projektet använder den riktiga @State.
import SwiftUI
import Combine
@propertyWrapper struct LocalState<Value>: DynamicProperty {
    final class Box: ObservableObject { @Published var value: Value; init(_ v: Value) { value = v } }
    @StateObject private var box: Box
    init(wrappedValue: Value) { _box = StateObject(wrappedValue: Box(wrappedValue)) }
    var wrappedValue: Value { get { box.value } nonmutating set { box.value = newValue } }
    var projectedValue: Binding<Value> { $box.value }
}
