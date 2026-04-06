# ADR-0001: Combat State Management Architecture

## Status
Accepted

## Date
2025-04-04

## Context

### Problem Statement

百邪录是一款快节奏Roguelike卡牌游戏，核心战斗循环需要在2-3分钟内完成。战斗系统涉及多个子系统的协调：
- 卡组构筑系统（抽牌、手牌管理）
- 气血资源系统（资源管理）
- 状态效果系统（buff/debuff）
- 敌人AI系统
- 五行连携机制
- 战斗UI系统

我们需要一个清晰的状态管理架构来：
1. 管理战斗生命周期（开始 → 玩家回合 → 敌人回合 → 结束）
2. 协调多个子系统的时序（回合开始/结束触发、状态结算）
3. 处理异步玩家输入（卡牌选择、目标选择）
4. 防止非法操作（在敌人回合打出卡牌）
5. 支持动画和UI反馈的同步

### Constraints

- **Engine**: Godot 4.6.2 with GDScript
- **Timeline**: MVP需要6-8周完成，架构必须支持快速迭代
- **Complexity**: 状态转换涉及多个子系统，需要清晰的依赖关系
- **Performance**: 战斗动画必须在16ms内响应，支持60fps
- **Compatibility**: 必须支持Godot的Scene树和Signal系统

### Requirements

- 必须支持6种战斗状态：NOT_STARTED, PLAYER_TURN, ENEMY_TURN, RESOLVING, VICTORY, DEFEAT
- 必须在状态转换时触发相应的状态效果结算
- 必须防止玩家在RESOLVING状态时进行输入
- 必须支持回合数统计（用于成就和分析）
- 必须提供清晰的接口供UI系统监听状态变化
- 必须支持保存/恢复战斗状态（用于游戏中断恢复）

## Decision

We will implement combat state management using a **State Machine Pattern with Godot Signals**:

1. **Core State Machine**: `CombatTurnSystem` singleton/autoload that owns the state enum and current state
2. **State Transitions**: Explicit state transition methods with validation
3. **Event-Driven**: Godot signals for state change notifications
4. **Async/Await**: Player turn uses async/await for input handling
5. **Subsystems as Services**: Other systems provide interfaces, CombatTurnSystem coordinates

### Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    CombatTurnSystem                         │
│                     (State Machine)                         │
├─────────────────────────────────────────────────────────────┤
│  ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐ │
│  │ NOT_     │──→│ PLAYER_  │──→│ ENEMY_   │──→│ VICTORY  │ │
│  │ STARTED  │   │ TURN     │   │ TURN     │   │ DEFEAT   │ │
│  └──────────┘   └────┬─────┘   └────┬─────┘   └──────────┘ │
│                      │              │                       │
│                   ┌──┴──┐        ┌──┴──┐                    │
│                   │RESOL│        │RESOL│                    │
│                   │VING │        │VING │                    │
│                   └─────┘        └─────┘                    │
└─────────────────────────────────────────────────────────────┘
                              │
              ┌───────────────┼───────────────┐
              │               │               │
    ┌─────────▼─────────┐    │    ┌──────────▼──────────┐
    │   UI System       │◄───┴───►│   Animation System  │
    │   (Listeners)     │ Signals  │   (Trigger effects) │
    └───────────────────┘          └─────────────────────┘
              │
    ┌─────────▼──────────┐
    │  Subsystem APIs    │
    ├────────────────────┤
    │ • DeckBuilding     │
    │ • QiResource       │
    │ • StatusEffect     │
    │ • EnemyData        │
    │ • ElementCombo     │
    └────────────────────┘
```

### Key Interfaces

```gdscript
# CombatTurnSystem.gd (Autoload)
class_name CombatTurnSystem
extends Node

enum CombatState {
    NOT_STARTED,
    PLAYER_TURN,
    ENEMY_TURN,
    RESOLVING,
    VICTORY,
    DEFEAT
}

# Current state (read-only from outside)
var current_state: CombatState = CombatState.NOT_STARTED:
    set = _set_state
    
var turn_count: int = 0

# Signals for state changes
signal state_changed(new_state: CombatState, old_state: CombatState)
signal turn_started(entity: Node, is_player: bool)
signal turn_ended(entity: Node, is_player: bool)
signal combat_started()
signal combat_ended(victory: bool)

# Public API
func start_combat(player: PlayerCharacter, enemies: Array[EnemyInstance])
func end_player_turn() -> bool
func get_current_state() -> CombatState
func is_player_turn() -> bool

# Internal state management
func _set_state(new_state: CombatState):
    if current_state == new_state:
        return
    var old_state = current_state
    current_state = new_state
    state_changed.emit(new_state, old_state)
    _on_state_enter(new_state)

