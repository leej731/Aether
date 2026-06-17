//
//  AetherModels.swift
//  Aether
//
//  Core application data models.
//  These define the persistent domain layer for the Aether reminder engine:
//  tasks, list categories, location triggers, recurrence loops, and the
//  derived "cognitive load" state that drives the Liquid Glass canvas color.
//
//  Persistence target: SwiftData (iOS 17+). Each @Model is a first-class
//  store-backed entity; value types below (LocationTrigger, IntervalLoop)
//  are Codable structs persisted inline.
//

import Foundation
import SwiftData
import CoreLocation
import SwiftUI

// MARK: - Priority

/// Task severity. `.critical` opts a task into the High-Frequency
/// Notification Loop (Section 4B): re-fire every 120s once overdue.
public enum TaskPriority: Int, Codable, CaseIterable, Sendable {
    case low = 0
    case normal = 1
    case high = 2
    case critical = 3

    public var isCritical: Bool { self == .critical }
}

// MARK: - Geofence direction

/// Directional vector for the Spatial Proximity Trigger (Section 4C).
/// A geofence may fire only on inward crossing (arrival), outward
/// crossing (departure), or both.
public enum GeofenceDirection: String, Codable, CaseIterable, Sendable {
    case arrival       // crossing the threshold inward
    case departure     // crossing the threshold outward
    case both
}

// MARK: - Location trigger (value type, persisted inline)

/// A geographic perimeter attached to a task.
/// Radius is clamped to the spec range of 50m...500m.
public struct LocationTrigger: Codable, Hashable, Sendable {
    public var label: String                 // e.g. "Office", "Home"
    public var latitude: Double
    public var longitude: Double
    public var radius: Double                 // meters, clamped 50...500
    public var direction: GeofenceDirection

    public static let minRadius: Double = 50
    public static let maxRadius: Double = 500

    public init(label: String,
                latitude: Double,
                longitude: Double,
                radius: Double = 150,
                direction: GeofenceDirection = .arrival) {
        self.label = label
        self.latitude = latitude
        self.longitude = longitude
        self.radius = min(max(radius, Self.minRadius), Self.maxRadius)
        self.direction = direction
    }

    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Identifier used to register with CLLocationManager / region monitoring.
    public func regionIdentifier(for taskID: UUID) -> String {
        "aether.geofence.\(taskID.uuidString)"
    }
}

// MARK: - Recurrence

/// Recurring interval extracted by the NLP parser (e.g. "every monday",
/// "daily", "every 2 weeks"). Stored on the task as `interval_loop`.
public struct IntervalLoop: Codable, Hashable, Sendable {
    public enum Unit: String, Codable, Sendable {
        case minute, hour, day, week, month, year
    }
    public var unit: Unit
    public var step: Int          // every `step` units
    public var weekdays: [Int]    // 1=Sun ... 7=Sat (for week-based loops)

    public init(unit: Unit, step: Int = 1, weekdays: [Int] = []) {
        self.unit = unit
        self.step = max(1, step)
        self.weekdays = weekdays
    }

    /// Computes the next fire date strictly after `reference`.
    public func nextDate(after reference: Date,
                         calendar: Calendar = .current) -> Date? {
        var components = DateComponents()
        switch unit {
        case .minute: components.minute = step
        case .hour:   components.hour = step
        case .day:    components.day = step
        case .week:   components.day = 7 * step
        case .month:  components.month = step
        case .year:   components.year = step
        }
        return calendar.date(byAdding: components, to: reference)
    }
}

// MARK: - List Category

/// A primary "life focus" workspace (Work, Health, Design...).
/// Free tier is capped at 3 active categories (Section 5 paywall trigger).
@Model
public final class ListCategory {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var emotionalTintHex: String   // background mesh tint for this focus
    public var sortIndex: Int
    public var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TaskItem.category)
    public var tasks: [TaskItem]

    public init(id: UUID = UUID(),
                title: String,
                emotionalTintHex: String = "#007AFF",
                sortIndex: Int = 0,
                createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.emotionalTintHex = emotionalTintHex
        self.sortIndex = sortIndex
        self.createdAt = createdAt
        self.tasks = []
    }

    /// Active (incomplete) tasks only — feeds the cognitive-load calculation.
    public var activeTasks: [TaskItem] {
        tasks.filter { !$0.isCompleted }
    }
}

// MARK: - Task Item

@Model
public final class TaskItem {
    @Attribute(.unique) public var id: UUID

    /// The clean, human-readable title AFTER NLP tokens are stripped
    /// (Section 4A): e.g. raw "Call mom tomorrow at 4pm" -> "Call mom".
    public var title: String

    /// The original raw string the user typed, retained for re-parsing.
    public var rawInput: String

    public var isCompleted: Bool
    public var completedAt: Date?
    public var createdAt: Date
    public var priorityRaw: Int

    // --- Parsed NLP metadata (Section 4A) ---
    public var dueDate: Date?                 // due_date
    public var triggerLocationData: Data?     // trigger_location (encoded)
    public var intervalLoopData: Data?        // interval_loop (encoded)

    // --- Hierarchy (pinch-to-insert subtasks, Section 2C) ---
    public var depth: Int                     // 0 = top-level, 1 = subtask
    public var orderIndex: Int

    @Relationship public var category: ListCategory?

    public init(id: UUID = UUID(),
                title: String,
                rawInput: String? = nil,
                priority: TaskPriority = .normal,
                dueDate: Date? = nil,
                triggerLocation: LocationTrigger? = nil,
                intervalLoop: IntervalLoop? = nil,
                depth: Int = 0,
                orderIndex: Int = 0,
                createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.rawInput = rawInput ?? title
        self.isCompleted = false
        self.completedAt = nil
        self.createdAt = createdAt
        self.priorityRaw = priority.rawValue
        self.dueDate = dueDate
        self.depth = depth
        self.orderIndex = orderIndex
        self.triggerLocation = triggerLocation
        self.intervalLoop = intervalLoop
    }

    // MARK: Computed accessors for encoded value types

    public var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .normal }
        set { priorityRaw = newValue.rawValue }
    }

    public var triggerLocation: LocationTrigger? {
        get { triggerLocationData.flatMap { try? JSONDecoder().decode(LocationTrigger.self, from: $0) } }
        set { triggerLocationData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }

    public var intervalLoop: IntervalLoop? {
        get { intervalLoopData.flatMap { try? JSONDecoder().decode(IntervalLoop.self, from: $0) } }
        set { intervalLoopData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }

    // MARK: Derived state

    /// True if a due date exists and is in the past while still incomplete.
    public var isOverdue: Bool {
        guard let due = dueDate, !isCompleted else { return false }
        return due < .now
    }

    /// Seconds the task has been overdue (for the Live Activity countdown bar).
    public var overdueInterval: TimeInterval {
        guard let due = dueDate, isOverdue else { return 0 }
        return Date.now.timeIntervalSince(due)
    }
}

// MARK: - Subscription tier

/// Drives paywall gating (Section 5).
public enum SubscriptionTier: String, Codable, Sendable {
    case free
    case absolute   // "Aether Absolute." premium tier

    public var maxCategories: Int { self == .free ? 3 : .max }
    public var allowsGeofencing: Bool { self == .absolute }
    public var allowsPersistentAlerts: Bool { self == .absolute }
}
