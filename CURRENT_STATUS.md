# 百邪录 (Bai Xie Lu) - Current Development Status

## Summary
The roguelike deckbuilding game "百邪录" is in a functional MVP state with core gameplay systems implemented. The project can be run in Godot 4.6.2 and supports a complete gameplay loop.

## Completed Systems

### Card System (20 MVP Cards)
- **14 Traditional Chinese Medicine Cards** (针灸, 汤药, 推拿, 拔罐, 养生)
- **6 Shamanic Cards** (符咒, 祝由)
- Full Five Elements (Wu Xing) integration
- Card effects: Damage, Heal, Shield, Draw
- CardInstance runtime representation with state management

### Combat System
- Turn-based combat with Player and Enemy turns
- Qi (energy) resource management
- Five Elements combo system with generating/overcoming cycles
- 13 Status Effects (Poison, Burn, Shield, Stun, etc.)
- Enemy AI with intent preview system

### Map System
- Linear 5-node map (Start → 3 Intermediate → Boss)
- Combat, Shop, Rest, and Boss node types
- Node selection and navigation

### Shop System
- 3 cards available for purchase
- Gold currency system
- Card unlock on victory

### Save System
- Persistent save data
- Win/loss statistics
- Card unlock tracking

## Project Structure

```
src/
├── main.gd                    # Game entry point, scene management
├── main.tscn                  # Main scene
├── cards/
│   ├── card_database.gd       # 20 MVP card definitions
│   ├── card_data.gd           # Static card data
│   ├── card_instance.gd       # Runtime card instance
│   ├── card_factory.gd        # Card creation
│   ├── deck_manager.gd        # Deck/hand/discard management
│   ├── element.gd             # Five Elements system
│   └── effects/               # Card effect implementations
├── combat/
│   ├── combat_manager.gd      # Main combat orchestration
│   ├── combat_scene.gd        # Combat UI (simple button-based)
│   ├── combat_scene.tscn      # Combat scene file
│   ├── combat_entity.gd       # Base entity class
│   ├── player.gd              # Player logic
│   └── enemy.gd               # Enemy AI
├── map/
│   ├── map_manager.gd         # Map generation
│   └── map_node.gd            # Node definitions
├── systems/
│   ├── qi_manager.gd          # Qi resource management
│   ├── element_combo_manager.gd  # Combo system
│   ├── status/                # Status effect system
│   └── save_manager.gd        # Save/load functionality
└── ui/
    ├── main_menu.gd           # Main menu with stats
    ├── main_menu.tscn         # Main menu scene
    ├── map_ui.gd              # Map visualization
    ├── shop_ui.gd             # Shop interface
    ├── combat_ui.gd           # Combat UI (HandDisplay-based, NOT USED)
    ├── hand_display.gd        # Hand display component (NOT USED)
    ├── card_ui.gd             # Card UI component (NOT USED)
    └── ... other UI components
```

## Important Implementation Notes

### Combat UI Architecture ✓ UPDATED
The combat scene now uses the **polished HandDisplay + CardUI system**:

**Features:**
- Visual card representations with element colors
- Card hover effects (scale animation)
- Click to select, click again to play
- Qi cost checking with visual feedback (grayed out if unplayable)
- Effect description display (damage, heal, shield, draw)
- Real-time updates when Qi changes

**Implementation:**
- `combat_scene.gd` creates and manages `HandDisplay` instance
- `HandDisplay` creates `CardUI` nodes for each card in hand
- `CardUI` handles individual card visuals and interactions
- Signals: `card_selected` → `card_played` for two-click play flow

### Type Safety Issues (Fixed)
Previous issues with Godot 4's strict typed arrays have been resolved:
- `BattleContext` uses plain `Array` instead of `Array[CombatEntity]` for enemies
- Other typed arrays have been adjusted for Godot 4 compatibility

## How to Run

1. Open Godot 4.6.2
2. Import the project from `D:\game\my-game\`
3. Run the main scene (`src/main.tscn`)

## Gameplay Flow

1. **Main Menu** - Shows game title, stats, and buttons
2. **Start Game** - Generates a new run with starting deck
3. **Map** - Navigate through 5 nodes (Start → Combat/Shop/Rest → Boss)
4. **Combat** - Turn-based card combat
   - Player draws 5 cards per turn
   - Play cards using Qi (energy)
   - Build element combos for bonus damage
   - Defeat enemies to win
5. **Shop** - Buy new cards with gold
6. **Victory/Defeat** - Stats recorded, return to menu

## Next Steps (Optional Enhancements)

### Polish
1. Integrate `HandDisplay` + `CardUI` for better card visuals
2. Add animations for card play, damage, healing
3. Add sound effects
4. Improve enemy art (currently placeholder)

### Content
1. Add more enemy types with unique behaviors
2. Add elite and boss encounters with special mechanics
3. Expand card pool beyond 20 MVP cards
4. Add card upgrade system

### Balance
1. Playtest and adjust card values
2. Balance enemy difficulty curve
3. Fine-tune combo multipliers

## Known Limitations

1. **Visual Polish**: Card display uses simple buttons, not the polished CardUI components
2. **Enemy Variety**: Currently only basic enemy types (normal, elite, boss)
3. **Animations**: Minimal visual feedback for actions
4. **Audio**: No sound effects or music implemented

## Conclusion

The game is **feature-complete for the MVP** as defined in `production/mvp-plan.md`. All core systems are functional and the game can be played from start to finish. The remaining work is primarily polish and content expansion rather than core functionality.
