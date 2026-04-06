# MVP Development Plan: 百邪录 (The Chronicles of Hundred Evils)

> **Version**: 1.0  
> **Created**: 2025-04-04  
> **Target**: Core combat loop playable, validate fun factor  
> **Timeline**: 6-8 weeks  

---

## Executive Summary

This MVP plan focuses on delivering a **playable core combat loop** that validates the game's central hypothesis: *Players will enjoy the "Qi management + Element combo" combat cycle in fast-paced 2-3 minute battles.*

The plan follows the **Claude Code Game Studios workflow** and prioritizes systems based on:
1. **Dependency order** (foundation → core → feature → presentation)
2. **Risk mitigation** (prototype high-risk systems early)
3. **Player value** (what delivers the core experience)

---

## Current State Assessment

### ✅ Implemented Systems

| System | Status | Completeness | Notes |
|--------|--------|--------------|-------|
| Main Menu | ✅ Done | 100% | Full UI with navigation |
| Card Data (Structure) | ✅ Done | 80% | Data models defined, needs effects |
| Element System | ✅ Done | 100% | 五行相生相克 fully implemented |
| Element Combo | ✅ Done | 90% | Core logic done, needs VFX integration |
| Deck Manager | ✅ Done | 70% | Basic draw/discard, needs combat integration |
| Qi Manager | ✅ Done | 80% | Resource management working |
| Combat Manager | ✅ Done | 60% | Structure ready, needs turn flow |
| Combat UI | ✅ Done | 70% | Layout done, needs state binding |
| Card UI | ✅ Done | 80% | Display and interaction ready |

### ⏳ Missing/Incomplete Systems

| System | Status | Priority | Risk Level |
|--------|--------|----------|------------|
| Status Effect System | ❌ Not Started | HIGH | Medium |
| Enemy Intent System | ❌ Not Started | HIGH | Medium |
| Card Effect Execution | ❌ Not Started | CRITICAL | High |
| Combat Turn Flow | ⚠️ Partial | CRITICAL | Medium |
| Save System | ❌ Not Started | MEDIUM | Low |
| Meta-Progression | ❌ Not Started | MEDIUM | Low |
| Map System (Simplified) | ❌ Not Started | MEDIUM | Medium |

---

## MVP Scope Definition

### In Scope (Must Have)

Based on `design/gdd/game-concept.md` MVP definition:

1. **Core Combat**:
   - Turn-based combat with player/enemy turns
   - Qi resource system (3 Qi per turn)
   - Element combo system (相生链 +50% effect)
   - Card play with effect execution

2. **Card Pool (20 cards)**:
   - 中医 cards (14): 针灸(4), 汤药(4), 推拿(3), 拔罐(3)
   - 巫术 cards (6): 符咒(3), 祝由(3)
   - All 5 elements covered

3. **Enemies (5 types)**:
   - 外感六淫: 风邪, 寒邪, 暑邪
   - 巫术诅咒: 中邪
   - 七情内伤: 怒

4. **Roguelike Framework**:
   - Simplified map (5 nodes: 3 combat + 1 shop + 1 boss)
   - Deck building (choose card after combat)
   - 1 Chapter Boss (外感六淫融合体)

5. **Meta-Progression**:
   - Card unlock system (unlock 2 cards per victory)
   - Basic achievement tracking

### Out of Scope (Post-MVP)

- Complex narrative/dialogue
- Multiple chapter bosses (only 1)
- Artifact/relic system
- Multiple playable characters
- Difficulty options
- Social features
- Full art assets (use placeholder)

---

## Phase 1: Foundation (Week 1-2)

**Goal**: Core data structures and basic card execution

### Week 1: Card Effect System

**Tasks**:
1. **Card Effect Framework** (2-3 sessions)
   - Create `CardEffect` base class
   - Implement effect types: Damage, Heal, Shield, Draw, ApplyStatus
   - Create effect executor system
   - Files: `src/cards/effects/card_effect.gd`, `damage_effect.gd`, `heal_effect.gd`, etc.

2. **Card Data Integration** (1-2 sessions)
   - Update `CardData` to use new effect system
   - Define MVP 20-card data
   - Create card definitions in `assets/data/cards/`

**Acceptance Criteria**:
- [ ] Can define a card with multiple effects
- [ ] Effects execute in correct order
- [ ] Damage/heal/shield values match design
- [ ] Card data loads from file correctly

**Design Doc Reference**: `design/gdd/card-data-system.md` Section 2

### Week 2: Status Effect System

**Tasks**:
1. **Status Effect Framework** (2 sessions)
   - Create `StatusEffect` base class
   - Implement status types: Poison, Shield, Buff, Debuff
   - Create status manager per entity
   - Files: `src/systems/status_effect.gd`, `status_manager.gd`

2. **Status-Combat Integration** (1-2 sessions)
   - Apply status on turn start/end
   - Visual feedback for active statuses
   - Duration tracking and expiration

