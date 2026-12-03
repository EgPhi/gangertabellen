import Foundation
import Observation

enum SidebarItem: String, CaseIterable, Identifiable, Hashable {
    case home, stats, heatmap, achievements, shop, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Träna"
        case .stats: "Statistik"
        case .heatmap: "Heatmap"
        case .achievements: "Prestationer"
        case .shop: "Butik"
        case .settings: "Inställningar"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "play.circle"
        case .stats: "chart.xyaxis.line"
        case .heatmap: "square.grid.3x3.fill"
        case .achievements: "trophy"
        case .shop: "paintpalette"
        case .settings: "gearshape"
        }
    }
}

/// Det SessionViewModel lämnar över när ett pass tar slut.
struct SessionResult {
    let mode: GameMode
    let answered: Int
    let correct: Int
    let bestCombo: Int
    let xp: Int
    let totalTimeMs: Int
    let completed: Bool
    let perfectTables: Set<Int>
    let fastAnswers: Int
    /// Snabbaste rätta svar i ms (endast för visning/delning).
    var fastestMs: Int? = nil
    /// Rätt/fel per fråga i ordning (endast för visning/delning).
    var answers: [Bool] = []
}

/// Det som visas på resultatskärmen.
struct SessionSummary: Identifiable {
    let id = UUID()
    let record: SessionRecord
    let isPersonalBest: Bool
    let previousBest: Int?
    let personalBestComment: String?
    let newAchievements: [AchievementDefinition]
    let coinsEarned: Int
    let previousLevel: Level
    let newLevel: Level
    let streakEvent: StreakEvent
    let streak: Int
    // Endast presentation:
    let endComment: String
    let streakComment: String?
    let banner: WordArt?
    let fastestMs: Int?
    let answers: [Bool]

    var isLevelUp: Bool { newLevel.number > previousLevel.number }
}

/// Appens centrala tillstånd: profil, statistik, navigering och aktivt pass.
@Observable
@MainActor
final class AppState {
    private(set) var data: AppData
    private(set) var factStats: [FactKey: FactStat]
    let achievements: [AchievementDefinition]
    let themes: [ThemeDefinition]
    let comments: CommentProvider

    var selection: SidebarItem? = .home
    private(set) var activeSession: SessionViewModel?
    private(set) var lastSummary: SessionSummary?
    var toast: String?
    /// Det Alve säger just nu (visas i ett hörn). nil = Alve syns inte.
    private(set) var alveMessage: String?
    /// Visar fönstret "Dela appen med en vän".
    var showShareApp = false

    @ObservationIgnored let sound = SoundPlayer()
    @ObservationIgnored private var alveTask: Task<Void, Never>?
    @ObservationIgnored let scheduler = LeitnerScheduler()
    @ObservationIgnored private let store: PersistenceStore
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    static let freezePrice = 150

