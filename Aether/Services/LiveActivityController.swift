//
//  LiveActivityController.swift
//  Aether
//
//  Starts/updates/ends the overdue-task Live Activity (Section 4B). The
//  `AetherActivityAttributes` type is shared with the AetherWidgets extension.
//

import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
public final class LiveActivityController {
    public static let shared = LiveActivityController()
    private init() {}

    #if canImport(ActivityKit)
    private var activities: [UUID: Activity<AetherActivityAttributes>] = [:]

    public func start(for task: TaskItem) {
        guard #available(iOS 16.1, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard activities[task.id] == nil else { return }

        let attributes = AetherActivityAttributes(taskID: task.id.uuidString)
        let state = AetherActivityAttributes.ContentState(
            overdueSince: task.dueDate ?? .now,
            taskTitle: task.title
        )
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
            activities[task.id] = activity
        } catch {
            // Activity request can fail if the user disabled Live Activities.
        }
    }

    public func end(taskID: UUID) {
        guard #available(iOS 16.1, *), let activity = activities[taskID] else { return }
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
        activities[taskID] = nil
    }
    #else
    public func start(for task: TaskItem) {}
    public func end(taskID: UUID) {}
    #endif
}