**Acceptance Criteria**:
- [ ] Statuses apply correctly to player/enemy
- [ ] Duration counts down each turn
- [ ] Status effects trigger automatically
- [ ] UI shows active statuses

**Design Doc Reference**: `design/gdd/status-effect-system.md`

---

## Phase 2: Core Combat (Week 3-4)

**Goal**: Complete turn-based combat loop

### Week 3: Combat Turn Flow

**Tasks**:
1. **Turn State Machine** (2-3 sessions)
   - Implement full turn flow per `design/gdd/combat-turn-system.md`
   - Player turn: draw, play cards, end turn
   - Enemy turn: intent reveal, action execution
   - State transitions and validation
   - Files: Update `src/combat/combat_manager.gd`

2. **Enemy Intent System** (1-2 sessions)
   - Show enemy next action
   - Intent icons/indicators
   - Files: `src/combat/enemy_intent.gd`, update UI

**Acceptance Criteria**:
- [ ] Turn flows correctly (player → enemy → player)
- [ ] Qi restores at turn start
- [ ] Cards draw at turn start
- [ ] Enemy intent visible before player acts
- [ ] Combat ends on player death or enemy defeat

**Design Doc Reference**: `design/gdd/combat-turn-system.md`

### Week 4: Enemy System & Combat Polish

**Tasks**:
1. **Enemy Implementation** (2 sessions)
   - Implement 5 MVP enemy types
   - Enemy AI (simple pattern-based)
   - Enemy data files
   - Files: Update `src/combat/enemy.gd`, create enemy data

2. **Combat Integration** (2 sessions)
   - Wire up all systems in combat
   - Element combo triggers during combat
   - Damage calculation with defense
   - Combat rewards

**Acceptance Criteria**:
- [ ] All 5 enemy types spawn and act
- [ ] Enemy attacks deal damage to player
- [ ] Defeating enemy grants rewards
- [ ] Combat scene transitions work

**Design Doc Reference**: `design/gdd/enemy-data-system.md`, `design/gdd/enemy-intent-system.md`

---

## Phase 3: Game Loop (Week 5-6)

**Goal**: Connect combats into a playable run

### Week 5: Map & Progression

**Tasks**:
1. **Simplified Map** (2-3 sessions)
   - Linear map with 5 nodes
   - Node types: Combat, Shop, Boss
   - Basic map UI
   - Files: `src/map/map_manager.gd`, `map_node.gd`, `map_ui.gd`

2. **Shop System** (1-2 sessions)
   - Basic card purchase
   - Gold economy
   - Shop UI
   - Files: `src/systems/shop_manager.gd`, `shop_ui.gd`

**Acceptance Criteria**:
- [ ] Can navigate between map nodes
- [ ] Combat nodes launch combat
- [ ] Shop allows card purchase
- [ ] Boss node triggers boss fight

### Week 6: Save & Meta-Progression

**Tasks**:
1. **Save System** (2 sessions)
   - Save run progress
   - Save unlocked cards
   - Save settings
   - Files: `src/systems/save_manager.gd`

2. **Meta-Progression** (2 sessions)
   - Card unlock on victory
   - Unlock screen UI
   - Achievement tracking (basic)
   - Files: `src/systems/meta_progression.gd`, `unlock_screen.gd`

**Acceptance Criteria**:
- [ ] Can save/load game
- [ ] Defeating boss unlocks cards
- [ ] Unlocked cards persist
- [ ] Can view unlocked cards

**Design Doc Reference**: `design/gdd/save-system.md`, `design/gdd/meta-progression-system.md`

---

## Phase 4: Polish & Validation (Week 7-8)

**Goal**: Make it feel good and validate fun

### Week 7: Visual & Audio Polish

**Tasks**:
1. **Combat Feedback** (2 sessions)
   - Damage numbers animation
   - Card play animations
   - Element combo VFX
   - Hit reactions

2. **Audio** (1-2 sessions)
   - Card play sounds
   - Combat music
   - UI sounds
   - Element combo sounds

**Acceptance Criteria**:
- [ ] Combat feels responsive
- [ ] Clear visual feedback for actions
- [ ] Audio enhances experience
- [ ] No placeholder text in UI

### Week 8: Playtest & Balance

**Tasks**:
1. **Internal Playtest** (2 sessions)
   - Play through full run
   - Document friction points
   - Balance card values
   - Balance enemy difficulty

2. **Bug Fixes & Polish** (2 sessions)
   - Fix blocking bugs
   - UI polish
   - Performance optimization

**Acceptance Criteria**:
- [ ] Can complete a full run
- [ ] No game-breaking bugs
- [ ] Balanced difficulty
- [ ] Core loop is fun

---

## Development Workflow

### Daily Session Structure

```
1. Start session (session-start hook shows context)
2. Pick task from current phase
3. Review relevant design doc
4. Implement with agent assistance
5. Write/update tests
6. Commit work
7. Update task status in plan
```

### Task Delegation

