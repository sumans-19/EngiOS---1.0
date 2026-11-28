# EngiOS

### An Engineering-Focused Linux Operating System

EngiOS is an engineering-focused Linux operating system project designed to provide engineers with a unified environment for development, engineering tools, system monitoring, and productivity.

The project aims to make engineering workflows easier by bringing commonly used tools, system information, and workspace controls together in one desktop interface.

---

## 1. Project Overview

EngiOS combines a Linux-based environment with a custom desktop interface built using Flutter.

Instead of requiring users to navigate multiple applications and system utilities separately, EngiOS aims to provide a central workspace where users can access engineering tools, monitor system activity, and manage their working environment.

### Main Objectives

- Provide a clean and user-friendly engineering desktop environment.
- Organise engineering tools and applications in one place.
- Provide system monitoring and resource information.
- Support different engineering domains and their requirements.
- Provide an integrated terminal for command-line operations.
- Support customisable themes and a consistent user interface.

---

## 2. Technologies Used

| Technology | Purpose |
|---|---|
| Linux / Ubuntu | Operating system environment |
| Flutter | Desktop user interface |
| Dart | Application development |
| Python | Backend scripting and automation |
| Bash | Shell commands and system operations |
| GTK / D-Bus | Linux desktop and system integration |
| Docker | Container-based environments |
| xterm | Terminal emulator interface |
| flutter_pty2 | Pseudo-terminal (PTY) integration |

---

## 3. Application Structure

The Flutter application is organised into different directories to keep the code readable and maintainable.

The main application code is located inside the `dashboard` directory.

```text
EngiOS---1.0/
│
└── dashboard/
    │
    ├── lib/
    │   ├── main.dart
    │   │
    │   ├── models/
    │   │
    │   ├── screens/
    │   │   ├── mode_selection_screen.dart
    │   │   └── cs_dashboard_screen.dart
    │   │
    │   ├── services/
    │   │   ├── system_service.dart
    │   │   └── terminal_session_service.dart
    │   │
    │   ├── theme/
    │   │   └── app_theme.dart
    │   │
    │   └── widgets/
    │       ├── engios_terminal.dart
    │       └── telemetry/
    │
    ├── linux/
    ├── windows/
    ├── pubspec.yaml
    └── pubspec.lock
```

*Note: This is a simplified representation of the important application files and directories.*

---

## 4. User Interface and Design

The EngiOS interface is designed with a modern desktop appearance, using a consistent visual style across its screens.

### 4.1 Welcome and Domain Selection

The initial screen provides the entry point to the application.

It includes:

- Welcome interface.
- Engineering domain selection.
- Theme selection controls.
- Additional interface controls.

The interface is designed to provide a clear starting point before entering the engineering workspace.

### 4.2 Engineering Domain Interfaces

The interface is designed to support different engineering domains.

For example:

- Computer Science-oriented interfaces.
- Mechanical Engineering-oriented interfaces.

The visual elements can reflect the selected engineering domain while maintaining the overall EngiOS design language.

### 4.3 Theme Customisation

A theme system is included to support different visual appearances.

The default theme is **Midnight Cyan**.

The theme system is organised through the application theme implementation, allowing colours and related styling to be managed centrally rather than repeated throughout the application.

---

## 5. Engineering Dashboard

The Computer Science dashboard provides a central workspace for accessing tools and monitoring system activity.

Its main interface includes:

### Dashboard Overview
Displays the main workspace and system-related information.

### Tools and IDEs
Provides access to development applications and engineering tools.

### Docker / Containers
Provides a dedicated area for container-related functionality.

### Terminal Collaboration
Provides a dedicated interface area for terminal-related functionality.

### Engin-LLM Assistant
Provides an interface area for the integrated EngiOS assistant.

### System Monitoring
The dashboard includes telemetry-related components for displaying system information and resource activity.

### Quick Launcher
Provides shortcuts for launching applications such as development tools and the system terminal.

---

## 6. Integrated Terminal

One of the important additions to EngiOS is the integrated terminal.

The terminal is designed to provide access to a real Linux Bash shell directly through the EngiOS interface.

It is not simply a text field that imitates terminal output.

### 6.1 Terminal Interface

A small **TERMINAL** control is placed at the bottom-centre of the welcome screen.

It provides two ways to access the terminal:

**Single-click — Inline Terminal**

