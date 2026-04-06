# Technical Preferences

<!-- Populated by /setup-engine. Updated as the user makes decisions throughout development. -->
<!-- All agents reference this file for project-specific standards and conventions. -->

## Engine & Language

- **Engine**: Godot 4.6.2
- **Language**: GDScript (primary), C++ via GDExtension (performance-critical)
- **Rendering**: Forward+ (desktop), Mobile (low-end), Compatibility (web)
- **Physics**: Jolt Physics (default in Godot 4.6+)

## Naming Conventions (GDScript)

Based on Godot official style guide and GDScript conventions:

- **Classes**: PascalCase (e.g., `PlayerController`, `CardCombatSystem`)
- **Variables**: snake_case (e.g., `current_health`, `card_data`)
- **Functions**: snake_case (e.g., `take_damage()`, `update_ui()`)
- **Signals**: snake_case, past tense (e.g., `health_changed`, `card_played`)
- **Private**: _leading_underscore (e.g., `_internal_state`)
- **Files**: snake_case matching class (e.g., `player_controller.gd`)
- **Scenes**: PascalCase matching root node (e.g., `PlayerController.tscn`)
- **Constants**: UPPER_SNAKE_CASE (e.g., `MAX_HAND_SIZE`, `DEFAULT_DAMAGE`)
- **Enums**: PascalCase for name, CONSTANT_CASE for values (e.g., `enum Element { FIRE, WATER, EARTH }`)
- **Export Variables**: Same as variables, snake_case

## Performance Budgets

- **Target Framerate**: 60 FPS (combat), 30 FPS (UI/menu acceptable)
- **Frame Budget**: 16.6ms per frame at 60 FPS
- **Draw Calls**: < 100 for 2D scenes (card battles), < 500 for complex scenes
- **Memory Ceiling**: < 512MB RAM for MVP (target low-end PCs)

> Note: These are initial targets for a 2D card game. Adjust as needed based on profiling.

## Testing

- **Framework**: GUT (Godot Unit Testing) — https://github.com/bitwes/Gut
- **Minimum Coverage**: Core systems (card logic, combat math, save/load) should have unit tests
- **Required Tests**: 
  - Card effect calculations (damage, healing, status effects)
  - Combat turn order and state management
  - Save/load system integrity
  - Edge cases (e.g., 0 health, max hand size)

> Note: UI and visual tests are manual for MVP. Consider automated UI testing post-MVP.

## Forbidden Patterns

<!-- Patterns that should never appear in this project's codebase -->
- **No global state** — Use dependency injection or singletons with explicit interfaces
- **UI code must not contain game logic** — UI only displays and captures input
- **No direct CardData references in UI** — Always use CardInstance for runtime
- **No hardcoded card values in gameplay code** — All values come from CardData
- **Prototype code must not be imported** — Prototypes are isolated

## Allowed Libraries / Addons

<!-- Approved third-party dependencies -->
- **GUT** — Godot Unit Testing framework (https://github.com/bitwes/Gut)
- **Godot built-in** — No external addons required for MVP

## Architecture Decisions Log

<!-- Quick reference linking to full ADRs in docs/architecture/ -->
- [ADR-0001: Combat State Management Architecture](../../docs/architecture/adr-0001-combat-state-management.md) - Core combat state machine using Godot signals