| Task Type | Primary Agent | Secondary |
|-----------|--------------|-----------|
| Card/Effect logic | gameplay-programmer | systems-designer |
| Combat mechanics | gameplay-programmer | game-designer |
| UI implementation | ui-programmer | technical-artist |
| Save/Progression | gameplay-programmer | technical-director |
| Bug fixes | Any | qa-tester |

### Review Gates

**Before each phase ends**:
- `/gate-check` for phase completion
- `/design-review` if design docs changed
- `/code-review` for critical systems

---

## Risk Assessment & Mitigation

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Element combo not fun | CRITICAL | MEDIUM | Prototype early (Week 2), adjust values |
| Card effects too complex | HIGH | MEDIUM | Start simple, add complexity later |
| Combat pacing too slow | HIGH | MEDIUM | Target 2-3 min battles, test frequently |
| Scope creep | HIGH | HIGH | Strict MVP checklist, defer non-MVP features |
| Balance issues | MEDIUM | HIGH | Daily playtest, data-driven tuning |
| Performance issues | MEDIUM | LOW | Profile early, optimize hot paths |

---

## Success Metrics

### Technical Metrics
- [ ] 60 FPS stable
- [ ] Combat loads < 2 seconds
- [ ] Save/load < 1 second
- [ ] No memory leaks

### Design Metrics
- [ ] Combat duration: 2-3 minutes
- [ ] Can complete run in 15-30 minutes
- [ ] All 20 cards have distinct purpose
- [ ] All 5 enemies feel different

### Player Experience Metrics
- [ ] Core loop is fun (subjective playtest)
- [ ] Strategy depth present (multiple valid approaches)
- [ ] Element combo satisfying (visual + numerical feedback)
- [ ] "One more run" feeling present

---

## Task Board

### Backlog (Ordered by Priority)

**Phase 1: Foundation**
- [ ] Create CardEffect base class
- [ ] Implement DamageEffect
- [ ] Implement HealEffect
- [ ] Implement ShieldEffect
- [ ] Implement DrawEffect
- [ ] Implement ApplyStatusEffect
- [ ] Create effect executor
- [ ] Define MVP 20-card data
- [ ] Create StatusEffect base class
- [ ] Implement status types
- [ ] Create StatusManager
- [ ] Status UI integration

**Phase 2: Core Combat**
- [ ] Implement full turn state machine
- [ ] Player turn flow
- [ ] Enemy turn flow
- [ ] Combat state transitions
- [ ] Enemy intent display
- [ ] Intent system implementation
- [ ] Implement 5 enemy types
- [ ] Enemy AI patterns
- [ ] Combat rewards

**Phase 3: Game Loop**
- [ ] Simplified map system
- [ ] Map node types
- [ ] Map UI
- [ ] Shop system
- [ ] Gold economy
- [ ] Save system
- [ ] Meta-progression
- [ ] Card unlock

**Phase 4: Polish**
- [ ] Damage number animations
- [ ] Card play animations
- [ ] Element combo VFX
- [ ] Combat sounds
- [ ] UI sounds
- [ ] Balance pass
- [ ] Playtest feedback

---

## Appendix: File Structure

```
src/
├── cards/
│   ├── effects/
│   │   ├── card_effect.gd
│   │   ├── damage_effect.gd
│   │   ├── heal_effect.gd
│   │   ├── shield_effect.gd
│   │   ├── draw_effect.gd
│   │   └── apply_status_effect.gd
│   ├── card_data.gd (exists)
│   ├── card_instance.gd (exists)
│   ├── card_factory.gd (exists)
│   ├── card_database.gd (exists)
│   ├── element.gd (exists)
│   └── deck_manager.gd (exists)
├── combat/
│   ├── combat_manager.gd (update)
│   ├── combat_entity.gd (exists)
│   ├── player.gd (exists)
│   ├── enemy.gd (update)
│   ├── enemy_intent.gd (new)
│   └── combat_scene.gd (exists)
├── systems/
│   ├── status_effect.gd (new)
│   ├── status_manager.gd (new)
│   ├── qi_manager.gd (exists)
│   ├── element_combo_manager.gd (exists)
│   ├── save_manager.gd (new)
│   ├── meta_progression.gd (new)
│   ├── shop_manager.gd (new)
│   └── map_manager.gd (new)
├── ui/
│   ├── main_menu.gd (exists)
│   ├── combat_ui.gd (exists)
│   ├── card_ui.gd (exists)
│   ├── hand_display.gd (exists)
│   ├── status_panel.gd (exists)
│   ├── combo_display.gd (exists)
│   ├── enemy_display.gd (exists)
│   ├── map_ui.gd (new)
│   ├── shop_ui.gd (new)
│   └── unlock_screen.gd (new)
└── main.gd (exists)

assets/
└── data/
    └── cards/
        └── mvp_cards.json (new)
```

---

*Plan created following Claude Code Game Studios workflow guide.*
*Next step: Start Phase 1, Week 1 - Card Effect System*