    init(store: PersistenceStore = PersistenceStore(), bundle: Bundle = .main) {
        self.store = store
        let loaded = store.load()
        data = loaded
        factStats = Dictionary(loaded.facts.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
        achievements = ResourceLoader.decode([AchievementDefinition].self, from: "achievements", bundle: bundle) ?? []
        let loadedThemes = ResourceLoader.decode([ThemeDefinition].self, from: "themes", bundle: bundle) ?? []
        themes = loadedThemes.contains { $0.id == "standard" } ? loadedThemes : [.standard] + loadedThemes
        comments = CommentProvider(bundle: bundle)
        sound.enabled = loaded.settings.soundOn
    }

    // MARK: - Härledda värden

    var profile: Profile { data.profile }
    var level: Level { LevelSystem.level(forXP: profile.xp) }
    var levelProgress: Double { LevelSystem.progress(forXP: profile.xp) }
    var currentStreak: Int { StreakTracker.displayedStreak(profile.streak) }
    var masteredCount: Int { factStats.values.filter { $0.box == LeitnerScheduler.boxCount }.count }

    var currentTheme: Theme {
        let def = themes.first { $0.id == data.settings.selectedThemeID } ?? .standard
        return Theme(definition: def)
    }

    var selectedTables: Set<Int> { Set(data.settings.selectedTables) }

    var soundOn: Bool {
        get { data.settings.soundOn }
        set {
            data.settings.soundOn = newValue
            sound.enabled = newValue
            save()
        }
    }

    var animationsOn: Bool {
        get { data.settings.animationsOn }
        set { data.settings.animationsOn = newValue; save() }
    }

    var isDailyDoneToday: Bool { profile.dailyCompletedDays.contains(Self.dayKey(Date())) }

    nonisolated static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func sessionsOn(_ date: Date) -> Int {
        let cal = Calendar.current
        return data.sessions.filter { cal.isDate($0.date, inSameDayAs: date) }.count
    }

    // MARK: - Tabellval

    func toggleTable(_ table: Int) {
        var set = selectedTables
        if set.contains(table) { set.remove(table) } else { set.insert(table) }
        data.settings.selectedTables = set.sorted()
        save()
    }

    func setAllTables(_ on: Bool) {
        data.settings.selectedTables = on ? Tables.all : []
        save()
    }

    // MARK: - Pass

    func startSession(_ mode: GameMode) {
        if let current = activeSession { current.abort() }
        lastSummary = nil
        let vm = SessionViewModel(mode: mode, app: self, tables: selectedTables)
        activeSession = vm
        vm.start()
    }

    func abortActiveSession() {
        activeSession?.abort()
    }

    func dismissSummary() {
        lastSummary = nil
    }

    func recordAnswer(fact: FactKey, correct: Bool, timeMs: Int, at date: Date = Date()) {
        let current = factStats[fact] ?? FactStat(key: fact)
        factStats[fact] = scheduler.update(current, correct: correct, timeMs: timeMs, at: date)
    }

    func completeSession(_ result: SessionResult) {
        activeSession = nil
        guard result.answered > 0 else {
            save()
            return
        }

        let now = Date()
        let score = result.mode == .training ? result.bestCombo : result.correct
        let record = SessionRecord(
            mode: result.mode, date: now, questions: result.answered, correct: result.correct,
            bestCombo: result.bestCombo, xp: result.xp, totalTimeMs: result.totalTimeMs,
            score: score, completed: result.completed
        )

        var p = data.profile
        let previousLevel = LevelSystem.level(forXP: p.xp)
        var coins = ScoreCalculator.coins(forXP: result.xp, completed: result.completed)
        p.xp += result.xp
        p.totalCorrect += result.correct
        p.totalAnswered += result.answered
        p.bestCombo = max(p.bestCombo, result.bestCombo)
        p.fastAnswers += result.fastAnswers

        let previousStreak = p.streak.current
        let (streak, streakEvent) = StreakTracker.registerActivity(p.streak, on: now)
        p.streak = streak

        // Personbästa räknas bara för slutförda pass.
        let previousBest = p.personalBests[result.mode.rawValue]
        var isPB = false
        if result.completed && score > 0 {
            if let previousBest, score > previousBest { isPB = true }
            p.personalBests[result.mode.rawValue] = max(previousBest ?? 0, score)
        }

        if result.mode == .daily && result.completed {
            let key = Self.dayKey(now)
            if !p.dailyCompletedDays.contains(key) { p.dailyCompletedDays.append(key) }
            if result.correct == result.answered { p.dailyPerfectCount += 1 }
        }

        data.profile = p
        data.sessions.append(record)

        let context = AchievementContext(
            profile: p, session: record,
            sessionsToday: sessionsOn(now), totalSessions: data.sessions.count,
            perfectTables: result.perfectTables, masteredFacts: masteredCount,
            hour: Calendar.current.component(.hour, from: now)
        )
        let unlocked = unlockAchievements(context)
        coins += unlocked.count * ScoreCalculator.coinsPerAchievement
        data.profile.coins += coins
        save()

        if isPB { sound.play(.personalBest) } else if !unlocked.isEmpty { sound.play(.achievement) }
        else if result.mode == .survival { sound.play(.gameOver) }

        let newLevel = LevelSystem.level(forXP: data.profile.xp)
        let isLevelUp = newLevel.number > previousLevel.number
        let streakGrew = streak.current > previousStreak || streakEvent.usedFreezes > 0

        let streakComment: String?
        if streakEvent.broke {
            streakComment = comments.random(.streakBroken)
        } else if streakGrew && streak.current > 1 {
            streakComment = comments.random(.streakKept)
        } else {
            streakComment = nil
        }

        let banner: WordArt? = isLevelUp
            ? WordArtLibrary.random(for: .levelUp)
            : (isPB ? WordArtLibrary.random(for: .personalBest) : nil)

        lastSummary = SessionSummary(
            record: record,
            isPersonalBest: isPB,
            previousBest: previousBest,
            personalBestComment: isPB ? comments.random(.personalBest) : nil,
            newAchievements: unlocked,
            coinsEarned: coins,
            previousLevel: previousLevel,
            newLevel: newLevel,
            streakEvent: streakEvent,
            streak: data.profile.streak.current,
            endComment: comments.random(.sessionEnd),
            streakComment: streakComment,
            banner: banner,
            fastestMs: result.fastestMs,
            answers: result.answers
        )

        // Alve dyker upp vid nivåhöjning och efter långa streaks.
        if isLevelUp {
            showAlve(comments.alve(.levelUp))
        } else if streakGrew && streak.current >= Self.alveStreakThreshold {
            showAlve(comments.alve(.streak))
        }
    }

    // MARK: - Delning

    /// Anropas när användaren faktiskt delar, kopierar eller sparar ett resultat.
    func registerShare() {
        data.profile.sharedResults += 1
        checkAchievementsOutsideSession()
        save()
    }

    // MARK: - Alve

    static let alveStreakThreshold = 5
    /// Ungefär en chans på så här många svar att Alve svävar förbi mitt i ett pass.
    static let alveRandomOdds = 40

    func showAlve(_ text: String) {
        alveMessage = text
        alveTask?.cancel()
        alveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 7_000_000_000)
            guard !Task.isCancelled else { return }
            self?.alveMessage = nil
        }
    }

    func dismissAlve() {
        alveTask?.cancel()
        alveMessage = nil
    }

    /// Låser upp och returnerar nya achievements. Ger inga mynt; anroparen bestämmer.
    @discardableResult
    private func unlockAchievements(_ context: AchievementContext) -> [AchievementDefinition] {
        let new = AchievementEngine.newlyUnlocked(
            achievements, context: context,
            alreadyUnlocked: Set(data.profile.unlockedAchievements.keys)
        )
        let now = Date()
        for a in new { data.profile.unlockedAchievements[a.id] = now }
        return new
    }

    private func checkAchievementsOutsideSession() {
        let context = AchievementContext(
            profile: data.profile, session: nil,
            totalSessions: data.sessions.count, masteredFacts: masteredCount,
            hour: Calendar.current.component(.hour, from: Date())
        )
        let new = unlockAchievements(context)
        guard !new.isEmpty else { return }
        data.profile.coins += new.count * ScoreCalculator.coinsPerAchievement
        sound.play(.achievement)
        showToast("Ny prestation: " + new.map(\.name).joined(separator: ", "))
    }

    // MARK: - Butik

    enum PurchaseError: Error { case tooExpensive, alreadyOwned, maxReached }

    func buyTheme(_ theme: ThemeDefinition) throws {
        guard !profile.ownedThemes.contains(theme.id) else { throw PurchaseError.alreadyOwned }
        guard profile.coins >= theme.price else { throw PurchaseError.tooExpensive }
        data.profile.coins -= theme.price
        data.profile.ownedThemes.insert(theme.id)
        data.settings.selectedThemeID = theme.id
        checkAchievementsOutsideSession()
        save()
    }

    func selectTheme(_ theme: ThemeDefinition) {
        guard profile.ownedThemes.contains(theme.id) else { return }
        data.settings.selectedThemeID = theme.id
        save()
    }

    func buyFreeze() throws {
        guard profile.streak.freezes < StreakTracker.maxFreezes else { throw PurchaseError.maxReached }
        guard profile.coins >= Self.freezePrice else { throw PurchaseError.tooExpensive }
        data.profile.coins -= Self.freezePrice
        data.profile.streak.freezes += 1
        save()
    }

    // MARK: - Övrigt

    func showToast(_ text: String) {
        toast = text
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard !Task.isCancelled else { return }
            self?.toast = nil
        }
    }

    func resetProgress() {
        let settings = data.settings
        data = AppData()
        data.settings.soundOn = settings.soundOn
        data.settings.animationsOn = settings.animationsOn
        factStats = [:]
        lastSummary = nil
        save()
    }

    var dataFolderURL: URL { store.directory }

    func save() {
        data.facts = factStats.values.sorted { $0.key < $1.key }
        store.save(data)
    }
}
