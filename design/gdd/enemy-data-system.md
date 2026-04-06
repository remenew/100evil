# 敌人数据系统 (Enemy Data System)

> **Status**: Approved
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、文化韵味

---

## Overview

敌人数据系统是百邪录的核心战斗对手系统，负责定义、管理和执行所有敌人（病因）的数据和行为。系统基于四大病因体系（外感六淫、七情内伤、内伤病因、巫术诅咒）设计，每种敌人拥有独特的五行属性、核心机制、攻击模式和应对策略。敌人可以施加状态效果、拥有特殊的防御机制（如层数系统、弱点窗口）、并在特定条件下改变游戏规则。系统为战斗回合系统提供敌人AI决策和攻击执行能力，为敌人意图系统提供下一步行动的预测数据，同时为战斗UI系统提供敌人状态显示信息。

## Player Fantasy

玩家应该感受到**面对独特挑战的紧张感和破解难题的成就感**：

- **学习曲线**：初见敌人时的陌生感和逐渐理解其机制的顿悟
- **针对性策略**：发现"原来这个敌人怕火"、"应该优先清除层数"的战术规划
- **压迫感**：Boss敌人的强大气场和复杂机制带来的挑战感
- **文化沉浸**：通过敌人名称和机制（六淫、七情、巫术）感受中医/巫术文化氛围
- **应变能力**：面对改变游戏规则的敌人（如中邪改变连携规则）时的适应和调整

敌人不应该只是血量和攻击力的数值差异，而是**有性格、有故事、有独特行为模式的对手**，让玩家记住它们并期待再次交手（或避而远之）。

## Detailed Design

### Core Rules

#### 规则1: 敌人数据模型

#### 规则1: 敌人数据模型

```gdscript
class EnemyData extends Resource:
    @export var enemy_id: String                    # 唯一标识符
    @export var enemy_name: String                  # 显示名称
    @export var category: EnemyCategory             # 病因类别
    @export var element: Element                    # 五行属性
    @export var max_health: int                     # 最大生命值
    @export var base_damage: int                    # 基础攻击力
    @export var defense: int                        # 防御力
    @export var difficulty: int                     # 难度等级
    
    # 特殊机制
    @export var has_layer_mechanic: bool = false   # 是否有层数机制
    @export var layer_element: Element              # 层数对应五行
    @export var max_layers: int = 0                # 最大层数
    
    @export var has_weakness_window: bool = false  # 是否有弱点窗口
    @export var weakness_interval: int = 0         # 弱点暴露间隔
    @export var weakness_damage_bonus: float = 1.0 # 弱点时伤害加成
    
    @export var has_rule_change: bool = false      # 是否改变游戏规则
    @export var rule_change_type: RuleChangeType   # 规则改变类型
    
    # AI行为
    @export var attack_pattern: Array[EnemyAction]  # 攻击模式序列
    @export var special_abilities: Array[EnemyAbility] # 特殊能力
    
    # 表现
    @export var art_path: String                    # 敌人插图
    @export var description: String                 # 敌人描述

# 敌人类别枚举
enum EnemyCategory:
    EXTERNAL_SIX,    # 外感六淫
    INTERNAL_SEVEN,  # 七情内伤
    INTERNAL_DAMAGE, # 内伤病因
    WITCHCRAFT       # 巫术诅咒

# 规则改变类型
enum RuleChangeType:
    NONE,
    REVERSE_COMBO,       # 反向连携
    LIMIT_HAND_SIZE,     # 限制手牌
    LIMIT_QI,            # 限制气血上限
    COPY_PLAYER_CARDS,   # 复制玩家卡牌
    LIFE_LINK            # 生命绑定
```

#### 规则2: 敌人实例管理

