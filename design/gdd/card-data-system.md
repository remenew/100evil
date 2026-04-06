# 卡牌数据系统 (Card Data System)

> **Status**: Approved
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、体系平等、连携爽感、文化韵味

---

## Overview

卡牌数据系统是百邪录的核心数据基础设施，负责定义、存储和提供所有卡牌的游戏数据。它规定了每张卡牌的属性结构（名称、类别、五行、气血消耗）、效果类型（伤害、治疗、护盾、抽牌、状态施加等）、连携触发条件（基于五行相生相克关系），以及特殊规则（如针对特定敌人类型的加成）。该系统采用数据驱动设计，所有卡牌配置存储为Godot Resource文件，支持运行时动态加载和扩展，为卡组构筑、战斗执行、五行连携计算等上层系统提供统一的数据接口。

## Player Fantasy

玩家应该感受到每一张卡牌都是一个有意义的决策工具，而非单纯的数字。当查看一张卡牌时，玩家能直观理解：

- 这张卡牌属于哪个体系（中医的稳重 vs 巫术的风险）
- 这张卡牌在五行链中的位置（能否延续或开启连携）
- 这张卡牌的特殊价值（对特定敌人的克制、独特的机制）

玩家应该感到卡牌数据是透明的、可信的——卡牌上写的效果就是实际会发生的效果，没有隐藏的复杂计算。这种透明感让玩家能够基于信息进行策略规划，从而获得智力上的掌控感。

## Detailed Design

### Core Rules

#### 规则1: 卡牌数据模型

每张卡牌由以下核心属性组成：

```gdscript
# CardData 资源结构
class_name CardData extends Resource

# 基础属性
@export var card_id: String                    # 唯一标识符
@export var card_name: String                  # 显示名称
@export var category: Category                 # 中医/巫术
@export var element: Element                   # 五行标签
@export var qi_cost: int                       # 气血消耗 (1-4)
@export var card_type: CardType               # 攻击/防御/辅助/特殊

# 效果定义
@export var base_effects: Array[CardEffect]   # 基础效果列表
@export var combo_effects: Array[CardEffect]  # 连携效果列表
@export var special_rules: Array[SpecialRule] # 特殊规则

# 表现属性
@export var flavor_text: String               # 风味描述
@export var art_path: String                  # 卡牌插图路径
```

#### 规则2: 效果类型系统

支持的效果类型：

| 效果类型 | 参数 | 说明 |
|---------|------|------|
| Damage | amount: int, target: Target | 造成伤害 |
| Heal | amount: int, target: Target | 恢复生命 |
| Shield | amount: int, target: Target | 获得护盾 |
| Draw | count: int | 抽牌 |
| ApplyStatus | status: StatusType, duration: int, target: Target | 施加状态 |
| RemoveStatus | status: StatusType, count: int, target: Target | 移除状态 |
| ModifyNext | effect_type: EffectType, modifier: float | 修改下张牌效果 |

#### 规则3: 五行标签系统

```gdscript
enum Element {
    METAL,      # 金
    WOOD,       # 木
    WATER,      # 水
    FIRE,       # 火
    EARTH,      # 土
    SPECIAL     # 特殊（无五行，如驱邪类）
}
```

五行相生链：金→水→木→火→土→金（循环）

#### 规则4: 双体系分类

```gdscript
enum Category {
    TRADITIONAL,    # 中医：针灸、汤药、推拿、拔罐
    SHAMANIC        # 巫术：符咒、祝由、驱邪
}
```

#### 规则5: 卡牌类型定义

```gdscript
enum CardType {
    ATTACK,         # 攻击：造成伤害
    DEFENSE,        # 防御：获得护盾、恢复生命
    SUPPORT,        # 辅助：抽牌、施加增益状态
    SPECIAL         # 特殊：独特机制、改变规则
}
```

#### 规则6: 目标类型定义

