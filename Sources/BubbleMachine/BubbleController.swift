import Combine

class BubbleController: ObservableObject {
    @Published var isBlowingBig = false
    @Published var isBlowingSmall = false

    init() {}
}
