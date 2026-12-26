# BLACKTRACE

> **Investigate the breach. Follow the evidence. Decide who deserves the truth.**

BLACKTRACE is a first-person cyber-investigation game set across four connected city districts. Explore, meet clients, and use a simulated Linux and Windows workstation to investigate fictional networks, recover evidence, and complete a 12-contract story campaign.

**[▶ Play BLACKTRACE in your browser](https://bhaktabsharma.github.io/blacktrace/)** · [Source code](https://github.com/bhaktabsharma/blacktrace)

![Godot 4.4](https://img.shields.io/badge/Godot-4.4%2B-478cbf?logo=godot-engine&logoColor=white)
![Platforms](https://img.shields.io/badge/Play-Web%20%7C%20Windows-43d9bd)
![Genre](https://img.shields.io/badge/Genre-Cyber%20investigation-9b8cff)

## The case

Start at home with a computer, an inbox, and a lead from the Northbridge Bakery. Read client briefings, investigate a trail of fictional security incidents, and report findings to earn money and reputation. Your choices can affect how people respond. The case moves between four districts, building toward an investigation into stolen freight ledgers.

All hacking, command-line, and operating-system interactions take place inside BLACKTRACE's fictional game simulation. The game does not connect to or test real systems.

## What you can do

- **Explore four districts:** Northbridge, Westhaven, Ironvale, and Blackmoor, with city streets, landmarks, shops, transit, and places to investigate.
- **Work through 12 contracts:** Follow leads from a bakery portal audit and server forensics to a multi-step Blackmoor investigation.
- **Use a simulated Linux workstation:** Navigate a virtual file system, permissions, shell, fictional hosts, and a contained network lab.
- **Investigate Windows systems:** Use a separate simulated Windows environment with CMD/PowerShell-style tools, registry, event logs, and file permissions.
- **Collect and interpret evidence:** Review logs, recover deleted files, inspect suspicious samples safely in-game, and connect findings to client reports.
- **Make your way around:** Walk, sprint, crouch, jump, change camera view, ride trains, buses and taxis, or drive a car.
- **Make it yours:** Save to one of three slots, customize your character, upgrade your workstation, and adjust graphics and accessibility settings.

## How to play

1. Start a **New Game** and explore your apartment.
2. Walk to the computer and press **E** to interact.
3. Read your mail for the current client briefing. Use `help` in the terminal to see available commands; `mail`, `status`, and `news` are useful starting points.
4. Investigate only the fictional hosts and systems named in the current brief. Gather the requested evidence and submit it with `report`.
5. Return to the city to visit contacts, take transit, and continue the case.

### Keyboard and mouse

| Input | Action |
|---|---|
| `W` `A` `S` `D` | Move |
| Mouse | Look around |
| `Shift` | Sprint |
| `E` | Interact with nearby people and objects |
| `C` or `Ctrl` | Crouch / stand |
| `Space` | Jump |
| `V` | Switch first- / third-person view |
| `P` | Open / close smartphone |
| `I` | Open / close inventory |
| `Esc` | Pause, settings, or close the computer |
| `F3` | Toggle performance display |
| `F10` | Return to the main menu |

While driving, use `W`/`S` to accelerate or reverse, `A`/`D` to steer, `Space` for the handbrake, and `E` or `F` to enter or exit.

## Play

### In your browser

Open the **[BLACKTRACE live game page](https://bhaktabsharma.github.io/blacktrace/)** and choose **Launch the game**. The browser build is published through GitHub Pages from the `main` branch. It needs a modern browser with WebAssembly and WebGL 2 support; click or tap inside the game to capture keyboard and mouse input.

### On Windows or from source

Download the latest Windows build from [GitHub Releases](https://github.com/bhaktabsharma/blacktrace/releases), or run the project with Godot 4.4.1+:

```bash
godot --path .                                  # Launch the game
godot --headless --path . --import              # Import assets
godot --headless --path . -s tests/smoke_test.gd  # Run smoke tests
```

## Performance and settings

BLACKTRACE uses Godot's Mobile renderer and includes Low (integrated graphics), Medium, and High quality presets. Adjust quality, field of view, mouse sensitivity, sound, text size, and fullscreen mode in-game. Actual frame rates vary by device and browser.

## Built with

- [Godot 4.4.1](https://godotengine.org/) and GDScript
- Godot Mobile renderer for desktop; Compatibility renderer for Web
- GitHub Actions for smoke tests, Windows/Web exports, and Pages deployment

## Project notes

- [Architecture](ARCHITECTURE.md) · [Development guide](DEVELOPMENT.md) · [Performance notes](PERFORMANCE.md)
- [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md)

## Contributing

Issues and pull requests are welcome. Please keep game-world network activity fictional and contained, follow the [development guide](DEVELOPMENT.md), and run the smoke test before submitting changes.

### ☕ Support This Project

If you find this project useful, consider supporting its development. Support is optional and helps maintain the project and create more free open-source cybersecurity and developer tools.

[![Buy Me a Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://www.buymeacoffee.com/bhaktabsharma)

[Buy me a coffee](https://www.buymeacoffee.com/bhaktabsharma)

[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub%20Sponsors-EA4AAA?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/bhaktabsharma)

## License

See the repository and asset license files for applicable project and third-party asset terms.
