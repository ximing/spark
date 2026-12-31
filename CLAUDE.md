# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Spark is a macOS native application built with SwiftUI that provides real-time English translation assistance. It monitors user input across system applications and displays English translations in a floating window, helping users learn English in their daily workflow without disrupting their work.

**Key Product Goals:**
- Monitor global Chinese text input across macOS applications
- Provide real-time English translations via AI models
- Display translations in a non-intrusive floating window
- Allow users to configure and switch between different AI models
- Respect user privacy with local-only history (disabled by default)

## Development Commands

### Building and Running
```bash
# Open the project in Xcode
open spark.xcodeproj

# Build from command line
xcodebuild -scheme spark -configuration Debug build

# Build for release
xcodebuild -scheme spark -configuration Release build

# Clean build
xcodebuild -scheme spark clean
```

### Testing
```bash
# Run all tests
xcodebuild test -scheme spark

# Run a specific test file
xcodebuild test -scheme spark -only-testing:sparkTests/sparkTests
```

The project uses Swift's modern Testing framework (`import Testing`). Tests are located in:
- `sparkTests/` - Unit tests

## Project Architecture

### Technology Stack
- **Platform:** macOS 15.0+
- **Language:** Swift 5.0
- **UI Framework:** SwiftUI with SwiftUI Previews enabled
- **Testing:** Swift Testing framework (`import Testing`)
- **Build System:** Xcode 16.0 project

### Core Components (Implemented)

The application uses a dependency injection pattern via `AppEnvironment`. Key components:

1. **Input Monitoring** - Uses global keyboard shortcuts (double-tap Control by default)
   - `KeyboardShortcutService` protocol for shortcut handling
   - `GlobalKeyboardShortcutService` - real implementation using Carbon events
   - Input text via `InputFieldReaderService` - uses clipboard-based approach (Cmd+A, Cmd+C)

2. **Translation Service**
   - `AITranslationService` - integrates with configurable AI models via OpenAI-compatible API
   - Supports custom API endpoints (model name, API key, base URL)
   - `TranslationService` protocol for abstraction

3. **UI Components**
   - Main app window with translation results display
   - Floating window for translation output (non-intrusive)
   - Settings window via `ModelSettingsView`
   - Permission onboarding via `PermissionOnboardingView`

4. **Data Persistence**
   - `ModelConfigService` / `PersistentModelConfigService` - model configurations
   - `HistoryService` / `PersistentHistoryService` - translation history (off by default)
   - API keys stored in macOS Keychain (via `modelConfigService.getAPIKey`)

5. **Permission Management**
   - `PermissionService` / `AccessibilityPermissionService` - handles macOS Accessibility permissions
   - First-launch permission guidance flow

### State Management

- `AppState` - central `@MainActor` state container, manages:
  - Permission state
  - Monitoring state (keyboard shortcut listener)
  - Translation results and latency tracking
  - Model configurations and active model
  - History items
  - Runtime errors

- `AppEnvironment` - dependency injection container, wires all services together

### Logging

Uses `os.Logger` with subsystems:
- `Logger.appState` - application lifecycle
- `Logger.input` - keyboard input events
- `Logger.translation` - translation operations

### File Structure
```
spark/
├── Core/
│   ├── AppState.swift       # Central state management
│   ├── AppEnvironment.swift # Dependency injection
│   ├── Logging.swift        # Logger configuration
│   └── FloatingWindowManager.swift
├── Models/
│   ├── ModelConfig.swift
│   ├── TranslationResult.swift
│   ├── HistoryItem.swift
│   ├── PermissionState.swift
│   └── KeyboardShortcut.swift
├── Services/
│   ├── TranslationService.swift (protocol)
│   ├── AITranslationService.swift (implementation)
│   ├── ModelConfigService.swift (protocol)
│   ├── PersistentModelConfigService.swift
│   ├── KeyboardShortcutService.swift (protocol)
│   ├── GlobalKeyboardShortcutService.swift
│   ├── PermissionService.swift (protocol)
│   ├── AccessibilityPermissionService.swift
│   ├── HistoryService.swift (protocol)
│   ├── PersistentHistoryService.swift
│   └── ClipboardBasedInputFieldReaderService.swift
├── Views/
│   ├── ContentView.swift
│   ├── FloatingTranslationWindow.swift
│   ├── ModelSettingsView.swift
│   ├── PermissionOnboardingView.swift
│   └── KeyboardShortcutRecorder.swift
└── sparkApp.swift           # App entry point with AppDelegate
```

### Entitlements

The app uses App Sandbox with:
- Network client (for AI API calls)
- Read-only access to user-selected files

## Key Requirements from PRD

The product requirements are detailed in `docs/requires/01.md`. Key functional requirements:

- **FR-001 to FR-012**: Core features including permission handling, keyboard shortcuts, text reading, async translation, floating window display, copy functionality, model configuration, and optional local history
- **Performance**: Target median latency <= 1.8s from trigger to translation display
- **Privacy**: No history by default, password fields ignored, minimal data sent to AI models

## Security Requirements

- API keys MUST be stored in macOS Keychain, never in UserDefaults or plain files
- Password field inputs MUST be filtered and ignored
- History recording is OFF by default
- All history is local-only (no cloud sync in V1)

## Code Style

- Use SwiftUI for all UI components
- Leverage Swift Concurrency (async/await) for asynchronous operations
- Use Swift's modern Testing framework for tests (not XCTest)
- Follow Apple's SwiftUI naming conventions
- Use `#Preview` macro for SwiftUI previews
- Use `os.Logger` for structured logging

## Product Bundle

- **Bundle Identifier:** com.aimo.spark
- **Product Name:** spark
- **Version:** 1.0 (MARKETING_VERSION)
- **Build:** 1 (CURRENT_PROJECT_VERSION)