```gdscript
class EnemyInstance extends Statusable:
    var enemy_data: EnemyData           # 敌人数据
    var current_health: int             # 当前生命值
    var current_layers: int = 0         # 当前层数（如果有）
    var is_weakness_exposed: bool = false  # 弱点是否暴露
    var weakness_turns_remaining: int = 0  # 弱点剩余回合
    var turn_count: int = 0             # 已行动回合数
    var action_index: int = 0           # 当前行动序列索引
    var active_statuses: Array[StatusInstance] # 状态效果
    
    # Statusable接口实现（与状态效果系统一致）
    func apply_status(status: StatusEffect, duration: int) -> StatusInstance:
        # 调用状态效果系统施加状态
        return StatusEffectSystem.apply_status(self, status, duration)
    
    func get_statuses() -> Array[StatusInstance]:
        return active_statuses
    
    func can_have_status(status: StatusEffect) -> bool:
        # 敌人是否可接受此状态（某些敌人免疫特定状态）
        return true  # 默认全部可接受
    
    func take_damage(amount: int, element: Element) -> int:
        """受到伤害，返回实际伤害值"""
        var actual_damage = amount
        
        # 检查层数机制
        if enemy_data.has_layer_mechanic:
            if element == enemy_data.layer_element:
                # 对应五行攻击减少层数
                remove_layers(1)
                if current_layers > 0:
                    # 层数未清完，伤害大幅降低
                    actual_damage = int(amount * 0.2)
            else:
                # 非对应五行攻击几乎无效
                actual_damage = int(amount * 0.1)
        
        # 检查弱点窗口
        if enemy_data.has_weakness_window and is_weakness_exposed:
            actual_damage = int(actual_damage * enemy_data.weakness_damage_bonus)
        
        # 应用防御
        actual_damage = max(actual_damage - enemy_data.defense, 1)
        
        # 扣除生命
        current_health -= actual_damage
        
        return actual_damage
    
    func remove_layers(count: int):
        """减少层数"""
        current_layers = max(current_layers - count, 0)
        if current_layers == 0:
            on_layers_cleared()
    
    func on_layers_cleared():
        """层数清零时的回调"""
        pass  # 可由具体敌人覆盖
    
    func update_weakness():
        """更新弱点状态"""
        if not enemy_data.has_weakness_window:
            return
            
        turn_count += 1
        
        if is_weakness_exposed:
            weakness_turns_remaining -= 1
            if weakness_turns_remaining <= 0:
                is_weakness_exposed = false
        else:
            if turn_count % enemy_data.weakness_interval == 0:
                is_weakness_exposed = true
                weakness_turns_remaining = 1  # 弱点持续1回合
```

#### 规则3: 敌人AI决策系统

```gdscript
class EnemyAction:
    """敌人行动定义"""
    @export var action_id: String
    @export var action_name: String
    @export var damage: int
    @export var effects: Array[CardEffect]    # 施加的效果
    @export var target_type: Target           # 目标类型
    @export var qi_cost: int = 0             # 行动消耗（如果有）
    @export var cooldown: int = 0            # 冷却回合数
    @export var priority: int = 0            # AI选择优先级

class EnemyAbility:
    """敌人特殊能力"""
    @export var ability_id: String
    @export var ability_name: String
    @export var trigger_condition: String    # 触发条件表达式
    @export var effect: CardEffect           # 能力效果
    @export var cooldown: int = 0            # 冷却回合
    @export var max_uses: int = -1           # 最大使用次数（-1无限）
    
    func can_use(context: BattleContext) -> bool:
        # 检查触发条件
        return evaluate_condition(trigger_condition, context)
    
    func to_action() -> EnemyAction:
        # 转换为EnemyAction执行
        return EnemyAction.new(ability_id, ability_name, 0, [effect], Target.PLAYER)
```

