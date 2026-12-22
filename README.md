# EngiOS

### An Engineering-Focused Linux Operating System

EngiOS is a Linux-based operating system project for engineers. It brings development tools, system monitoring and a built-in terminal together in one desktop, set up around the engineering domain you choose.

The project is under active development. The Computer Science desktop runs today. Some features are still placeholders, and [Development Status](#10-development-status) lists which ones.

---

## 1. Project Overview

Setting up an engineering machine usually means finding, installing and configuring each tool separately. EngiOS aims to do this by domain: you pick your field, and the system gives you a workspace prepared for it.

### Main Objectives

- Provide a clean, easy-to-use desktop for engineers.
- Keep engineering tools and applications in one place.
- Show live system information, such as CPU, memory and disk usage.
- Support several engineering domains, each with its own workspace.
- Include a real terminal inside the desktop.
- Offer an assistant that works offline (Engin-LLM).

---

## 2. Technologies Used

| Technology | Purpose |
|---|---|
| Linux | Target operating system |
| Flutter and Dart | Desktop interface |
| Python | Domain setup script (`spawn_role.py`) |
| Bash / PowerShell | Shell used by the built-in terminal (Linux / Windows) |
| Docker | Containers |
| `provider` | State management |
| `xterm` | Terminal display |
| `flutter_pty2` | Connects the terminal to a real shell |
| Victor Mono | Interface font, bundled with the app |

---

## 3. Project Structure

```text
EngiOS---1.0/
├── dashboard/                  Flutter desktop application
│   ├── assets/fonts/           Victor Mono font
│   ├── lib/
│   │   ├── main.dart           App entry point and routes
│   │   ├── desktop/            Parts of the CS desktop
│   │   │   ├── apps.dart                 App list and icons
│   │   │   ├── desktop_theme.dart        Colours for each theme
│   │   │   ├── dock.dart                 App dock
│   │   │   ├── engios_icons.dart         Custom icons
│   │   │   ├── hero.dart                 Greeting, search bar and Get started cards
│   │   │   ├── launcher.dart             Search launcher
│   │   │   ├── notification_center.dart  Notification list
│   │   │   ├── system_monitor.dart       System Monitor window
│   │   │   ├── system_panel.dart         System panel
│   │   │   ├── toasts.dart               Pop-up notifications
│   │   │   ├── top_bar.dart              Top bar
│   │   │   ├── wallpaper.dart            Aurora and Stardust wallpapers
│   │   │   └── windows.dart              App windows
│   │   ├── models/             System data models
│   │   ├── screens/
│   │   │   ├── mode_selection_screen.dart   Welcome screen
│   │   │   └── cs_dashboard_screen.dart     Computer Science desktop
│   │   ├── services/
│   │   │   ├── system_service.dart             System readings, Docker status, app launching
│   │   │   └── terminal_session_service.dart   Shell session
│   │   ├── theme/              App themes
│   │   └── widgets/            Terminal and telemetry widgets
│   ├── linux/                  Linux build files
│   ├── windows/                Windows build files
│   ├── test/
│   └── pubspec.yaml
├── iso-profile/                Package list for the future EngiOS image
└── scripts/roles/
    └── spawn_role.py           Domain setup script
```

---

## 4. Welcome Screen

The welcome screen is where you choose an engineering domain and start it.

| Domain | Focus | Workspace |
|---|---|---|
| **CS** | Computer Science | Available |
| **IoT** | Electronics / IoT | Coming soon |
| **MECH** | Mechanical / CAD | Coming soon |

To start a domain, click it (or press **1**, **2** or **3**), then click **Enter to boot** or press **Enter**. Click the selected domain again to go back to the welcome view.

The screen also has uptime, host and Docker status at the top, and the theme picker, **Terminal** and **Exam Sandbox** along the bottom.

### Themes

EngiOS has four themes. Your choice applies to both the welcome screen and the CS desktop.

- **Azure Noir** (default): blue and indigo, dark
- **Verdant**: green, dark
- **Solstice**: gold and bronze, dark
- **Phantom Graphite**: graphite, light

---

## 5. Computer Science Desktop

Booting the CS domain opens a full desktop rather than a single dashboard page.

- **Top bar:** live CPU and memory, Docker and Engin-LLM status, clock, notifications and exam lock. Click the domain name to go back to the welcome screen.
- **Get started cards:** open a project, open the terminal, start Docker or ask Engin-LLM.
- **Dock:** VS Code, Terminal, Containers, Git, Engin-LLM, Browser and All apps.
- **Search launcher:** press **Space** on the desktop to find and open an app.
- **Windows:** Terminal, Containers, Git, Engin-LLM and System Monitor open inside EngiOS. Drag them by the title bar.
- **System panel:** click the CPU and memory readout to see usage, switch Docker on or off, check Node, Python and GCC versions, and change the theme or wallpaper.
- **System Monitor:** CPU, memory and disk usage, with a live process list you can sort.
- **Notifications:** pop-ups appear at the top right, and the bell keeps the full list.

Memory and disk bars turn amber at 80% and red at 90%.

VS Code, Browser (Firefox) and Postman are separate programs, so they need to be installed on your system.

---

## 6. Built-in Terminal

The terminal runs a real shell: **Bash** on Linux and **PowerShell** on Windows.

| Where | How to open it |
|---|---|
| Welcome screen, on the page | Click **Terminal** |
| Welcome screen, in its own window | Double-click **Terminal**, or use the pop-out button on the terminal |
| CS desktop | Click **Terminal** in the dock, or the **Open Terminal** card |

On the welcome screen, both views share one session, so the folder, variables and output carry over between them. The CS desktop starts its own session, which ends when you close the window.

---

## 7. System Integration

System readings come from the computer EngiOS is running on.

| Feature | Linux | Windows |
|---|---|---|
| CPU, memory and disk | `/proc` and `df` | PowerShell |
| Process list | `ps` | `tasklist` (no CPU % per process) |
| Docker status | `docker info` | `docker info` |
| Docker on/off switch | `systemctl` | Not supported |

If the CPU, memory and disk readings are unavailable, the app shows sample numbers instead.

When you boot a domain, the app runs `scripts/roles/spawn_role.py`. For now the script only prints the steps it would take and doesn't change any system settings.

---

## 8. Running EngiOS

EngiOS is built for Linux. It can also be run on Windows for development.

### Requirements

- Flutter SDK that includes Dart 3.12.2 or newer
- Python 3, available as `python3` on Linux or `python` on Windows
- **Linux:** the Flutter desktop build tools. On Ubuntu:

  ```bash
  sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev
  ```

- **Windows:** Visual Studio with the "Desktop development with C++" workload
- Docker (optional)

### Steps

Run these from the project folder:

```bash
cd dashboard
flutter pub get
flutter run -d linux
```

On Windows, use `flutter run -d windows` for the last command.

Start the app from the `dashboard` folder so that it can find `spawn_role.py`. Without the script, a domain won't boot.

To check the code for problems:

```bash
flutter analyze
```

---

## 9. Quick Check

After starting the app:

1. Click **Terminal** on the welcome screen and run a command, such as `pwd`.
2. Change folder, then pop the terminal out. It should still be in the same folder.
3. Change the theme.
4. Select **CS** and press **Enter**. The CS desktop should open in the same theme.
5. Open **Terminal** from the dock and run a command.
6. Press **Space** on the desktop, type `monitor` and press **Enter**. System Monitor should open with live numbers.

---

## 10. Development Status

| Component | Status |
|---|---|
| Welcome screen and domain selection | Working |
| Four themes | Working |
| Computer Science desktop | Working |
| Live system readings and System Monitor | Working |
| Built-in terminal on Linux | Working |
| Built-in terminal on Windows | Needs testing |
| Docker status and on/off switch | Working in code; the switch is Linux only and needs permission to manage services |
| Opening VS Code, Browser and Postman | Uses Linux commands; may not work on Windows |
| Container list | Placeholder |
| Git window | Placeholder |
| Engin-LLM assistant | Placeholder: the chat, status and greeting are fixed text, with no model connected |
| Domain setup script | Placeholder: prints its steps only |
| Exam Sandbox | Placeholder: does not lock or restrict the system yet |
| System Settings | Placeholder |
| IoT and MECH workspaces | Not started |
| EngiOS ISO image | Early: package list only |

---

## 11. Next Steps

- Connect Engin-LLM to a local model through Ollama.
- Make `spawn_role.py` set up each domain for real.
- Build the IoT and MECH workspaces.
- Show real containers and Git information in their windows.
- Make Exam Sandbox restrict the system.
- Build a bootable EngiOS image.
