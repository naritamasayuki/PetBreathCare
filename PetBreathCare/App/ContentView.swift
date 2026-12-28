import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Pet.sortOrder) private var pets: [Pet]
    @AppStorage("selectedPetID") private var selectedPetIDString: String = ""
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    @State private var selectedTab: Int = 0
    @State private var showPaywall: Bool = false

    private var selectedPet: Pet? {
        if let id = UUID(uuidString: selectedPetIDString),
           let matched = pets.first(where: { $0.id == id }) {
            return matched
        }
        return pets.first
    }

    var body: some View {
        Group {
            if !hasCompletedOnboarding || pets.isEmpty {
                OnboardingView { newPet in
                    selectedPetIDString = newPet.id.uuidString
                    hasCompletedOnboarding = true
                }
            } else {
                TabView(selection: $selectedTab) {
                    TodayView(
                        pets: pets,
                        selectedPet: selectedPet,
                        onSelectPet: { pet in
                            selectedPetIDString = pet.id.uuidString
                        },
                        onStartMeasure: {
                            selectedTab = 1
                        },
                        onShowPaywall: {
                            showPaywall = true
                        }
                    )
                    .tabItem {
                        Label(String(localized: "tab.today", defaultValue: "ホーム"), systemImage: "heart.text.square.fill")
                    }
                    .tag(0)

                    MeasureView(
                        pet: selectedPet,
                        onSaved: {
                            selectedTab = 2
                        }
                    )
                    .tabItem {
                        Label(String(localized: "tab.measure", defaultValue: "計測"), systemImage: "lungs.fill")
                    }
                    .tag(1)

                    HistoryView(
                        pet: selectedPet,
                        onShowPaywall: {
                            showPaywall = true
                        }
                    )
                    .tabItem {
                        Label(String(localized: "tab.history", defaultValue: "履歴"), systemImage: "chart.xyaxis.line")
                    }
                    .tag(2)

                    SettingsView(
                        pets: pets,
                        selectedPet: selectedPet,
                        onSelectPet: { pet in
                            selectedPetIDString = pet.id.uuidString
                        },
                        onShowPaywall: {
                            showPaywall = true
                        }
                    )
                    .tabItem {
                        Label(String(localized: "tab.settings", defaultValue: "設定"), systemImage: "gearshape.fill")
                    }
                    .tag(3)
                }
                .sheet(isPresented: $showPaywall) {
                    PaywallView()
                }
            }
        }
        .onChange(of: pets.count) { _, _ in
            if selectedPet == nil, let first = pets.first {
                selectedPetIDString = first.id.uuidString
            }
        }
    }
}