func _on_state_enter(state: CombatState):
    match state:
        CombatState.PLAYER_TURN:
            turn_count += 1
            turn_started.emit(player, true)
        CombatState.ENEMY_TURN:
            turn_started.emit(current_enemy, false)
        CombatState.VICTORY:
            combat_ended.emit(true)
        CombatState.DEFEAT:
            combat_ended.emit(false)
```

```gdscript
# CombatListener Interface (for UI and other systems)
class CombatListener:
    func on_state_changed(new_state: CombatState, old_state: CombatState)
    func on_turn_started(entity: Node, is_player: bool)
    func on_turn_ended(entity: Node, is_player: bool)
    func on_combat_started()
    func on_combat_ended(victory: bool)
```

## Alternatives Considered

### Alternative 1: Behavior Tree

- **Description**: Use Godot's behavior tree pattern or a custom BT implementation to model turn flow as a tree of actions
- **Pros**: 
  - More flexible for complex AI behaviors
  - Can handle conditional branching naturally
  - Visual editing possible
- **Cons**: 
  - Overkill for our relatively linear turn flow
  - Adds dependency on external BT library or custom implementation
  - Team familiarity with State Machine pattern is higher
- **Rejection Reason**: Combat turn flow is fundamentally state-based (Player → Enemy → Player), not behavior-based. State machine is simpler and sufficient.

### Alternative 2: Event Sourcing

- **Description**: Store all combat events as an immutable log, reconstruct state from events
- **Pros**: 
  - Complete replay capability
  - Easy debugging (can replay exact combat)
  - Natural save/load (just save event log)
- **Cons**: 
  - Higher memory usage (store all events)
  - More complex to implement
  - MVP timeline doesn't justify the complexity
- **Rejection Reason**: Too complex for MVP. Can migrate to event sourcing later if needed for replays/networking.

### Alternative 3: Coroutines Without Explicit State Machine

- **Description**: Use GDScript's yield/await to manage turn flow without explicit state tracking
- **Pros**: 
  - Code reads like sequential script
  - No state management boilerplate
- **Cons**: 
  - Harder to debug (state implicit in call stack)
  - Difficult to save/restore (coroutine state)
  - UI can't easily query "what state are we in?"
- **Rejection Reason**: Need explicit state for UI display and save/load. Coroutines alone don't provide enough visibility.

## Consequences

### Positive

- **Clear state visibility**: UI can easily query `CombatTurnSystem.get_current_state()` for display
- **Predictable transitions**: All state changes go through `_set_state()`, validation in one place
- **Decoupled subsystems**: Other systems listen to signals rather than polling
- **Save/restore support**: State can be serialized and restored
- **Testable**: State machine can be unit tested independently of UI
- **Godot-native**: Uses Godot's built-in signal system, no external dependencies

### Negative

- **Callback complexity**: Many systems subscribing to signals can create callback spaghetti if not careful
- **Async debugging**: await/async patterns can make stack traces harder to follow
- **State explosion**: If requirements grow, may need substates (e.g., PLAYER_TURN_SELECTING_TARGET)

### Risks

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Signal subscription leaks | Medium | Medium | Use weak references; unsubscribe in _exit_tree() |
| State desync (UI shows wrong state) | Low | High | Assert state consistency in debug builds |
| Async race conditions | Medium | Medium | RESOLVING state blocks all input; use mutex if needed |
| Save/restore corruption | Low | High | Version save format; validate on load |

## Performance Implications

- **CPU**: Minimal overhead. State machine is O(1) operations. Signals are efficient in Godot.
- **Memory**: Low. State object holds only primitive data and references.
- **Load Time**: No impact on load time (created at runtime).
- **Network**: Not applicable for single-player game.

## Migration Plan

This is the initial architecture for MVP. No migration needed. Future migrations (if any) would be:
1. **To Event Sourcing**: Add event log alongside state machine
2. **To Behavior Tree**: Wrap state machine in BT nodes if AI becomes complex

## Validation Criteria

- [ ] Combat can start, progress through player/enemy turns, and end
- [ ] UI correctly displays current turn state (player/enemy)
- [ ] State effects trigger correctly at turn start/end
- [ ] Combat state can be saved and restored
- [ ] 60fps maintained during state transitions
- [ ] Unit tests pass for state machine logic

## Related Decisions

- [战斗回合系统GDD](../design/gdd/combat-turn-system.md) - Design document for this system
- ADR-0002 (planned): UI Rendering Strategy - How Combat UI renders based on state
- ADR-0003 (planned): Save System Architecture - How combat state is serialized

---

*Decision made by: game-designer + lead-programmer*  
*Reviewed by: user*  
*Date: 2025-04-04*
