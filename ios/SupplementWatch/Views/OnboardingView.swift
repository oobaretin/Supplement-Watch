import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var path = NavigationPath()
    @State private var revealedStep = 0
    @State private var showLegalSheet = false

    private let steps = [
        "Add what you take",
        "We scan recent FDA data",
        "Review anything that might relate — then confirm with FDA",
    ]

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                Spacer()
                Text("Supplement Watch")
                    .font(Theme.screenTitle)
                Text("Save the supplements on your shelf. We check recent FDA enforcement listings for possible mentions of your brands and products.")
                    .font(Theme.bodySecondary)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: Theme.spaceM) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, text in
                        onboardingStep(index + 1, text)
                            .opacity(revealedStep >= index ? 1 : 0.2)
                            .offset(y: revealedStep >= index ? 0 : 8)
                            .animation(
                                Motion.adaptive(Motion.springSoft.delay(Double(index) * Motion.staggerStep), reduceMotion: reduceMotion),
                                value: revealedStep
                            )
                    }
                }
                .padding(.top, Theme.spaceS)

                Button("How we use FDA data") {
                    showLegalSheet = true
                }
                .font(Theme.caption.weight(.semibold))

                Spacer()

                Button("Add my first supplement") {
                    path.append(HomeRoute.add(completeOnboarding: true))
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .accessibilityLabel("Add my first supplement")

                Button("Skip for now") {
                    appModel.completeOnboarding()
                }
                .font(Theme.caption)
                .frame(maxWidth: .infinity, minHeight: Theme.minTouchTarget)
                .accessibilityLabel("Skip onboarding")
            }
            .padding(Theme.screenPadding)
            .navigationDestination(for: HomeRoute.self) { route in
                if case .add(let complete) = route {
                    AddSupplementView(completeOnboardingOnSave: complete)
                }
            }
            .task { await revealSteps() }
            .sheet(isPresented: $showLegalSheet) {
                NavigationStack {
                    ScrollView {
                        DisclaimerBanner()
                            .padding(Theme.screenPadding)
                    }
                    .navigationTitle("FDA data & disclaimers")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showLegalSheet = false }
                        }
                    }
                }
            }
        }
    }

    private func revealSteps() async {
        guard !reduceMotion else {
            revealedStep = steps.count
            return
        }
        for index in 0..<steps.count {
            try? await Task.sleep(nanoseconds: UInt64(Motion.staggerStep * 1_000_000_000))
            revealedStep = index
        }
        revealedStep = steps.count
    }

    private func onboardingStep(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Theme.spaceM) {
            Text("\(number)")
                .font(Theme.caption.weight(.bold))
                .frame(width: 24, height: 24)
                .background(Theme.subtleFill)
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(text)
                .font(Theme.bodySecondary)
        }
        .accessibilityElement(children: .combine)
    }
}