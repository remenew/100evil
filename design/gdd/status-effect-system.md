# 状态效果系统 (Status Effect System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、连携爽感

---

## Overview

状态效果系统是百邪录的核心战斗机制系统，负责管理战斗中各种持续性的增益（buff）和减益（debuff）效果。系统处理效果的施加、持续、触发和移除，包括回合开始/结束时的效果触发、层数叠加、持续时间倒计时等机制。状态效果可以是简单的数值修改（如攻击力+20%），也可以是复杂的规则改变（如"愤怒"强制打出卡牌）。该系统为卡牌数据系统提供ApplyStatus和RemoveStatus效果的执行能力，同时为战斗回合系统提供回合阶段触发的钩子。

## Player Fantasy

玩家应该感受到**战术层面的深度和连锁反应的爽感**：

- **战术规划**：预判状态效果的持续时间和触发时机，规划出牌顺序
- **层数累积**：看到层数叠加时的满足感（"寒邪3层了，下回合必须清除！"）
- **连锁反应**：一个状态触发另一个状态的复杂交互带来的惊喜
- **控制感**：通过施加状态控制敌人行为（定身、沉默等）的掌控感
- **紧迫感**：看到自己被施加debuff时的紧张和解除此状态的急迫感

状态效果应该像**多米诺骨牌**——一个效果的触发可能引发连锁反应，创造出意料之外的战斗局面。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 状态效果数据模型

```gdscript
class StatusEffect extends Resource:
    @export var status_id: String                    # 唯一标识符
    @export var status_name: String                  # 显示名称
    @export var status_type: StatusType             # Buff/Debuff/Neutral
    @export var max_stacks: int = 1                 # 最大叠加层数
    @export var duration_type: DurationType         # 持续类型
    @export var duration: int = 1                   # 持续回合数
    @export var trigger_timing: TriggerTiming       # 触发时机
    @export var trigger_effect: StatusEffect        # 触发时执行的效果
    @export var on_apply_effect: CardEffect         # 施加时效果
    @export var on_remove_effect: CardEffect        # 移除时效果
    @export var modifiers: Dictionary               # 数值修改器
    @export var icon_path: String                   # 状态图标
    @export var description: String                 # 状态描述

# 状态类型枚举
enum StatusType {
    BUFF,       # 增益效果
    DEBUFF,     # 减益效果
    NEUTRAL     # 中性效果（如标记类）
}

# 持续类型枚举
enum DurationType {
    TURNS,      # 持续N回合
    PERMANENT,  # 永久持续
    TRIGGER     # 触发N次后消失
}

# 触发时机枚举
enum TriggerTiming {
    TURN_START,     # 回合开始时
    TURN_END,       # 回合结束时
    ON_DAMAGE_TAKEN,# 受到伤害时
    ON_DAMAGE_DEALT,# 造成伤害时
    ON_CARD_PLAYED, # 打出卡牌时
    ON_HEAL,        # 恢复生命时
    CUSTOM          # 自定义触发
}
```

#### 规则2: 状态实例管理

```gdscript
class StatusInstance:
    var status_data: StatusEffect   # 状态数据
    var current_stacks: int         # 当前层数
    var remaining_duration: int     # 剩余持续时间
    var source: Node               # 施加来源
    var target: Node               # 作用目标
    
    func tick_duration():
        """回合结束时调用，减少持续时间"""
        if status_data.duration_type == DurationType.TURNS:
            remaining_duration -= 1
            if remaining_duration <= 0:
                remove_status()
    
    func add_stack(amount: int = 1):
        """增加层数"""
        current_stacks = min(current_stacks + amount, status_data.max_stacks)
    
    func remove_stack(amount: int = 1):
        """减少层数"""
        current_stacks -= amount
        if current_stacks <= 0:
            remove_status()
```

#### 规则3: 状态效果系统核心功能

```gdscript
class StatusEffectSystem:
    var active_statuses: Dictionary  # 目标 -> 状态列表
    
    func apply_status(
        target: Node, 
        status: StatusEffect, 
        source: Node = null,
        duration_override: int = -1
    ) -> StatusInstance:
        """对目标施加状态"""
        # 检查是否已存在同类型状态
        var existing = get_status_on_target(target, status.status_id)
        if existing:
            # 叠加层数或刷新持续时间
            existing.add_stack(1)
            existing.remaining_duration = max(existing.remaining_duration, 
                                              duration_override if duration_override > 0 else status.duration)
            return existing
        else:
            # 创建新实例
            var instance = StatusInstance.new(status, target, source)
            if duration_override > 0:
                instance.remaining_duration = duration_override
            active_statuses[target].append(instance)
            
            # 执行施加时效果
            if status.on_apply_effect:
                execute_effect(status.on_apply_effect, target, source)
            
            return instance
    
    func remove_status(target: Node, status_id: String):
        """从目标移除特定状态"""
        var status = get_status_on_target(target, status_id)
        if status:
            # 执行移除时效果
            if status.status_data.on_remove_effect:
                execute_effect(status.status_data.on_remove_effect, target, status.source)
            active_statuses[target].erase(status)
    
    func process_trigger(timing: TriggerTiming, context: BattleContext):
        """处理特定时机的状态触发"""
        for target in active_statuses.keys():
            for status in active_statuses[target]:
                if status.status_data.trigger_timing == timing:
                    execute_effect(status.status_data.trigger_effect, target, status.source)
                    
                    # 如果是触发次数类型，减少触发次数
                    if status.status_data.duration_type == DurationType.TRIGGER:
                        status.remaining_duration -= 1
                        if status.remaining_duration <= 0:
                            remove_status(target, status.status_data.status_id)
```