```gdscript
class EnemyAI:
    var enemy: EnemyInstance
    
    func decide_action(context: BattleContext) -> EnemyAction:
        """决定本回合行动"""
        # 检查是否有预设的攻击模式
        if enemy.enemy_data.attack_pattern.size() > 0:
            var action = enemy.enemy_data.attack_pattern[enemy.action_index]
            enemy.action_index = (enemy.action_index + 1) % enemy.enemy_data.attack_pattern.size()
            return action
        
        # 否则根据当前状态智能选择
        return select_action_intelligently(context)
    
    func select_action_intelligently(context: BattleContext) -> EnemyAction:
        """智能选择行动（可被具体敌人覆盖）"""
        # 基础实现：随机选择或按优先级
        var available_actions = get_available_actions()
        
        # 如果有特殊能力且条件满足，优先使用
        for ability in enemy.enemy_data.special_abilities:
            if ability.can_use(context):
                return ability.to_action()
        
        # 否则选择基础攻击
        return available_actions[randi() % available_actions.size()]
```

#### 规则4: 四大病因体系实现

**外感六淫（层数机制）**：
```gdscript
class ExternalSixEnemy extends EnemyInstance:
    func on_layers_cleared():
        # 层数清零后，敌人进入"虚弱"状态
        apply_status(StatusDatabase.get_status("weakened"), 2)
```

**七情内伤（debuff卡牌）**：
```gdscript
class InternalSevenEnemy extends EnemyInstance:
    func on_turn_start():
        # 给玩家手牌添加debuff卡牌
        var debuff_card = create_debuff_card()
        BattleSystem.add_card_to_player_hand(debuff_card)
```

**内伤病因（弱点窗口）**：
```gdscript
class InternalDamageEnemy extends EnemyInstance:
    func take_damage(amount: int, element: Element) -> int:
        if is_weakness_exposed:
            # 弱点时累积伤害
            accumulate_damage(amount)
        return super.take_damage(amount, element)
```

**巫术诅咒（规则改变）**：
```gdscript
class WitchcraftEnemy extends EnemyInstance:
    func on_combat_start():
        # 改变游戏规则
        match enemy_data.rule_change_type:
            RuleChangeType.REVERSE_COMBO:
                ComboSystem.set_reverse_mode(true)
            RuleChangeType.LIMIT_HAND_SIZE:
                DeckSystem.set_max_hand_size(5)
```

### States and Transitions

敌人在战斗中的状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Idle | 战斗开始 | 开始行动 | 等待玩家回合结束 |
| Active | 轮到敌人行动 | 行动完成 | 执行AI决策的攻击/能力 |
| Stunned | 受到定身效果 | 定身解除 | 跳过回合 |
| WeaknessExposed | 弱点窗口触发 | 弱点时间结束 | 受到的伤害翻倍 |
| LayersCleared | 层数清零 | 层数恢复（如果有） | 进入虚弱状态 |
| Dead | 生命值归零 | — | 被击败，掉落奖励 |

**状态转换流程**：
```
Idle → Active：玩家回合结束，轮到敌人
Active → Idle：敌人行动完成
Active → Stunned：受到定身效果
Stunned → Idle：定身解除，下回合正常行动
Idle/Active → WeaknessExposed：弱点窗口触发（内伤病因）
WeaknessExposed → Idle：弱点时间结束
Active → LayersCleared：层数清零（外感六淫）
LayersCleared → Idle：虚弱状态持续
Active/Idle → Dead：生命值归零
```

**层数状态管理**：
```
LayersActive(n) → LayersActive(n-1)：受到对应五行攻击
LayersActive(0) → LayersCleared：层数清零
LayersCleared → LayersActive(max)：恢复层数（某些敌人）
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 需要卡牌效果数据执行伤害计算 |
| **状态效果系统** | 双向依赖 | 敌人可以施加/受到状态，状态修改敌人属性 |
| **战斗回合系统** | 双向依赖 | 回合系统管理敌人回合，敌人AI决定行动 |
| **敌人意图系统** | 下游依赖 | 提供敌人下一步行动信息 |
| **战斗UI系统** | 下游依赖 | 提供敌人数据用于UI显示（生命、层数、弱点等） |
| **卡组构筑系统** | 双向依赖 | 七情内伤敌人修改玩家手牌 |
| **五行连携机制** | 双向依赖 | 敌人五行属性影响连携计算，层数机制依赖五行 |
| **存档系统** | 下游依赖 | 战斗中敌人状态需要保存（运行中存档） |

**关键接口定义**：

```gdscript
# 敌人数据系统提供的接口
class EnemyDataSystem:
    func get_enemy_data(enemy_id: String) -> EnemyData
    func create_enemy_instance(enemy_id: String, difficulty: int) -> EnemyInstance
    func get_enemies_by_category(category: EnemyCategory) -> Array[EnemyData]
    func get_enemies_by_element(element: Element) -> Array[EnemyData]
    
