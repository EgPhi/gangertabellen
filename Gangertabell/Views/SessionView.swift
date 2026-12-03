import SwiftUI

struct SessionView: View {
    @Bindable var vm: SessionViewModel
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 22) {
            topBar
            timerBar
            Spacer(minLength: 10)

            if let q = vm.question {
                Text(q.text)
                    .font(.system(size: 88, weight: .bold))
                    .monospacedDigit()
                    .id(q.id)
                    .transition(app.animationsOn ? .push(from: .trailing).combined(with: .opacity) : .identity)
            }

            TextField("", text: $vm.input, prompt: Text("?"))
                .textFieldStyle(.plain)
                .font(.system(size: 48, weight: .semibold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .frame(width: 240)
                .padding(.vertical, 12)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.accent.opacity(0.6), lineWidth: 2)
                )
                .focused($inputFocused)
                .onSubmit {
                    vm.submit()
                    inputFocused = true
                }
                .onChange(of: vm.input) { _, new in
                    let digits = String(new.filter { $0.isASCII && $0.isNumber }.prefix(3))
                    if digits != new { vm.input = digits }
                }

            feedbackView
                .frame(height: 96)

            Spacer(minLength: 10)

            HStack {
                Text("Enter skickar · Esc avbryter")
                    .font(.callout)
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                Button(vm.mode == .training ? "Avsluta" : "Avbryt") { app.abortActiveSession() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(32)
        .animation(app.animationsOn ? .spring(response: 0.3, dampingFraction: 0.75) : nil, value: vm.question?.id)
        .animation(app.animationsOn ? .spring(response: 0.3, dampingFraction: 0.6) : nil, value: vm.feedback?.id)
        .onAppear { inputFocused = true }
        .onExitCommand { app.abortActiveSession() }
    }

    // MARK: - Delar

    private var topBar: some View {
        HStack(alignment: .firstTextBaseline, spacing: 20) {
            Label(vm.mode.title, systemImage: vm.mode.systemImage)
                .font(.title3.weight(.bold))
            Spacer()
            stat("Rätt", "\(vm.correct)/\(vm.answered)")
            stat("Combo", vm.combo >= 5 ? "\(vm.combo) · x\(vm.multiplier)" : "\(vm.combo)")
                .foregroundStyle(vm.combo >= 5 ? theme.accent : theme.text)
            stat("XP", "\(vm.xp)")
            if vm.mode == .survival {
                HStack(spacing: 4) {
                    ForEach(0..<SessionViewModel.startLives, id: \.self) { i in
                        Image(systemName: i < vm.lives ? "heart.fill" : "heart")
                            .foregroundStyle(theme.wrong)
                    }
                }
                .font(.title3)
            }
            if vm.mode == .daily {
                stat("Fråga", "\(min(vm.dailyIndex + 1, vm.dailyQuestions.count))/\(vm.dailyQuestions.count)")
            }
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(theme.secondaryText)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
    }

    @ViewBuilder
    private var timerBar: some View {
        switch vm.mode {
        case .sprint:
            timer(value: vm.timeRemaining, total: SessionViewModel.sprintDuration,
                  label: String(format: "%d s kvar", Int(vm.timeRemaining.rounded(.up))))
        case .survival:
            timer(value: vm.timeRemaining, total: vm.questionTimeLimit,
                  label: String(format: "%.1f s per fråga", vm.questionTimeLimit).replacingOccurrences(of: ".", with: ","))
        case .daily:
            ProgressView(value: Double(vm.dailyIndex), total: Double(max(1, vm.dailyQuestions.count)))
        case .training:
            EmptyView()
        }
    }

    private func timer(value: Double, total: Double, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ProgressView(value: max(0, min(value, total)), total: max(total, 0.01))
                .tint(value / max(total, 0.01) < 0.25 ? theme.wrong : theme.accent)
            Text(label).font(.caption).monospacedDigit().foregroundStyle(theme.secondaryText)
        }
    }

    @ViewBuilder
    private var feedbackView: some View {
        if let f = vm.feedback {
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: f.correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(f.correct ? theme.correct : theme.wrong)
                    if f.correct {
                        Text("\(f.questionText) = \(f.correctAnswer)")
                        Text("+\(f.xp) XP\(f.multiplier > 1 ? " (x\(f.multiplier))" : "")")
                            .foregroundStyle(theme.accent)
                    } else {
                        Text("\(f.questionText) = \(f.correctAnswer)")
                        if let given = f.given {
                            Text("(du svarade \(given))").foregroundStyle(theme.secondaryText)
                        }
                    }
                }
                .font(.title3.weight(.semibold))
                .monospacedDigit()

                Text(f.comment)
                    .font(.body)
                    .foregroundStyle(theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 560)
            }
            .id(f.id)
            .transition(app.animationsOn ? .scale(scale: 0.9).combined(with: .opacity) : .identity)
        } else {
            Text(vm.startComment)
                .font(.title3)
                .foregroundStyle(theme.secondaryText)
                .multilineTextAlignment(.center)
        }
    }
}
