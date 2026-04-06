# 战斗回合系统 (Combat Turn System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、连携爽感

---

## Overview

战斗回合系统是百邪录的核心战斗流程管理系统，负责协调玩家回合和敌人回合的交替进行，管理战斗的完整生命周期（开始、进行、结束）。系统处理回合开始/结束时的状态效果触发、气血恢复、卡牌抽取，以及战斗胜利/失败条件的判定。在玩家回合，系统接收玩家输入（选择卡牌、指定目标），执行卡牌效果，计算伤害/治疗，并触发连携机制。在敌人回合，系统驱动敌人AI决策，执行敌人行动，处理对玩家造成的伤害和状态效果。系统为战斗UI提供回合状态更新，为动画和音效系统提供触发时机，是连接所有战斗相关子系统的中央协调器。

## Player Fantasy

玩家应该感受到**战斗的紧张节奏和策略执行的流畅感**：

- **掌控感**：在自己的回合内自由决策，打出精心构筑的Combo
- **紧张感**：敌人回合时的防御准备，预判敌人意图
- **流畅感**：回合切换的清晰反馈，没有混乱或等待
- **成就感**：成功执行复杂策略后的胜利时刻
- **节奏感**：快节奏战斗（2-3分钟）的紧凑体验，没有拖沓

战斗回合应该像**一场精心编排的舞蹈**——玩家和敌人轮流行动，每个动作都有清晰的时机和反馈，让玩家专注于策略而非系统本身。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 战斗状态管理

```gdscript
class CombatTurnSystem:
    enum CombatState:
        NOT_STARTED,    # 战斗未开始
        PLAYER_TURN,    # 玩家回合
        ENEMY_TURN,     # 敌人回合
        RESOLVING,      # 正在执行动作（防止打断）
        VICTORY,        # 战斗胜利
        DEFEAT          # 战斗失败
    
    var current_state: CombatState = CombatState.NOT_STARTED
    var turn_count: int = 0           # 总回合数
    var player: PlayerCharacter       # 玩家角色
    var enemies: Array[EnemyInstance] # 敌人列表
    var current_enemy_index: int = 0  # 当前行动的敌人索引
    
    func start_combat(player: PlayerCharacter, enemy_list: Array[EnemyInstance]):
        """开始一场新战斗"""
        self.player = player
        self.enemies = enemy_list
        turn_count = 0
        
        # 初始化战斗
        initialize_combat()
        
        # 进入玩家第一回合
        start_player_turn()
```

#### 规则2: 玩家回合流程

```gdscript
    func start_player_turn():
        """开始玩家回合"""
        current_state = CombatState.PLAYER_TURN
        turn_count += 1
        
        # 1. 回合开始触发
        process_turn_start(player)
        
        # 2. 恢复气血
        QiResourceSystem.restore_qi_for_turn(player)
        
        # 3. 抽牌
        DeckBuildingSystem.draw_cards_for_turn(player)
        
        # 4. 更新敌人意图显示
        update_enemy_intents()
        
        # 5. 等待玩家操作（异步）
        await player_action_complete
    
    func process_player_action(action: PlayerAction) -> bool:
        """处理玩家动作"""
        if current_state != CombatState.PLAYER_TURN:
            return false
            
        current_state = CombatState.RESOLVING
        
        match action.action_type:
            ActionType.PLAY_CARD:
                return execute_card_play(action.card, action.target)
            ActionType.END_TURN:
                end_player_turn()
                return true
            ActionType.USE_ITEM:
                return execute_item_use(action.item)
        
        return false
    
    func execute_card_play(card: CardInstance, target = null) -> bool:
        """执行卡牌打出"""
        # 检查气血是否足够
        if not QiResourceSystem.can_afford(card.data.qi_cost):
            show_message("气血不足！")
            return false
        
        # 消耗气血
        QiResourceSystem.spend_qi(card.data.qi_cost)
        
        # 从手牌移除
        DeckBuildingSystem.play_card(card)
        
        # 执行卡牌效果
        execute_card_effects(card, target)
        
        # 检查连携
        check_and_trigger_combo(card)
        
        # 检查敌人死亡
        check_enemy_defeat()
        
        current_state = CombatState.PLAYER_TURN
        return true
```

#### 规则3: 敌人回合流程

