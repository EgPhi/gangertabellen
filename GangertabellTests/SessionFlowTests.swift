import Foundation
import Testing
@testable import Gangertabell

/// Spelar igenom hela pass via AppState och SessionViewModel, med data i en temporär mapp.
@MainActor
@Suite("Passflöde", .serialized)
struct SessionFlowTests {
    private func makeApp() -> (AppState, PersistenceStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("GangertabellTests-\(UUID().uuidString)", isDirectory: true)
        let store = PersistenceStore(directory: dir)
        let app = AppState(store: store)
        app.soundOn = false
        return (app, store)
    }

    private func answer(_ vm: SessionViewModel, correctly: Bool) {
        guard let q = vm.question else { return }
        vm.input = String(correctly ? q.answer : q.answer + 1)
        vm.submit()
    }

    @Test("Daglig utmaning: 20 rätt ger slutfört, felfritt pass som sparas")
    func dailyPerfect() throws {
        let (app, store) = makeApp()
        app.startSession(.daily)
        let vm = try #require(app.activeSession)
        for _ in 0..<20 { answer(vm, correctly: true) }

        #expect(app.activeSession == nil)
        let summary = try #require(app.lastSummary)
        #expect(summary.record.completed)
        #expect(summary.record.correct == 20 && summary.record.questions == 20)
        #expect(summary.record.bestCombo == 20)
        #expect(app.profile.dailyPerfectCount == 1)
        #expect(app.isDailyDoneToday)
        #expect(app.profile.xp > 0 && app.profile.coins > 0)
        #expect(app.profile.streak.current == 1)

        let reloaded = store.load()
        #expect(reloaded.sessions.count == 1)
        #expect(reloaded.facts.count == 20)
        #expect(reloaded.profile.totalCorrect == 20)
    }

    @Test("Överlevnad tar slut efter tre fel och tiden per fråga krymper vid rätt")
    func survival() throws {
        let (app, _) = makeApp()
        app.startSession(.survival)
        let vm = try #require(app.activeSession)
        let start = vm.questionTimeLimit
        for _ in 0..<4 { answer(vm, correctly: true) }
        #expect(vm.questionTimeLimit == start - 4 * SessionViewModel.survivalStep)

        answer(vm, correctly: false)
        answer(vm, correctly: false)
        #expect(vm.lives == 1)
        #expect(app.activeSession != nil)
        answer(vm, correctly: false)

        #expect(app.activeSession == nil)
        #expect(app.lastSummary?.record.correct == 4)
        #expect(app.lastSummary?.record.completed == true)
    }

    @Test("Esc i Sprint avbryter utan personbästa, men svaren sparas")
    func abortSprint() throws {
        let (app, _) = makeApp()
        app.startSession(.sprint)
        let vm = try #require(app.activeSession)
        for _ in 0..<3 { answer(vm, correctly: true) }
        app.abortActiveSession()

        let summary = try #require(app.lastSummary)
        #expect(!summary.record.completed)
        #expect(app.profile.personalBests[GameMode.sprint.rawValue] == nil)
        #expect(app.profile.totalCorrect == 3)
    }

    @Test("Esc utan svar sparar inget pass")
    func abortEmpty() throws {
        let (app, _) = makeApp()
        app.startSession(.training)
        app.abortActiveSession()
        #expect(app.lastSummary == nil)
        #expect(app.data.sessions.isEmpty)
    }

    @Test("Ogiltig inmatning ignoreras och combo nollställs vid fel")
    func comboAndInput() throws {
        let (app, _) = makeApp()
        app.startSession(.training)
        let vm = try #require(app.activeSession)
        vm.input = ""
        vm.submit()
        #expect(vm.answered == 0)

        for _ in 0..<5 { answer(vm, correctly: true) }
        #expect(vm.combo == 5 && vm.multiplier == 2)
        answer(vm, correctly: false)
        #expect(vm.combo == 0 && vm.bestCombo == 5)
        #expect(vm.feedback?.correct == false)
        app.abortActiveSession()
        #expect(app.lastSummary?.record.score == 5)
    }

    @Test("Bara valda tabeller används i träning")
    func tableSelection() throws {
        let (app, _) = makeApp()
        app.setAllTables(false)
        app.toggleTable(11)
        app.startSession(.training)
        let vm = try #require(app.activeSession)
        for _ in 0..<50 {
            #expect(vm.question?.fact.involves(11) == true)
            answer(vm, correctly: true)
        }
        app.abortActiveSession()
    }
}