```gdscript
enum Target {
    SELF,           # 自己（玩家角色）
    ENEMY,          # 当前选中敌人
    ALL_ENEMIES,    # 所有敌人
    RANDOM_ENEMY,   # 随机敌人
    SELF_AND_ENEMY  # 自己和敌人（如双刃剑效果）
}
```

### States and Transitions

卡牌在运行时会有以下状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| InDeck | 游戏开始、洗牌后 | 抽牌时 | 卡牌在牌库中等待抽取 |
| InHand | 抽牌后 | 玩家打出、手牌超限、被丢弃 | 卡牌在手牌中可被选择使用 |
| Played | 玩家选择打出 | 效果执行完成 | 卡牌效果正在执行中 |
| Discarded | 手牌超限、特定效果 | 洗牌回到牌库 | 卡牌进入弃牌堆 |
| Exhausted | 打出消耗类卡牌 | 本局游戏结束 | 卡牌本局不再可用 |

**状态转换流程**：
1. InDeck → InHand：通过抽牌动作进入手牌
2. InHand → Played：玩家选择并打出卡牌
3. InHand → Discarded：手牌超过上限或特定效果强制弃牌
4. Played → Discarded：效果执行后进入弃牌堆（默认）
5. Played → Exhausted：消耗类卡牌（如祝由·血祭）直接消耗

### Interactions with Other Systems

卡牌数据系统与以下系统有交互：

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡组构筑系统** | 下游依赖 | 提供卡牌数据用于抽牌、手牌管理 |
| **状态效果系统** | 双向交互 | 卡牌施加/移除状态；状态可能修改卡牌效果 |
| **五行连携机制** | 下游依赖 | 提供五行标签用于连携计算 |
| **双治疗体系** | 下游依赖 | 提供类别标签用于体系判定 |
| **战斗回合系统** | 下游依赖 | 提供效果执行接口 |
| **元进度系统** | 上游依赖 | 需要卡牌的解锁状态 |

**关键接口定义**：

```gdscript
# 卡牌数据系统提供的接口
class CardDataSystem:
    func get_card_data(card_id: String) -> CardData
    func get_all_unlocked_cards() -> Array[CardData]
    func is_card_unlocked(card_id: String) -> bool
    
# 外部系统调用的接口
class CardEffectExecutor:
    func execute_effects(effects: Array[CardEffect], context: BattleContext)
```

**状态效果修改卡牌效果的机制**：

状态效果系统通过以下方式影响卡牌数据：

1. **ModifyNext效果类型**：卡牌可以打出ModifyNext效果，修改下一张卡牌的效果数值
   - 例如："下一张伤害卡牌效果+50%"
   - 实现方式：在BattleContext中存储modifier队列，下张牌执行前应用

2. **状态阻止卡牌打出**：某些状态（如"愤怒"）会强制改变卡牌的打出行为
   - 例如：强制在特定位置打出、改变目标
   - 实现方式：状态效果系统拦截卡牌打出请求，修改参数后传递

3. **动态效果计算**：卡牌效果数值在打出时根据当前状态动态计算
   - 例如："如果目标有寒邪，伤害翻倍"
   - 实现方式：CardEffect使用条件表达式，执行时查询BattleContext

## Formulas

### 公式1: 连携效果加成计算

```
final_damage = base_damage × (1 + combo_multiplier)
```

其中：
- base_damage: 卡牌基础伤害值
- combo_multiplier: 连携加成系数
  - 相生连携: +0.50 (50%)
  - 相克突破: 无视敌人防御百分比 (0.30-0.50)

| 变量 | 类型 | 范围 | 来源 | 说明 |
|------|------|------|------|------|
| base_damage | int | 5-50 | 卡牌数据 | 卡牌的基础伤害值 |
| combo_multiplier | float | 0.0-2.0 | 连携系统计算 | 根据五行关系计算 |

**预期输出范围**：5-150（考虑极端连携叠加）

### 公式2: 效果数值缩放

```
scaled_value = base_value × (1 + level_bonus × (player_level - 1))
```