```gdscript
    func end_player_turn():
        """结束玩家回合"""
        # 处理回合结束
        process_turn_end(player)
        
        # 进入敌人回合
        start_enemy_turn()
    
    func start_enemy_turn():
        """开始敌人回合"""
        current_state = CombatState.ENEMY_TURN
        current_enemy_index = 0
        
        # 依次处理每个敌人的行动
        for enemy in enemies:
            if not enemy.is_alive():
                continue
                
            current_enemy_index = enemies.find(enemy)
            
            # 敌人回合开始
            process_turn_start(enemy)
            
            # 敌人决策和行动
            await execute_enemy_action(enemy)
            
            # 敌人回合结束
            process_turn_end(enemy)
            
            # 检查玩家死亡
            if player.current_health <= 0:
                end_combat(false)
                return
        
        # 所有敌人行动完毕，回到玩家回合
        start_player_turn()
    
    func execute_enemy_action(enemy: EnemyInstance):
        """执行敌人行动"""
        current_state = CombatState.RESOLVING
        
        # 获取敌人决策
        var action = enemy.decide_action(create_battle_context())
        
        # 显示敌人意图（动画）
        await show_enemy_intent(enemy, action)
        
        // 执行行动
        execute_enemy_attack(enemy, action)
        
        current_state = CombatState.ENEMY_TURN
```

#### 规则4: 战斗结束判定

```gdscript
    func check_enemy_defeat():
        """检查敌人是否全部击败"""
        var all_defeated = true
        for enemy in enemies:
            if enemy.is_alive():
                all_defeated = false
                break
        
        if all_defeated:
            end_combat(true)
    
    func end_combat(victory: bool):
        """结束战斗"""
        if victory:
            current_state = CombatState.VICTORY
            // 发放奖励
            grant_combat_rewards()
        else:
            current_state = CombatState.DEFEAT
            // 处理失败
            handle_player_defeat()
        
        // 清理战斗状态
        cleanup_combat()
```

#### 规则5: 回合阶段触发

```gdscript
    func process_turn_start(entity):
        """处理回合开始"""
        // 触发状态效果的回合开始
        StatusEffectSystem.process_turn_start(entity)
        
        // 触发其他回合开始效果
        if entity.has_method("on_turn_start"):
            entity.on_turn_start()
    
    func process_turn_end(entity):
        """处理回合结束"""
        // 触发状态效果的回合结束
        StatusEffectSystem.process_turn_end(entity)
        
        // 触发其他回合结束效果
        if entity.has_method("on_turn_end"):
            entity.on_turn_end()
```

### States and Transitions

战斗回合系统的状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| NotStarted | 游戏启动 | start_combat()调用 | 等待战斗开始 |
| PlayerTurn | 玩家回合开始 | 玩家结束回合或敌人全灭 | 接收玩家输入，执行玩家动作 |
| EnemyTurn | 敌人回合开始 | 所有敌人行动完毕或玩家死亡 | 执行敌人AI和行动 |
| Resolving | 动作执行中 | 动作执行完成 | 阻塞状态，防止输入打断 |
| Victory | 所有敌人被击败 | 奖励发放完成 | 显示胜利，发放奖励 |
| Defeat | 玩家生命归零 | 失败处理完成 | 显示失败，返回地图/重试 |

**状态转换流程**：
```
NotStarted → PlayerTurn：战斗开始，玩家先手
PlayerTurn → Resolving：玩家打出卡牌或使用道具
Resolving → PlayerTurn：动作执行完成
PlayerTurn → EnemyTurn：玩家点击"结束回合"
EnemyTurn → Resolving：敌人执行动作
Resolving → EnemyTurn：敌人动作完成
EnemyTurn → PlayerTurn：所有敌人行动完毕
PlayerTurn → Victory：最后一个敌人被击败
EnemyTurn → Defeat：玩家被敌人击败
```

