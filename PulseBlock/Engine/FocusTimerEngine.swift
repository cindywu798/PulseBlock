import Combine
import Foundation

@MainActor
final class FocusTimerEngine: ObservableObject {
    @Published var selectedMinutes: Int = 25
    @Published var totalSeconds: Int = 25 * 60
    @Published var remainingSeconds: Int = 25 * 60
    @Published var isRunning: Bool = false
    @Published var isPaused: Bool = false
    @Published var isIgnitionMode: Bool = false
    @Published var showIgnitionOffer: Bool = false
    @Published var showSessionCelebration: Bool = false
    @Published var lastCompletedMinutes: Int = 0

    @Published var activeBlockId: UUID? = nil
    @Published var activeTitleEn: String = "Calm Focus Block"
    @Published var activeTitleZh: String = "此刻沉浸专注"
    @Published var activeEnergy: EnergyTag = .spark
    @Published var selectedSoundscape: SoundscapeType = .off

    var onSessionCompleted: ((String, String, Int, EnergyTag, UUID?, Bool) -> Void)?

    private var timerCancellable: AnyCancellable?
    private var accumulatedMinutesInChain: Int = 0

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        let elapsed = Double(totalSeconds - remainingSeconds)
        return min(1.0, max(0.0, elapsed / Double(totalSeconds)))
    }

    var formattedRemaining: String {
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    func activeDisplayTitle(_ lang: AppLanguage) -> String {
        lang == .zhHans ? activeTitleZh : activeTitleEn
    }

    func setDialMinutes(_ minutes: Int) {
        let clamped = max(2, min(90, minutes))
        guard !isRunning && !isPaused else { return }
        selectedMinutes = clamped
        totalSeconds = clamped * 60
        remainingSeconds = clamped * 60
        isIgnitionMode = (clamped == 2)
    }

    func loadBlock(_ block: TimeBlock, autoStart: Bool = false) {
        stopTimerLoop()
        activeBlockId = block.id
        activeTitleEn = block.titleEn
        activeTitleZh = block.titleZh
        activeEnergy = block.energy
        let clamped = max(2, min(90, block.durationMinutes))
        selectedMinutes = clamped
        totalSeconds = clamped * 60
        remainingSeconds = clamped * 60
        isIgnitionMode = false
        isRunning = false
        isPaused = false
        showIgnitionOffer = false
        showSessionCelebration = false
        accumulatedMinutesInChain = 0
        if autoStart {
            startOrResume()
        }
    }

    func startTwoMinuteIgnition(
        titleEn: String? = nil,
        titleZh: String? = nil,
        energy: EnergyTag? = nil,
        blockId: UUID? = nil
    ) {
        stopTimerLoop()
        if let tEn = titleEn, let tZh = titleZh {
            activeTitleEn = tEn
            activeTitleZh = tZh
        }
        if let e = energy {
            activeEnergy = e
        }
        if let bid = blockId {
            activeBlockId = bid
        }
        selectedMinutes = 2
        totalSeconds = 120
        remainingSeconds = 120
        isIgnitionMode = true
        isPaused = false
        showIgnitionOffer = false
        showSessionCelebration = false
        accumulatedMinutesInChain = 0
        SoundManager.shared.playIgnitionStart()
        HapticsManager.shared.impact()
        startOrResume()
    }

    func startOrResume() {
        if remainingSeconds <= 0 {
            remainingSeconds = max(60, selectedMinutes * 60)
            totalSeconds = remainingSeconds
        }
        isRunning = true
        isPaused = false
        showIgnitionOffer = false
        showSessionCelebration = false
        if selectedSoundscape != .off {
            SoundManager.shared.setSoundscape(selectedSoundscape, playing: true)
        }
        HapticsManager.shared.tap()
        SoundManager.shared.playSoftTap()
        startTimerLoop()
    }

    func pause() {
        guard isRunning else { return }
        isRunning = false
        isPaused = true
        stopTimerLoop()
        SoundManager.shared.stopSoundscape()
        HapticsManager.shared.softTap()
    }

    func stopAndReset() {
        stopTimerLoop()
        isRunning = false
        isPaused = false
        isIgnitionMode = false
        showIgnitionOffer = false
        accumulatedMinutesInChain = 0
        totalSeconds = selectedMinutes * 60
        remainingSeconds = selectedMinutes * 60
        SoundManager.shared.stopSoundscape()
        HapticsManager.shared.softTap()
    }

    func finishEarlyAndLog() {
        let elapsedSeconds = max(0, totalSeconds - remainingSeconds)
        let mins = max(1, (elapsedSeconds + 30) / 60) + accumulatedMinutesInChain
        stopTimerLoop()
        isRunning = false
        isPaused = false
        SoundManager.shared.stopSoundscape()
        lastCompletedMinutes = mins
        onSessionCompleted?(activeTitleEn, activeTitleZh, mins, activeEnergy, activeBlockId, isIgnitionMode)
        accumulatedMinutesInChain = 0
        isIgnitionMode = false
        totalSeconds = selectedMinutes * 60
        remainingSeconds = selectedMinutes * 60
        showSessionCelebration = true
    }

    func keepRolling(extraMinutes: Int = 15) {
        accumulatedMinutesInChain += 2
        showIgnitionOffer = false
        isIgnitionMode = false
        selectedMinutes = extraMinutes
        totalSeconds = extraMinutes * 60
        remainingSeconds = extraMinutes * 60
        SoundManager.shared.playIgnitionStart()
        HapticsManager.shared.success()
        startOrResume()
    }

    func celebrateIgnitionAndStop() {
        showIgnitionOffer = false
        let mins = max(2, accumulatedMinutesInChain + 2)
        lastCompletedMinutes = mins
        onSessionCompleted?(activeTitleEn, activeTitleZh, mins, activeEnergy, activeBlockId, true)
        accumulatedMinutesInChain = 0
        isIgnitionMode = false
        isRunning = false
        isPaused = false
        selectedMinutes = 15
        totalSeconds = 15 * 60
        remainingSeconds = 15 * 60
        SoundManager.shared.stopSoundscape()
        showSessionCelebration = true
    }

    func selectSoundscape(_ type: SoundscapeType) {
        selectedSoundscape = type
        HapticsManager.shared.softTap()
        if type == .off {
            SoundManager.shared.stopSoundscape()
        } else {
            SoundManager.shared.setSoundscape(type, playing: true)
        }
    }

    private func startTimerLoop() {
        stopTimerLoop()
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    private func stopTimerLoop() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }

    private func tick() {
        guard isRunning else { return }
        if remainingSeconds > 1 {
            remainingSeconds -= 1
        } else {
            remainingSeconds = 0
            isRunning = false
            isPaused = false
            stopTimerLoop()
            SoundManager.shared.stopSoundscape()
            HapticsManager.shared.success()
            SoundManager.shared.playGentleComplete()

            if isIgnitionMode {
                showIgnitionOffer = true
            } else {
                let totalLogged = max(1, (totalSeconds / 60) + accumulatedMinutesInChain)
                lastCompletedMinutes = totalLogged
                onSessionCompleted?(activeTitleEn, activeTitleZh, totalLogged, activeEnergy, activeBlockId, false)
                accumulatedMinutesInChain = 0
                totalSeconds = selectedMinutes * 60
                remainingSeconds = selectedMinutes * 60
                showSessionCelebration = true
            }
        }
    }
}