其中：
- level_bonus: 每级提升百分比 (默认 0.05 = 5%)

| 变量 | 类型 | 范围 | 来源 | 说明 |
|------|------|------|------|------|
| base_value | int | 1-100 | 卡牌数据 | 效果的基础数值 |
| level_bonus | float | 0.02-0.10 | 全局配置 | 每级提升百分比 |
| player_level | int | 1-20 | 玩家进度 | 当前玩家等级 |

**预期输出范围**：基础值的 1.0-2.9 倍（20级时）

**边界情况**：当 player_level = 1 时，scaled_value = base_value

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 卡牌ID不存在 | 返回null并记录错误日志 | 防止游戏崩溃，便于调试 |
| 效果数值为负数 | 自动clamp到0 | 防止治疗变伤害等意外行为 |
| 连携效果叠加超过100% | 允许，但上限200% | 保留极限Combo的爽感，但防止无限增长 |
| SPECIAL五行参与连携 | 不参与相生相克，作为连携链断裂点 | 驱邪类卡牌的特殊性 |
| 卡牌数据文件损坏 | 加载备用默认卡牌，记录错误 | 保证游戏可运行 |
| 效果目标已死亡 | 效果取消，气血消耗返还 | 避免资源浪费 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 元进度系统 | 依赖本系统 | 需要卡牌的解锁状态数据 |
| 卡组构筑系统 | 被本系统依赖 | 使用卡牌数据进行抽牌和手牌管理 |
| 状态效果系统 | 双向依赖 | 卡牌施加状态，状态可能修改卡牌效果 |
| 五行连携机制 | 被本系统依赖 | 使用五行标签进行连携计算 |
| 双治疗体系 | 被本系统依赖 | 使用类别标签进行体系判定 |
| 战斗回合系统 | 被本系统依赖 | 调用效果执行接口 |

**关键接口契约**：

```gdscript
# 元进度系统期望的接口
interface Unlockable:
    func is_unlocked(card_id: String) -> bool
    func get_unlock_condition(card_id: String) -> UnlockCondition

# 本系统对外提供的接口
interface CardDataProvider:
    func get_card_data(card_id: String) -> CardData
    func get_cards_by_element(element: Element) -> Array[CardData]
    func get_cards_by_category(category: Category) -> Array[CardData]
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 相生连携加成 | 50% | 30%-100% | Combo更爽，策略深度降低 | Combo收益低，玩家不愿尝试 |
| 相克突破无视防御 | 40% | 20%-60% | 更容易破防，降低防御价值 | 破防困难，防御过强 |
| 效果数值上限 | 200% | 150%-300% | 极限Combo更刺激 | 天花板效应，Build同质化 |
| 气血消耗范围 | 1-4 | 1-6 | 更多策略层次 | 简单但可能单调 |
| 连携链长度上限 | 无限制 | 3-10张 | 鼓励超长Combo | 限制极端Build |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 可以正确加载并解析所有卡牌数据文件
- [ ] 卡牌效果执行结果与数据定义一致（误差<1%）
- [ ] 连携加成计算正确（测试金→水→木→火→土全链）
- [ ] 卡牌状态转换正确（InDeck→InHand→Played→Discarded）
- [ ] 损坏的卡牌数据不会导致游戏崩溃
- [ ] 解锁状态查询响应时间<10ms
- [ ] 所有卡牌数据可通过ID唯一访问，无重复或遗漏

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| MVP具体包含哪些20张卡牌？ | game-designer | 2025-04-10 | 待概念设计完成 |
| 卡牌数据文件格式（JSON vs TRES vs 自定义）？ | tech-lead | 2025-04-10 | 待技术评估 |
| 是否需要支持卡牌升级/强化系统？ | game-designer | 2025-04-15 | 待垂直切片阶段决定 |
| 卡牌插图规格和命名规范？ | art-director | 2025-04-20 | 待美术管线确定 |