**战斗流程完整状态机**：
```
[战斗开始]
    ↓
[玩家回合开始]
    → 触发回合开始效果
    → 恢复气血
    → 抽牌
    → 等待玩家操作
    ↓
[玩家操作]
    → 打出卡牌 → [Resolving] → 执行效果 → [回到玩家回合]
    → 使用道具 → [Resolving] → 执行效果 → [回到玩家回合]
    → 结束回合 → [敌人回合开始]
    ↓
[敌人回合开始]
    → 敌人A回合开始 → 敌人A行动 → 敌人A回合结束
    → 敌人B回合开始 → 敌人B行动 → 敌人B回合结束
    → ...
    → [玩家回合开始]（循环）
    ↓
[战斗结束]
    → 胜利（敌人全灭）
    → 失败（玩家死亡）
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡组构筑系统** | 上游依赖 | 调用抽牌、打出卡牌、管理手牌 |
| **气血资源系统** | 上游依赖 | 每回合恢复气血，检查/消耗气血 |
| **状态效果系统** | 双向依赖 | 回合开始/结束时触发状态效果 |
| **敌人数据系统** | 上游依赖 | 驱动敌人AI，执行敌人行动 |
| **五行连携机制** | 下游依赖 | 卡牌打出后检查连携触发 |
| **敌人意图系统** | 下游依赖 | 提供当前敌人意图信息 |
| **战斗UI系统** | 下游依赖 | 通知UI更新回合状态、可用操作 |
| **动画系统** | 下游依赖 | 触发卡牌打出、敌人攻击动画 |
| **音效系统** | 下游依赖 | 触发回合切换、动作音效 |
| **存档系统** | 双向依赖 | 战斗中保存当前状态 |

**关键接口定义**：

```gdscript
# 战斗回合系统提供的接口
class CombatTurnSystem:
    func start_combat(player: PlayerCharacter, enemies: Array[EnemyInstance])
    func end_player_turn()
    func play_card(card: CardInstance, target = null) -> bool
    func use_item(item: Item) -> bool
    func get_current_state() -> CombatState
    func get_current_turn() -> int
    func is_player_turn() -> bool
    func get_current_enemy() -> EnemyInstance  # 敌人回合时
    
# 外部系统调用的接口
interface CombatListener:
    func on_turn_started(entity: Node, is_player: bool)
    func on_turn_ended(entity: Node, is_player: bool)
    func on_combat_started()
    func on_combat_ended(victory: bool)
```

## Formulas

### 公式1: 战斗时长估算

```
estimated_combat_duration = avg_turns × avg_turn_time

avg_turns = base_turns + difficulty_modifier
avg_turn_time = player_decision_time + execution_time + enemy_ai_time
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| base_turns | int | 3-6 | 基础回合数（普通战斗） |
| difficulty_modifier | int | -2到+4 | 难度调整（精英/Boss） |
| player_decision_time | float | 15-30秒 | 玩家决策时间目标 |
| execution_time | float | 5-10秒 | 动画执行时间 |
| enemy_ai_time | float | 1-3秒 | 敌人AI计算和动画 |

**目标**：单场战斗2-3分钟 → avg_turns × avg_turn_time ≈ 120-180秒

### 公式2: 回合数统计

```
total_turns = ceil(combat_duration / avg_turn_duration)
```

**用途**：用于成就统计、数据分析

### 公式3: 玩家操作可用性

```
can_play_card = (state == PLAYER_TURN) 
                AND (not is_resolving) 
                AND (has_enough_qi)
                AND (card_in_hand)

can_end_turn = (state == PLAYER_TURN) 
               AND (not is_resolving)
```

### 公式4: 敌人行动间隔

```
enemy_action_delay = base_delay + random_variance

base_delay = 0.5秒
random_variance = randf_range(0.0, 0.5秒)
```

**说明**：多个敌人行动时，添加随机延迟避免同时执行

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 玩家回合中敌人被击败（如反弹伤害） | 继续玩家回合，敌人从列表移除 | 让玩家完成当前回合 |
| 玩家回合结束前敌人全灭 | 立即结束战斗，进入胜利状态 | 无需进入敌人回合 |
| 敌人回合中玩家死亡 | 立即停止敌人回合，进入失败状态 | 战斗已经结束 |
| 玩家和敌人同时死亡 | 判定为玩家失败（保守原则） | 避免争议 |
| 卡牌效果导致多段伤害，中间敌人死亡 | 继续执行剩余效果，目标自动转移或取消 | 效果应该完整执行 |
| 玩家快速连续点击 | 忽略重复输入，只响应第一次 | 防止误操作 |
| 战斗进行中游戏暂停/退出 | 保存当前战斗状态，可恢复 | 存档系统支持 |
| 敌人AI决策超时 | 执行默认攻击 | 防止死锁 |
| 状态效果触发无限循环 | 检测循环次数，超过10次自动中断 | 防止卡死 |
| 网络延迟（如果有联机） | 客户端预测+服务器校正 | 联机功能考虑 |
| 玩家回合超时（如果有） | 自动结束回合 | 可选功能 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡组构筑系统 | 上游依赖 | 抽牌、打出卡牌、手牌管理 |
| 气血资源系统 | 上游依赖 | 气血恢复、消耗检查 |
| 状态效果系统 | 双向依赖 | 回合开始/结束触发状态 |
| 敌人数据系统 | 上游依赖 | 敌人AI、敌人行动执行 |
| 五行连携机制 | 下游依赖 | 卡牌打出后触发连携检查 |
| 敌人意图系统 | 下游依赖 | 提供敌人意图信息 |
| 战斗UI系统 | 下游依赖 | 回合状态、操作反馈 |
| 动画系统 | 下游依赖 | 动作动画触发 |
| 音效系统 | 下游依赖 | 音效触发 |
| 存档系统 | 双向依赖 | 战斗状态保存 |