#### 规则4: 常见状态效果类型

**Buffs（增益）**：
- 护盾（Shield）：获得X点护盾，受到伤害时优先消耗护盾
- 坚韧（Toughness）：受到伤害减少X%
- 加速（Haste）：每回合额外获得1点气血
- 激怒（Enrage）：攻击力+X

**Debuffs（减益）**：
- 迟缓（Slow）：下回合获得气血-1
- 脆弱（Vulnerable）：受到伤害+X%
- 虚弱（Weak）：造成伤害-X%
- 沉默（Silence）：无法打出特定类型卡牌
- 定身（Stun）：跳过下回合

**特殊状态**：
- 寒邪层数：外感六淫机制，需要对应五行清除
- 七情内伤：强制改变卡牌行为的debuff
- 连携增益：临时增加连携效果的buff

### States and Transitions

状态效果实例的生命周期：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Inactive | 状态数据定义完成 | 被施加到目标 | 状态存在于数据库中，等待被使用 |
| Active | 被施加到目标 | 持续时间结束/层数归零 | 状态生效，影响目标属性或行为 |
| Triggering | 触发时机到达 | 触发效果执行完成 | 执行状态触发的效果 |
| Expiring | 持续时间归零 | 被移除 | 状态即将消失，可执行移除时效果 |
| Removed | 被手动移除或自然消失 | — | 状态从目标上移除，不再生效 |

**状态转换流程**：
```
Inactive → Active：通过apply_status()施加到目标
Active → Triggering：触发时机到达（回合开始/结束等）
Triggering → Active：触发效果执行完成
Active → Expiring：持续时间结束或层数归零
Expiring → Removed：执行移除时效果（如果有），从active_statuses移除
Active → Removed：通过remove_status()手动移除
```

**层数管理流程**：
```
Active(+1层)：同类型状态再次施加，层数+1（不超过max_stacks）
Active(-1层)：通过效果或机制减少层数
Active→Removed：层数归零时状态消失
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 需要CardEffect定义来执行状态相关效果 |
| **卡组构筑系统** | 双向依赖 | 状态可能修改卡牌属性（如"愤怒"强制打出），卡组系统需要查询状态 |
| **战斗回合系统** | 双向依赖 | 回合开始/结束时触发状态效果，状态效果可能改变回合流程 |
| **敌人数据系统** | 下游依赖 | 敌人施加/受到状态效果，系统管理敌人身上的状态 |
| **五行连携机制** | 双向依赖 | 状态可能修改连携效果，连携效果可能施加/清除状态 |
| **气血资源系统** | 双向依赖 | 状态可能修改气血获得/消耗，气血变化可能触发状态 |
| **战斗UI系统** | 下游依赖 | 提供状态图标和层数显示 |

**关键接口定义**：

```gdscript
# 状态效果系统提供的接口
class StatusEffectSystem:
    func apply_status(target: Node, status: StatusEffect, source: Node = null) -> StatusInstance
    func remove_status(target: Node, status_id: String)
    func remove_all_statuses(target: Node)
    func get_statuses_on_target(target: Node) -> Array[StatusInstance]
    func has_status(target: Node, status_id: String) -> bool
    func get_status_stack_count(target: Node, status_id: String) -> int
    func process_turn_start(target: Node)
    func process_turn_end(target: Node)
    func process_event(event_type: String, context: BattleContext)
    
# 外部系统调用的接口
interface Statusable:
    func can_have_status(status: StatusEffect) -> bool
    func on_status_applied(status: StatusInstance)
    func on_status_removed(status: StatusInstance)
    func get_status_modifiers() -> Dictionary
```

## Formulas

### 公式1: 层数叠加计算

```
new_stacks = min(current_stacks + added_stacks, max_stacks)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| current_stacks | int | 0-max_stacks | 当前层数 |
| added_stacks | int | 1-10 | 要增加的层数 |
| max_stacks | int | 1-99 | 最大可叠加层数 |

**边界情况**：当max_stacks = 1时，状态不可叠加，新施加会刷新持续时间

### 公式2: 持续时间刷新

```
new_duration = max(current_duration, applied_duration)
```

**说明**：同类型状态再次施加时，持续时间取较大值

### 公式3: 修改器数值计算

```
final_value = base_value × (1 + sum(positive_modifiers)) × (1 - sum(negative_modifiers))
```

| 变量 | 类型 | 说明 |
|------|------|------|
| base_value | float | 基础数值 |
| positive_modifiers | Array[float] | 所有正向修改器（如+20% = 0.2） |
| negative_modifiers | Array[float] | 所有负向修改器（如-30% = 0.3） |