- Scrolls smoothly to the dedicated terminal section.
- Displays the terminal within the application.
- Allows the user to scroll back to the welcome screen.

**Double-click — Floating Terminal**

- Opens a separate floating terminal window.
- Provides a resizable terminal interface.
- Allows terminal access without permanently occupying the main dashboard area.

### 6.2 Terminal Technologies

Two packages are used:

| Package | Purpose |
|---|---|
| `xterm: ^4.0.0` | Displays and renders terminal output |
| `flutter_pty2: ^3.0.0` | Creates and manages a real pseudo-terminal session |

The PTY backend connects the Flutter terminal interface to the Linux Bash shell.

### 6.3 Shared Terminal Session

The inline and floating terminal interfaces are intended to use the same underlying Bash session.

This means that both views should share:

- Current working directory.
- Shell variables and environment.
- Command execution state.
- Terminal output.

For example, if a user changes directories in the inline terminal, the floating terminal should reflect that same working directory.

This avoids creating separate shell processes for the two terminal presentations.

### 6.4 Example Commands

The terminal supports normal Bash commands, such as:

```bash
pwd
whoami
ls
cd Documents
mkdir test_folder
```

The terminal implementation should be tested in the Ubuntu Linux environment to verify shell execution, resizing, and shared-session behaviour.

---

## 7. System Integration

EngiOS includes a system service layer responsible for communicating with the underlying operating environment.

The system service is used for application launching and system-related operations.

This separates system operations from the visual interface and helps keep the Flutter screens organised.

---

## 8. Running EngiOS

EngiOS is intended to run in a Linux environment.

For development and testing, Ubuntu can be used inside Oracle VirtualBox.

### Requirements

- Ubuntu Linux
- Flutter SDK
- Dart SDK
- Linux desktop development dependencies
- A C compiler such as GCC or Clang for the PTY dependency

### Step 1: Open the Project

Open a terminal inside Ubuntu and navigate to the project directory.

```bash
cd /path/to/EngiOS---1.0/dashboard
```

### Step 2: Install Dependencies

```bash
flutter pub get
```

### Step 3: Analyse the Project

```bash
flutter analyze
```

### Step 4: Run EngiOS

```bash
flutter run -d linux
```

The application should launch in the Ubuntu desktop environment.

---

## 9. Testing the Integrated Terminal

After launching EngiOS, perform the following checks.

1. Locate the TERMINAL control at the bottom-centre of the welcome screen.
2. Single-click it and check whether the inline terminal appears.
3. Execute basic Bash commands.
4. Double-click the TERMINAL control and check whether the floating terminal opens.
5. Change the working directory in one view.
6. Check whether the other view reflects the same working directory.
7. Resize the floating terminal and verify that its contents remain usable.

These tests help verify that the terminal is connected to a real Bash process and that both presentations share the same session.

---

## 10. Development Status

The following table summarises the work covered in the current development stage.

| Component | Status |
|---|---|
| Flutter desktop application structure | Implemented |
| Welcome and domain selection interface | Implemented |
| Theme system and Midnight Cyan default | Implemented |
| Computer Science dashboard interface | Implemented |
| Dashboard tool launcher | Implemented |
| System telemetry interface | Implemented |
| Integrated terminal UI | Implemented |
| Bash PTY integration | Implemented in code |
| Inline terminal presentation | Implemented in code |
| Floating terminal presentation | Implemented in code |
| Shared terminal session | Intended implementation; runtime verification pending |
| Ubuntu VirtualBox testing | Pending |

*Static analysis has been run successfully with no errors in the latest reported output. Seven informational lint warnings remain. Runtime behaviour still needs to be verified in Ubuntu.*

---

## 11. Future Improvements

Possible future improvements include:

- Expanding support for additional engineering domains.
- Adding more engineering applications and launch configurations.
- Improving system monitoring and resource visualisation.
- Expanding Docker and container management.
- Enhancing terminal features and session management.
- Improving automation and system configuration.
- Further developing the Engin-LLM Assistant.
- Improving application performance and overall user experience.

---

## 12. Conclusion

EngiOS aims to provide a unified engineering-focused Linux desktop environment.

By combining a custom Flutter interface, system integration, engineering tool access, monitoring features, and an integrated Bash terminal, the project seeks to simplify everyday engineering workflows.

The application is being developed incrementally, with an emphasis on usability, modularity, readability, scalability, and extensibility.
