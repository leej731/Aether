# Aether: iOS Blueprint & Architecture

A production-ready SwiftUI/Metal blueprint for **Aether** — a minimalist, hyper-premium, next-generation iOS reminder app codenamed "Aether."

This repository implements the complete system-level architecture, data models, and physics-driven interface specifications defined in the Aether product requirements document.

## 1. Design Language: "Liquid Glass"
Aether operates on a multi-layered depth paradigm utilizing real-time background blurring and fluid canvas elements.

* **Fluid Mesh Canvas:** The root background (`FluidMeshCanvas.swift`) renders three organic, non-symmetrical vector mesh blobs via a custom Metal shader (`AetherShaders.metal`). The palette and morph frequency are bound to the `CognitiveLoadEngine`, transitioning from calm cerulean/emerald at 0.05Hz to intense amber/crimson at 0.15Hz when tasks are overdue or workload is high.
* **Glass Surface Primitive:** Foreground elements use the `GlassSurface` ViewModifier. This composes a strict 40px `ultraThinMaterial` backdrop blur, an internal fill tint, a 1.5% monochromatic digital film-grain overlay (`filmGrain` shader), and a 1.0px micro-stroke border with a linear opacity gradient.
* **Specular Parallax:** A `MotionManager` feeds normalized gyroscope telemetry to the `specularParallax` shader, shifting border highlights to simulate a physical 3D glass sheet floating 15mm above the canvas.
* **Typography:** Strict SF Pro Display scales. Headers use 24pt Bold (+0.5 tracking), tasks use 16pt Regular (-0.2 tracking), and metadata uses 11pt Medium All-Caps.

## 2. Gestural UX & Physics
The interface is zero-button-first, relying on compound directional touch velocities.

* **Pull-to-Create:** Handled by `PullToCreate.swift`. Simulates elastic string tension $f(x) = \frac{x}{1 + kx}$ ($k=0.005$). At 120px, a crisp 15ms haptic pulse fires (`HapticEngine.swift`), and a new inline NLP capsule materializes.
* **Swipe-to-Action:** Handled by `SwipeActions.swift`. Right-swipes track 1:1, revealing a green fluid wash past 40% width, collapsing the card to 0px on release with a damping ratio of $\zeta = 0.85$. Left-swipes reveal a snooze target at 25%, and past 60%, trigger a GPU-accelerated Verlet particle system (`ShatterEffect.swift`) that shatters the card.
* **Pinch-to-Insert:** Handled by `PinchToInsert.swift`. Expanding a gap between two tasks draws a dashed glass-etched boundary. At 80px, dual-point haptics fire and a subtask is instantiated in the negative space.

## 3. Onboarding: Frictionless Sensory Exploration
`OnboardingFlow.swift` is an interactive script rather than a passive carousel.

1. **Active Surface Synthesis:** Empty dark canvas prompts the user to "Pull the canvas downward to begin."
2. **Interactive Sandbox Target:** Forces the user to execute the Pull-to-Create gesture to progress.
3. **Contextual Intake:** Prompts for a primary life focus (e.g., Work, Health).
4. **System Calibration:** The `EmotionalProfiler` lexically scores the input word on-device to select an emotional tint (e.g., productive = cerulean, vital = emerald), retinting the mesh canvas.
5. **Permission Access:** A glass card scales up (300ms ease-out-back) offering liquid-ripple pill buttons for Notification and Geofencing permissions (`PermissionService.swift`).

## 4. Core Functional Engines

* **Real-Time Inline NLP Parser:** `NLPParser.swift` uses `NSDataDetector` and regex to scan keyboard entry in real-time. Recognized dates, times, recurrence intervals, and explicit locations (e.g., "at Home") are highlighted via `InlineNLPField.swift` with soft glowing capsules beneath the text. On commit, tokens are stripped and mapped to the SwiftData `TaskItem` metadata.
* **High-Frequency Notification Loop:** `NotificationService.swift` handles "Persistent Nagging." Critical overdue tasks bypass silent minimization, re-firing an acoustic alert and system vibration every 120 seconds.
* **Live Activities:** `AetherLiveActivity.swift` renders a micro liquid-glass state bar on the Dynamic Island and Lock Screen, featuring a ticking countdown timer showing exact overdue duration.
* **Spatial Proximity Trigger:** `GeofenceService.swift` wraps `CLLocationManager` to monitor 50m–500m radii perimeters, supporting explicit inward (Arrival) or outward (Departure) directional vectors.

## 5. Monetization: Aether Absolute
The `PaywallModal.swift` preserves the visual identity with an ultra-blurred dark glass overlay occupying the lower 75% of the screen.

* **Trigger:** Attempting to create a 4th list category or toggle a location trigger.
* **CTA Design:** A frosted-glass button running the `iridescentSheen` Metal shader—a cycling metallic thin-film interference animation.
* **Action:** Double-clicking initiates `PurchaseService.swift` (StoreKit 2). Success resolves the modal into a full-screen liquid-ripple clearing animation.

## Repository Structure

* `/Aether/App/`: SwiftData container, `AetherStore` state coordinator, and root routing.
* `/Aether/Models/`: SwiftData `@Model` declarations (`TaskItem`, `ListCategory`) and value types.
* `/Aether/DesignSystem/`: `DesignTokens`, `GlassSurface` modifier, and `/Shaders/` (`AetherShaders.metal`).
* `/Aether/Engines/`: `CognitiveLoadEngine`, `EmotionalProfiler`, and `NLPParser`.
* `/Aether/Gestures/`: Models for pull, swipe, and pinch interactions.
* `/Aether/Services/`: Singletons for `MotionManager`, `HapticEngine`, `NotificationService`, `GeofenceService`, and `PurchaseService`.
* `/Aether/Views/`: Separated into `/Canvas/`, `/Cards/`, `/Onboarding/`, and `/Paywall/`.
* `/AetherWidgets/`: Live Activity widget extension.