**边界情况**：最终结果不会低于基础值的10%，防止完全无效

### 公式4: 护盾吸收计算

```
actual_damage = max(damage - shield_amount, 0)
new_shield = max(shield_amount - damage, 0)
```

| 变量 | 类型 | 说明 |
|------|------|------|
| damage | int | 受到的伤害值 |
| shield_amount | int | 当前护盾值 |
| actual_damage | int | 实际受到的伤害 |
| new_shield | int | 剩余护盾值 |

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 状态施加到已死亡目标 | 忽略施加，记录日志 | 死亡目标不应接受新状态 |
| 持续时间同时结束多个状态 | 按任意顺序（建议按施加顺序）依次移除 | 避免同时触发导致的竞态条件 |
| 状态触发效果导致目标死亡 | 继续执行剩余状态触发，但目标死亡后不再接受新效果 | 保证效果执行完整性 |
| 护盾为0时受到伤害 | 正常计算伤害，护盾状态移除 | 护盾状态应自动清理 |
| 沉默状态下打出被禁卡牌 | 阻止打出，显示提示 | 沉默效果的核心作用 |
| 定身状态下尝试行动 | 跳过玩家回合或阻止敌人行动 | 定身的核心效果 |
| 状态层数达到上限后继续叠加 | 刷新持续时间但不增加层数 | 防止无限堆叠 |
| 状态持续时间被延长到超过最大值 | Clamp到最大允许持续时间 | 防止无限持续 |
| 免疫状态的目标被施加状态 | 状态被抵抗，不施加 | 免疫机制的正确行为 |
| 状态效果相互引用导致循环 | 检测循环，中断执行并记录错误 | 防止死锁 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 需要CardEffect定义执行效果 |
| 卡组构筑系统 | 双向依赖 | 状态修改卡牌行为，卡组系统提供手牌信息 |
| 战斗回合系统 | 双向依赖 | 回合阶段触发状态，状态可能改变回合流程 |
| 敌人数据系统 | 下游依赖 | 敌人需要Statusable接口支持状态 |
| 五行连携机制 | 双向依赖 | 状态可能修改连携效果 |
| 气血资源系统 | 双向依赖 | 状态修改气血，气血变化触发状态 |
| 战斗UI系统 | 被本系统依赖 | 显示状态图标和层数 |

**关键接口契约**：

```gdscript
# 状态效果系统对外提供
class StatusEffectSystem:
    func apply_status(target: Node, status: StatusEffect, source: Node = null) -> StatusInstance
    func remove_status(target: Node, status_id: String)
    func get_statuses_on_target(target: Node) -> Array[StatusInstance]
    func has_status(target: Node, status_id: String) -> bool
    func process_trigger(timing: TriggerTiming, context: BattleContext)
    
# 目标需要实现（玩家和敌人）
interface Statusable:
    func can_have_status(status: StatusEffect) -> bool
    func on_status_applied(status: StatusInstance)
    func on_status_removed(status: StatusInstance)
    func get_current_statuses() -> Array[StatusInstance]
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 默认最大叠加层数 | 3 | 1-99 | 更强的状态累积效果 | 更弱的状态价值 |
| 默认状态持续时间 | 2回合 | 1-10 | 状态影响更持久 | 状态更短暂，需频繁刷新 |
| 状态图标显示上限 | 8 | 5-15 | 更多信息展示 | 更简洁的UI |
| 状态触发优先级 | 施加顺序 | 任意/按类型/按强度 | 可预测的行为 | 可能混乱的执行顺序 |
| 护盾溢出处理 | 浪费 | 浪费/转换为治疗 | 护盾价值固定 | 护盾更有价值 |
| 状态抵抗概率 | 0% | 0%-50% | 更少的debuff困扰 | 更多策略性 |
| 状态最大持续时间 | 10回合 | 5-50 | 状态可长期存在 | 状态更短暂 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 状态正确施加到目标（包括层数叠加和持续时间刷新）
- [ ] 状态在回合开始/结束时正确触发
- [ ] 状态层数正确叠加（不超过最大值）
- [ ] 状态持续时间正确倒计时
- [ ] 状态效果正确修改数值（伤害、气血等）
- [ ] 护盾状态正确吸收伤害
- [ ] 状态正确从目标移除（手动和自然消失）
- [ ] 状态图标正确显示在UI上（包括层数）
- [ ] 状态触发不会导致无限循环
- [ ] 系统响应时间<5ms（即使有多个状态同时触发）

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| MVP需要实现多少种状态效果？ | game-designer | 2025-04-10 | 暂定10种核心状态 |
| 状态效果是否可以跨章节持续？ | game-designer | 2025-04-10 | 通常不保留，特殊状态例外？ |
| 玩家和敌人的状态UI显示是否一致？ | ux-designer | 2025-04-15 | 玩家在手牌区，敌人在头顶？ |
| 状态效果的视觉表现如何设计？ | art-director | 2025-04-20 | 图标+粒子效果？ |
| 是否需要状态免疫/净化机制？ | game-designer | 2025-04-10 | 驱邪类卡牌可用于净化？ |