# 敌人实例对外提供
class EnemyInstance:
    func take_damage(amount: int, element: Element) -> int
    func heal(amount: int)
    func apply_status(status: StatusEffect, duration: int)
    func decide_action(context: BattleContext) -> EnemyAction
    func execute_action(action: EnemyAction)
    func get_intent() -> EnemyIntent
    func is_alive() -> bool
```

## Formulas

### 公式1: 实际伤害计算

```
# 基础伤害
base_damage = card_damage

# 层数机制影响
if has_layer_mechanic:
    if attack_element == layer_element:
        # 对应五行：正常伤害，层数-1
        actual_damage = base_damage
        if current_layers > 0:
            actual_damage = base_damage * layer_damage_multiplier
    else:
        # 非对应五行：伤害大幅降低
        actual_damage = base_damage * wrong_element_multiplier
else:
    actual_damage = base_damage

# 弱点窗口影响
if is_weakness_exposed:
    actual_damage = actual_damage * weakness_bonus

# 防御减免
actual_damage = max(actual_damage - defense, min_damage)

# 状态修改
actual_damage = actual_damage * damage_taken_modifier
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| layer_damage_multiplier | float | 0.2-1.0 | 层数未清完时的伤害系数 |
| wrong_element_multiplier | float | 0.1-0.3 | 非对应五行攻击的伤害系数 |
| weakness_bonus | float | 1.5-3.0 | 弱点暴露时的伤害加成 |
| min_damage | int | 1-5 | 最小伤害值 |
| damage_taken_modifier | float | 0.5-2.0 | 状态效果修改（脆弱/坚韧） |

### 公式2: 敌人难度缩放

```
scaled_health = base_health * (1 + difficulty * health_scaling)
scaled_damage = base_damage * (1 + difficulty * damage_scaling)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| difficulty | int | 0-5 | 难度等级 |
| health_scaling | float | 0.1-0.3 | 每级生命提升比例 |
| damage_scaling | float | 0.05-0.15 | 每级伤害提升比例 |

### 公式3: 弱点窗口暴露判定

```
is_weakness_exposed = (turn_count % weakness_interval == 0) and not already_exposed
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| turn_count | int | 1+ | 敌人已行动回合数 |
| weakness_interval | int | 2-5 | 弱点暴露间隔 |

### 公式4: 层数清除判定

```
new_layers = max(current_layers - cleared_amount, 0)
is_layers_cleared = (new_layers == 0)
```

**边界情况**：某些敌人层数清零后会自动恢复（重新获得层数）

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 敌人在行动前被击败 | 跳过敌人回合，立即结束战斗 | 防止无效行动 |
| 层数机制敌人受到多段伤害 | 每段伤害单独判定层数减少 | 多段攻击可以快速清层 |
| 弱点窗口期间敌人被眩晕 | 弱点时间继续倒计时 | 玩家获得更大优势 |
| 规则改变类敌人被击败 | 游戏规则立即恢复正常 | 防止永久改变 |
| 敌人同时有多个状态效果 | 按施加顺序依次触发 | 避免竞态条件 |
| 敌人伤害使玩家生命归零 | 触发游戏结束或继续（取决于设计） | 游戏流程控制 |
| 敌人行动被沉默阻止 | 执行默认攻击或跳过 | 沉默效果的核心作用 |
| Boss敌人有多个阶段 | 生命降到阈值时转换阶段，恢复部分生命 | 增加战斗复杂度 |
| 敌人AI无法决策（无可用行动） | 执行默认攻击 | 防止死锁 |
| 受到0伤害攻击 | 不触发任何受伤相关效果 | 免疫或闪避的正确行为 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 需要卡牌效果数据 |
| 状态效果系统 | 双向依赖 | 敌人施加/受到状态，状态修改敌人 |
| 战斗回合系统 | 双向依赖 | 回合系统管理敌人行动时机 |
| 敌人意图系统 | 下游依赖 | 提供敌人行动意图 |
| 战斗UI系统 | 被本系统依赖 | 显示敌人信息 |
| 卡组构筑系统 | 双向依赖 | 七情内伤敌人修改手牌 |
| 五行连携机制 | 双向依赖 | 五行属性影响连携和层数 |
| 存档系统 | 被本系统依赖 | 保存敌人状态 |

