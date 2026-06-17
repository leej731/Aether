//
//  AetherLiveActivity.swift
//  AetherWidgets (Widget Extension)
//
//  iOS Live Activity for the persistent overdue task (Section 4B). Renders a
//  micro liquid-glass state bar on the Dynamic Island / Always-On Display with
//  a ticking countdown showing exactly how long the task has been overdue.
//
//  This file lives in the Widget Extension target. The shared
//  `AetherActivityAttributes` type is compiled into both the app and the
//  extension.
//

import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Shared attributes (app + extension)

public struct AetherActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Absolute time the task became overdue; the UI computes the live delta.
        public var overdueSince: Date
        public var taskTitle: String
        public init(overdueSince: Date, taskTitle: String) {
            self.overdueSince = overdueSince
            self.taskTitle = taskTitle
        }
    }

    public var taskID: String
    public init(taskID: String) { self.taskID = taskID }
}

// MARK: - Live Activity widget

@available(iOS 16.1, *)
public struct AetherLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: AetherActivityAttributes.self) { context in
            // Lock-screen / banner presentation — micro liquid-glass bar.
            HStack(spacing: 12) {
                Circle().fill(Color(red: 1, green: 0.23, blue: 0.19)) // #FF3B30
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.taskTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                    Text("Overdue \(timerText(since: context.state.overdueSince))")
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(context.state.overdueSince, style: .timer)
                    .font(.system(size: 16, weight: .bold))
                    .monospacedDigit()
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .activityBackgroundTint(.black.opacity(0.4))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.taskTitle).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Overdue for \(timerText(since: context.state.overdueSince))")
                        .font(.caption).monospacedDigit()
                }
            } compactLeading: {
                Image(systemName: "clock.badge.exclamationmark")
            } compactTrailing: {
                Text(context.state.overdueSince, style: .timer)
                    .monospacedDigit()
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
            }
        }
    }

    private func timerText(since: Date) -> String {
        let interval = Int(Date.now.timeIntervalSince(since))
        let m = interval / 60, s = interval % 60
        return String(format: "%02d:%02d", m, s)
    }
}