**关键接口契约**：

```gdscript
# 上游系统提供
class DeckBuildingSystem:
    func draw_cards_for_turn(player: PlayerCharacter)
    func play_card(card: CardInstance) -> bool
    
class QiResourceSystem:
    func restore_qi_for_turn(entity: Node)
    func can_afford(cost: int) -> bool
    func spend_qi(cost: int) -> bool
    
class StatusEffectSystem:
    func process_turn_start(entity: Node)
    func process_turn_end(entity: Node)
    
class EnemyDataSystem:
    func execute_enemy_action(enemy: EnemyInstance)
    
# 本系统对外提供
class CombatProvider:
    func get_current_state() -> CombatState
    func is_player_turn() -> bool
    func get_turn_count() -> int
    func subscribe_listener(listener: CombatListener)
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 玩家决策时间限制 | 无限制 | 30-120秒或无 | 更紧张的节奏 | 更宽松的思考时间 |
| 敌人行动动画速度 | 1.0x | 0.5x-2.0x | 更快节奏 | 更慢，更易理解 |
| 回合切换延迟 | 0.5秒 | 0.0-2.0秒 | 更流畅的过渡 | 更明显的回合切换 |
| 连携触发自动确认 | 否 | 是/否 | 更快游戏节奏 | 玩家确认每个连携 |
| 自动结束回合 | 否 | 是/否 | 防止玩家忘记结束 | 保持玩家控制 |
| 战斗加速模式 | 否 | 是/否 | 动画加快2倍 | 正常速度 |
| 最大战斗回合数 | 50 | 20-100 | 更长战斗 | 防止无限战斗 |
| 胜利延迟 | 1.0秒 | 0.0-3.0秒 | 更多胜利反馈时间 | 更快进入奖励 |
| 失败延迟 | 1.0秒 | 0.0-3.0秒 | 更多失败反馈时间 | 更快重试 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 战斗正确开始（初始化所有子系统）
- [ ] 玩家回合正确开始（恢复气血、抽牌、触发效果）
- [ ] 玩家可以打出卡牌（气血检查、效果执行）
- [ ] 玩家可以结束回合
- [ ] 敌人回合正确开始
- [ ] 敌人依次正确行动
- [ ] 回合切换正确触发状态效果
- [ ] 战斗胜利正确判定（敌人全灭）
- [ ] 战斗失败正确判定（玩家死亡）
- [ ] 战斗奖励正确发放
- [ ] 战斗中可以正确保存和恢复
- [ ] 战斗时长符合2-3分钟目标
- [ ] 系统响应时间<16ms（60fps）

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 是否支持玩家先手选择（某些敌人可能先攻）？ | game-designer | 2025-04-10 | 默认玩家先手，特殊敌人标记为先攻 |
| 多敌人战斗是依次行动还是同时？ | game-designer | 2025-04-10 | 设计为依次行动 |
| 是否需要战斗日志系统？ | game-designer | 2025-04-15 | 可选功能，MVP后添加 |
| 战斗是否可以投降/逃跑？ | game-designer | 2025-04-10 | MVP暂不支持，后续版本添加 |
| 战斗奖励是立即发放还是战后选择？ | game-designer | 2025-04-10 | 战后选择（三张选一张） |
| 战斗失败是否有"再来一次"选项？ | game-designer | 2025-04-10 | 快速重开，回到地图起点 |
