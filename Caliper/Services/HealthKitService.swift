import Foundation
import HealthKit

final class HealthKitService {
    static let shared = HealthKitService()
    private let store = HKHealthStore()

    private var bodyMass: HKQuantityType { HKQuantityType(.bodyMass) }
    private var bodyFat: HKQuantityType { HKQuantityType(.bodyFatPercentage) }
    private var activeEnergy: HKQuantityType { HKQuantityType(.activeEnergyBurned) }

    func requestAuth() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let read: Set<HKObjectType> = [bodyMass, bodyFat, activeEnergy, HKObjectType.workoutType()]
        let write: Set<HKSampleType> = [bodyMass]
        try? await store.requestAuthorization(toShare: write, read: read)
    }

    func latestWeightKg() async -> Double? {
        await withCheckedContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let q = HKSampleQuery(sampleType: bodyMass, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                if let s = samples?.first as? HKQuantitySample {
                    cont.resume(returning: s.quantity.doubleValue(for: .gramUnit(with: .kilo)))
                } else { cont.resume(returning: nil) }
            }
            store.execute(q)
        }
    }

    func saveWeight(kg: Double) async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let sample = HKQuantitySample(type: bodyMass,
            quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
            start: Date(), end: Date())
        try? await store.save(sample)
    }

    /// Active energy burned today (kcal) — can be added back to the day's target if desired.
    func activeEnergyToday() async -> Double {
        await withCheckedContinuation { cont in
            let start = Calendar.current.startOfDay(for: Date())
            let pred = HKQuery.predicateForSamples(withStart: start, end: Date())
            let q = HKStatisticsQuery(quantityType: activeEnergy, quantitySamplePredicate: pred, options: .cumulativeSum) { _, stats, _ in
                cont.resume(returning: stats?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0)
            }
            store.execute(q)
        }
    }
}
