import SwiftUI
import SwiftData

@main
struct PetBreathCareApp: App {
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var notificationManager = NotificationManager.shared

    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Pet.self,
            BreathingRecord.self,
            Medication.self,
            MedicationLog.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            AppLogger.data.error("Failed to create persistent ModelContainer: \(error.localizedDescription)")
            // 起動不能を防ぐためインメモリでフォールバック
            let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [fallbackConfig])
            } catch {
                fatalError("Could not initialize fallback ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storeManager)
                .environmentObject(notificationManager)
                .task {
                    await storeManager.bootstrap()
                    await notificationManager.refreshAuthorizationStatus()
                    await AdManager.shared.startIfNeeded(isPro: storeManager.isPro)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
