//
//  NotificationService.swift
//  Aether
//
//  High-Frequency Notification Loop — "Persistent Nagging" (Section 4B).
//
//  When a Critical task breaches its timestamp milestone, the system does NOT
//  silently minimize. It re-fires an acoustic alert + system vibration every
//  120 seconds until the task is resolved, and drives the Live Activity
//  countdown bar on the Dynamic Island / Always-On Display.
//
//  Implementation strategy:
//    • Schedule the primary alert at `dueDate`.
//    • Schedule a rolling queue of repeat notifications at 120s intervals
//      (UNTimeIntervalNotificationTrigger cannot self-repeat with custom
//      sound past system limits, so we pre-seed a finite horizon and refresh
//      it from the BGTask / Live Activity update each launch).
//    • Start a Live Activity rendering the overdue countdown.
//

import Foundation
import UserNotifications

@MainActor
public final class NotificationService: NSObject {
    public static let shared = NotificationService()

    /// Persistent re-fire cadence for Critical tasks (Section 4B).
    public static let nagInterval: TimeInterval = 120

    /// How many future nags to pre-seed per refresh window.
    private let nagHorizon = 30   // 30 * 120s = 1 hour of coverage

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    // MARK: - Scheduling

    /// Schedule the full alert chain for a task.
    public func schedule(_ task: TaskItem) {
        guard let due = task.dueDate else { return }
        cancel(task.id)

        // Primary milestone alert.
        enqueue(taskID: task.id,
                title: task.title,
                fireDate: due,
                index: 0,
                critical: task.priority.isCritical)

        // High-frequency persistent loop for Critical tasks only.
        if task.priority.isCritical {
            for i in 1...nagHorizon {
                let fire = due.addingTimeInterval(Self.nagInterval * Double(i))
                enqueue(taskID: task.id,
                        title: task.title,
                        fireDate: fire,
                        index: i,
                        critical: true)
            }
            LiveActivityController.shared.start(for: task)
        }
    }

    private func enqueue(taskID: UUID, title: String, fireDate: Date, index: Int, critical: Bool) {
        guard fireDate > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = critical ? "⚠︎ Overdue: \(title)" : title
        content.body = critical
            ? "This task is overdue. It will keep alerting until resolved."
            : "Reminder."
        // Critical alerts bypass silent/Focus where entitled.
        content.interruptionLevel = critical ? .timeSensitive : .active
        content.sound = critical
            ? .defaultCriticalSound(withAudioVolume: 1.0)
            : .default

        let interval = max(1, fireDate.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(
            identifier: "aether.nag.\(taskID.uuidString).\(index)",
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    public func cancel(_ taskID: UUID) {
        let ids = (0...nagHorizon).map { "aether.nag.\(taskID.uuidString).\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        LiveActivityController.shared.end(taskID: taskID)
    }

    /// Re-seed the rolling nag horizon on app launch / background refresh.
    public func refreshAll(_ tasks: [TaskItem]) {
        for task in tasks where task.priority.isCritical && task.isOverdue {
            schedule(task)
        }
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    // Present banners + sound even in foreground for critical nagging.
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
