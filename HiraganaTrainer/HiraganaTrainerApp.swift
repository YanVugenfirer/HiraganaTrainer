import SwiftUI

@main
struct HiraganaTrainerApp: App {
    @StateObject private var store = ProgressStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}

/// Every screen that can be pushed onto a navigation stack.
enum Route: Hashable {
    case letter(String)
    case trace(String)
    case quiz(QuizConfig)
    case daily
    case words
}

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { PathView().withRoutes() }
                .tabItem { Label("Path", systemImage: "flag.fill") }
            NavigationStack { ChartView().withRoutes() }
                .tabItem { Label("Kana chart", systemImage: "square.grid.2x2.fill") }
            NavigationStack { DrillHomeView().withRoutes() }
                .tabItem { Label("Drill", systemImage: "arrow.triangle.2.circlepath") }
            NavigationStack { ProgressScreen().withRoutes() }
                .tabItem { Label("Progress", systemImage: "rosette") }
        }
        .tint(Theme.indigo)
    }
}

extension View {
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .letter(let kana): LetterView(kana: kana)
            case .trace(let kana): TraceView(kana: kana)
            case .quiz(let config): QuizView(config: config)
            case .daily: DailyView()
            case .words: WordsView()
            }
        }
    }
}
