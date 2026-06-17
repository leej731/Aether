//
//  GeofenceService.swift
//  Aether
//
//  Spatial Proximity Trigger System (Section 4C). Wraps CoreLocation region
//  monitoring to fire task reminders on geofence crossing. Each fence supports
//  a dynamic radius (50m–500m) and a directional vector: Arrival (inward),
//  Departure (outward), or both.
//

import Foundation
import CoreLocation

@MainActor
public final class GeofenceService: NSObject {
    public static let shared = GeofenceService()

    private let manager = CLLocationManager()

    /// Maps a region identifier to the task + configured direction.
    private var registry: [String: (taskID: UUID, direction: GeofenceDirection, title: String)] = [:]

    public var onTrigger: ((UUID) -> Void)?

    private override init() {
        super.init()
        manager.delegate = self
        manager.allowsBackgroundLocationUpdates = true
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    // MARK: - Registration

    /// Register a geofence for a task. iOS caps monitored regions at 20, so the
    /// caller should prioritize the nearest active fences.
    public func register(task: TaskItem) {
        guard let trigger = task.triggerLocation else { return }
        let identifier = trigger.regionIdentifier(for: task.id)

        let region = CLCircularRegion(
            center: trigger.coordinate,
            radius: min(max(trigger.radius, LocationTrigger.minRadius), LocationTrigger.maxRadius),
            identifier: identifier
        )
        // Direction is enforced in the delegate; enable both notifications here.
        region.notifyOnEntry = trigger.direction != .departure
        region.notifyOnExit  = trigger.direction != .arrival

        registry[identifier] = (task.id, trigger.direction, task.title)
        manager.startMonitoring(for: region)
    }

    public func unregister(task: TaskItem) {
        guard let trigger = task.triggerLocation else { return }
        let identifier = trigger.regionIdentifier(for: task.id)
        registry[identifier] = nil
        for region in manager.monitoredRegions where region.identifier == identifier {
            manager.stopMonitoring(for: region)
        }
    }

    private func fire(identifier: String, crossing direction: GeofenceDirection) {
        guard let entry = registry[identifier] else { return }
        // Directional vector enforcement.
        let matches = entry.direction == .both || entry.direction == direction
        guard matches else { return }
        onTrigger?(entry.taskID)
    }
}

extension GeofenceService: CLLocationManagerDelegate {
    public func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        fire(identifier: region.identifier, crossing: .arrival)
    }
    public func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        fire(identifier: region.identifier, crossing: .departure)
    }
}
