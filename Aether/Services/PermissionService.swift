//
//  PermissionService.swift
//  Aether
//
//  Centralizes the OS permission prompts surfaced during onboarding (Section 3,
//  Step 5) and when a geofence is first attached to a task.
//

import Foundation
import UserNotifications
import CoreLocation

@MainActor
public final class PermissionService: NSObject {
    public static let shared = PermissionService()

    private let locationManager = CLLocationManager()

    private override init() {
        super.init()
        locationManager.delegate = self
    }

    /// Notifications, including the critical-alert option for persistent nagging.
    public func requestNotifications() {
        let options: UNAuthorizationOptions = [.alert, .sound, .badge, .timeSensitive]
        UNUserNotificationCenter.current().requestAuthorization(options: options) { _, _ in }
    }

    /// "Always" authorization is required for background geofence monitoring.
    public func requestLocationAlways() {
        locationManager.requestAlwaysAuthorization()
    }
}

extension PermissionService: CLLocationManagerDelegate {
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Upgrade prompt from "When In Use" to "Always" if needed.
        if manager.authorizationStatus == .authorizedWhenInUse {
            manager.requestAlwaysAuthorization()
        }
    }
}
