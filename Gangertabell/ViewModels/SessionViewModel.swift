import Foundation
import Observation

struct AnswerFeedback: Identifiable, Equatable {
    let id = UUID()
    let correct: Bool
    let questionText: String
    let correctAnswer: Int
    /// nil = tiden tog slut.
    let given: String?
    let comment: String
    let xp: Int
    let multiplier: Int
}

/// Styr ett pass: frågor, inmatning, klockor, liv och combo.
@Observable
@MainActor
final class SessionViewModel: Identifiable {
    static let sprintDuration: Double = 60
    static let survivalStart: Double = 8
    static let survivalMin: Double = 2.5
    static let survivalStep: Double = 0.25
    static let startLives = 3
    static let fastThresholdMs = 1500

    let id = UUID()
    let mode: GameMode
    let tables: Set<Int>
    let dailyQuestions: [Question]
    /// Visas innan första svaret.
    let startComment: String

    private(set) var question: Question?
    var input = ""
    private(set) var feedback: AnswerFeedback?
    private(set) var answered = 0
    private(set) var correct = 0
    private(set) var combo = 0
    private(set) var bestCombo = 0
    private(set) var xp = 0
    private(set) var lives = SessionViewModel.startLives
    /// Sprint: kvar av passet. Överlevnad: kvar av aktuell fråga.
    private(set) var timeRemaining: Double = 0
    private(set) var questionTimeLimit: Double = SessionViewModel.survivalStart
    private(set) var dailyIndex = 0
    private(set) var isFinished = false

    var multiplier: Int { ScoreCalculator.multiplier(forCombo: combo) }

    @ObservationIgnored private unowned let app: AppState
    @ObservationIgnored private let generator: QuestionGenerator
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var recent: [FactKey] = []
    @ObservationIgnored private var questionShownAt = Date()
    @ObservationIgnored private var startedAt = Date()
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var totalTimeMs = 0
    @ObservationIgnored private var fastAnswers = 0
    @ObservationIgnored private var correctFacts = Set<FactKey>()
    @ObservationIgnored private var wrongFacts = Set<FactKey>()
    @ObservationIgnored private var fastestMs: Int?
    @ObservationIgnored private var answerLog: [Bool] = []

    init(mode: GameMode, app: AppState, tables: Set<Int>) {
        self.mode = mode
        self.app = app
        let generator = QuestionGenerator(tables: tables, scheduler: app.scheduler)
        self.generator = generator
        self.tables = generator.tables
        self.dailyQuestions = mode == .daily ? QuestionGenerator.dailyQuestions(for: Date()) : []
        self.startComment = app.comments.random(.sessionStart)
        switch mode {
        case .sprint: timeRemaining = Self.sprintDuration
        case .survival: timeRemaining = Self.survivalStart
        default: break
        }
    }

    func start() {
        startedAt = Date()
        nextQuestion()
        guard mode == .sprint || mode == .survival else { return }
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard let self, !self.isFinished else { return }
                self.tick()
            }
        }
    }

    func submit() {
        guard !isFinished, let q = question else { return }
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        guard let value = Int(trimmed) else { return }
        let ms = max(0, Int(Date().timeIntervalSince(questionShownAt) * 1000))
        register(q, isCorrect: value == q.answer, given: trimmed, timeMs: ms)
    }

    /// Esc. Träning har inget slut, så där räknas avbrott som ett slutfört pass.
    func abort() {
        finish(completed: mode == .training)
    }

    // MARK: - Intern logik

    private func tick() {
        switch mode {
        case .sprint:
            timeRemaining = max(0, Self.sprintDuration - Date().timeIntervalSince(startedAt))
            if timeRemaining <= 0 { finish(completed: true) }
        case .survival:
            timeRemaining = max(0, questionTimeLimit - Date().timeIntervalSince(questionShownAt))
            if timeRemaining <= 0, let q = question {
                register(q, isCorrect: false, given: nil, timeMs: Int(questionTimeLimit * 1000))
            }
        default:
            break
        }
    }

    private func register(_ q: Question, isCorrect: Bool, given: String?, timeMs: Int) {
        answered += 1
        totalTimeMs += timeMs
        answerLog.append(isCorrect)
        if isCorrect { fastestMs = min(fastestMs ?? .max, timeMs) }
        app.recordAnswer(fact: q.fact, correct: isCorrect, timeMs: timeMs)

        var gained = 0
        let comment: String
        if isCorrect {
            correct += 1
            combo += 1
            bestCombo = max(bestCombo, combo)
            if timeMs < Self.fastThresholdMs { fastAnswers += 1 }
            correctFacts.insert(q.fact)
            gained = ScoreCalculator.xp(correct: true, timeMs: timeMs, combo: combo)
            xp += gained
            if ScoreCalculator.isComboMilestone(combo) {
                comment = app.comments.random(.combo, multiplier: multiplier)
                app.sound.play(.combo)
            } else {
                comment = app.comments.random(.correct)
                app.sound.play(.correct)
            }
            if mode == .survival {
                questionTimeLimit = max(Self.survivalMin, questionTimeLimit - Self.survivalStep)
            }
        } else {
            combo = 0
            wrongFacts.insert(q.fact)
            comment = given == nil ? "Tiden tog slut. Dirigenten har redan slagit av." : app.comments.random(.wrong)
            app.sound.play(.wrong)
            if mode == .survival { lives -= 1 }
        }

        feedback = AnswerFeedback(
            correct: isCorrect, questionText: q.text, correctAnswer: q.answer,
            given: given, comment: comment, xp: gained, multiplier: multiplier
        )
        input = ""

        // Alve svävar förbi ibland. Påverkar inte spelet.
        if Int.random(in: 0..<AppState.alveRandomOdds) == 0 {
            app.showAlve(app.comments.alve(.random, table: Bool.random() ? q.a : q.b))
        }

        if mode == .survival && lives <= 0 {
            finish(completed: true)
            return
        }
        if mode == .daily {
            dailyIndex += 1
            if dailyIndex >= dailyQuestions.count {
                finish(completed: true)
                return
            }
        }
        nextQuestion()
    }

    private func nextQuestion() {
        if mode == .daily {
            question = dailyQuestions[dailyIndex]
        } else {
            let q = generator.next(stats: app.factStats, avoiding: recent, now: Date(), using: &rng)
            question = q
            recent.append(q.fact)
            if recent.count > 3 { recent.removeFirst() }
        }
        questionShownAt = Date()
        if mode == .survival { timeRemaining = questionTimeLimit }
    }

    /// Tabeller där alla 13 kombinationer besvarats rätt och ingen fel under passet.
    private func perfectTables() -> Set<Int> {
        Set(Tables.all.filter { t in
            let facts = Tables.all.map { FactKey(t, $0) }
            return facts.allSatisfy { correctFacts.contains($0) } && !facts.contains { wrongFacts.contains($0) }
        })
    }

    private func finish(completed: Bool) {
        guard !isFinished else { return }
        isFinished = true
        timerTask?.cancel()
        timerTask = nil
        app.completeSession(SessionResult(
            mode: mode, answered: answered, correct: correct, bestCombo: bestCombo,
            xp: xp, totalTimeMs: totalTimeMs, completed: completed,
            perfectTables: perfectTables(), fastAnswers: fastAnswers,
            fastestMs: fastestMs, answers: answerLog
        ))
    }
}