**关键接口契约**：

```gdscript
# 状态效果系统提供
class StatusEffectSystem:
    func apply_status(target: Statusable, status: StatusEffect, source: Node = null)
    
# 敌人需要实现
interface Statusable:
    func apply_status(status: StatusEffect, duration: int)
    func get_statuses() -> Array[StatusInstance]
    
# 敌人数据系统对外提供
class EnemyProvider:
    func create_enemy(enemy_id: String, difficulty: int) -> EnemyInstance
    func get_enemy_intent(enemy: EnemyInstance) -> EnemyIntent
    func process_enemy_turn(enemy: EnemyInstance)
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 层数清零伤害系数 | 20% | 10%-50% | 未清层时敌人更耐打 | 清层重要性降低 |
| 非对应五行伤害系数 | 10% | 5%-30% | 强制玩家使用对应五行 | 五行策略重要性降低 |
| 弱点伤害加成 | 100% | 50%-200% | 弱点窗口价值更高 | 弱点策略不重要 |
| 弱点暴露间隔 | 3回合 | 2-5回合 | 更少弱点机会 | 更多输出窗口 |
| 敌人防御值 | 0 | 0-10 | 敌人更耐打 | 更快速的战斗 |
| Boss阶段转换阈值 | 50%生命 | 30%-70% | 更快进入新阶段 | 更长的单阶段 |
| 难度缩放系数 | 20% | 10%-50% | 高难度更具挑战性 | 难度差异不明显 |
| AI决策随机性 | 20% | 0%-50% | 敌人行为更难预测 | 可学习的行为模式 |
| 最小伤害值 | 1 | 1-5 | 保证总有伤害 | 高防御敌人可能无敌 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 敌人数据正确加载和实例化
- [ ] 敌人生命值正确计算和更新
- [ ] 敌人伤害计算正确（考虑层数、弱点、防御）
- [ ] 层数机制正确工作（对应五行减少层数）
- [ ] 弱点窗口正确触发和结束
- [ ] 敌人AI正确决策和行动
- [ ] 敌人可以正确施加状态效果
- [ ] 敌人可以正确受到状态效果
- [ ] 规则改变类敌人正确改变游戏规则
- [ ] Boss多阶段转换正确触发
- [ ] 敌人死亡正确触发奖励和战斗结束
- [ ] 敌人意图正确显示（与实际行动一致）
- [ ] 系统响应时间<10ms

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| MVP需要多少种普通敌人？ | game-designer | 2025-04-10 | 暂定5种（每种病因至少1种） |
| 敌人AI是否需要机器学习？ | tech-lead | 2025-04-15 | 初步用规则AI，后期考虑ML |
| 敌人是否需要多种攻击模式？ | game-designer | 2025-04-10 | Boss有模式，普通敌人简单攻击 |
| 敌人 defeated 后的视觉表现？ | art-director | 2025-04-20 | 消失动画、粒子效果？ |
| 是否需要敌人图鉴系统？ | game-designer | 2025-04-15 | 元进度的一部分，记录已遇敌人 |
| Boss战是否需要特殊BGM？ | audio-director | 2025-04-20 | 增强战斗氛围 |
