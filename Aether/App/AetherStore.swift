//
//  AetherStore.swift
//  Aether
//
//  Top-level app state coordinator. Bridges the SwiftData persistence layer to
//  the views, wires the cognitive-load engine, and enforces paywall gating
//  (Section 5): the 4th category and the location-trigger toggle are premium.
//

import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
public final class AetherStore {

    public var categories: [ListCategory] = []
    public var selectedCategoryID: UUID?
    public var pendingPaywall: PaywallTrigger?

    public let cognitiveLoad = CognitiveLoadEngine()

    private let context: ModelContext
    private var tier: SubscriptionTier { PurchaseService.shared.tier }

    public init(context: ModelContext) {
        self.context = context
        reload()
    }

    // MARK: - Loading

    public func reload() {
        let descriptor = FetchDescriptor<ListCategory>(
            sortBy: [SortDescriptor(\.sortIndex)]
        )
        categories = (try? context.fetch(descriptor)) ?? []
        if selectedCategoryID == nil { selectedCategoryID = categories.first?.id }
        recomputeLoad()
    }

    public var selectedCategory: ListCategory? {
        categories.first { $0.id == selectedCategoryID }
    }

    // MARK: - Cognitive load

    public func recomputeLoad() {
        let active = categories.flatMap { $0.activeTasks }
        let overdue = active.contains { $0.isOverdue }
        cognitiveLoad.recompute(activeTaskCount: active.count, hasOverdue: overdue)
    }

    // MARK: - Category creation (paywall gate at 4th)

    /// Returns true if the category was created; false if the paywall blocked it.
    @discardableResult
    public func createCategory(title: String, tintHex: String) -> Bool {
        if categories.count >= tier.maxCategories {
            pendingPaywall = .fourthCategory
            return false
        }
        let category = ListCategory(
            title: title,
            emotionalTintHex: tintHex,
            sortIndex: categories.count
        )
        context.insert(category)
        try? context.save()
        reload()
        return true
    }

    // MARK: - Task creation from NLP

    public func addTask(from result: NLPParser.ParseResult, to category: ListCategory) {
        let task = TaskItem(
            title: result.cleanedTitle.isEmpty ? "Untitled" : result.cleanedTitle,
            rawInput: result.cleanedTitle,
            dueDate: result.dueDate,
            intervalLoop: result.intervalLoop,
            orderIndex: category.tasks.count
        )
        // Location label resolution would geocode here; stored as a label fence.
        if let label = result.locationLabel {
            task.triggerLocation = LocationTrigger(label: label, latitude: 0, longitude: 0)
        }
        task.category = category
        context.insert(task)
        try? context.save()

        NotificationService.shared.schedule(task)
        reload()
    }

    // MARK: - Location toggle (premium gate)

    /// Returns true if geofencing was enabled; false if paywall blocked it.
    @discardableResult
    public func enableLocationTrigger(on task: TaskItem) -> Bool {
        guard tier.allowsGeofencing else {
            pendingPaywall = .locationToggle
            return false
        }
        GeofenceService.shared.register(task: task)
        return true
    }

    // MARK: - Task mutations

    public func complete(_ task: TaskItem) {
        task.isCompleted = true
        task.completedAt = .now
        NotificationService.shared.cancel(task.id)
        try? context.save()
        reload()
    }

    public func delete(_ task: TaskItem) {
        NotificationService.shared.cancel(task.id)
        context.delete(task)
        try? context.save()
        reload()
    }

    public func snooze(_ task: TaskItem, by interval: TimeInterval) {
        task.dueDate = (task.dueDate ?? .now).addingTimeInterval(interval)
        NotificationService.shared.schedule(task)
        try? context.save()
        reload()
    }

    public func insertSubtask(in category: ListCategory, at index: Int) {
        let subtask = TaskItem(title: "", depth: 1, orderIndex: index)
        subtask.category = category
        context.insert(subtask)
        try? context.save()
        reload()
    }
}
