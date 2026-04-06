# 双治疗体系 (Dual Healing System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 体系平等、策略深度、文化韵味

---

## Overview

双治疗体系是百邪录的核心卡牌分类系统，将治疗卡牌分为中医和巫术两大平行体系。中医体系强调稳定、持续的治疗和防御（针灸、汤药、推拿、拔罐），适合稳健打法；巫术体系强调爆发、特殊效果和高风险高回报（符咒、祝由、驱邪），适合激进打法。系统通过差异化的卡牌设计、体系特色机制和互补的战术定位，确保两种体系各有优势，没有"唯一最优解"。玩家可以自由选择专精某一体系，也可以混搭两种体系创造独特策略。系统与卡牌数据系统集成（通过Category标签），为卡组构筑系统提供体系分类，为商店系统提供体系筛选，是游戏"体系平等"支柱的核心实现。

## Player Fantasy

玩家应该感受到**选择的自由度和风格的独特性**：

- **中医流派**：像真正的医者一样稳健治疗，持续恢复，稳扎稳打，享受"慢慢磨死敌人"的安全感
- **巫术流派**：像神秘的巫师一样追求爆发，高风险高回报，享受"一击必杀"的刺激感
- **混搭创新**：发现"中医起手铺垫+巫术收尾爆发"的独门秘籍的成就感
- **文化认同**：通过选择的体系表达个人偏好（"我是传统派"或"我喜欢冒险"）
- **战术多样**：面对不同敌人时切换策略的灵活感

玩家不应该感到"必须选中医"或"必须选巫术"，而是感到**"两个都有用，取决于我怎么玩"**。每次卡组构筑都是一次风格声明，每次战斗都是一次战术验证。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 体系分类定义

```gdscript
enum HealingCategory:
    TRADITIONAL,    # 中医：稳定、持续、低风险
    SHAMANIC        # 巫术：爆发、特殊、高风险

class DualHealingSystem:
    # 体系特色配置
    const SYSTEM_TRAITS = {
        HealingCategory.TRADITIONAL: {
            "stability": 0.8,           # 稳定性系数
            "sustainability": 0.9,      # 持续性系数
            "burst_potential": 0.4,     # 爆发潜力
            "risk_level": 0.2,          # 风险等级
            "special_mechanics": ["regeneration", "prevention", "harmony"]
        },
        HealingCategory.SHAMANIC: {
            "stability": 0.3,
            "sustainability": 0.4,
            "burst_potential": 0.9,
            "risk_level": 0.8,
            "special_mechanics": ["sacrifice", "curse", "transformation"]
        }
    }
    
    func get_system_trait(category: HealingCategory, trait: String) -> float:
        return SYSTEM_TRAITS[category].get(trait, 0.5)
```

#### 规则2: 中医体系特色（Traditional）

**子类别**：
- **针灸**：精准打击，针对特定病症，中等伤害，低消耗
- **汤药**：持续恢复，状态管理，低伤害但有持续效果
- **推拿**：防御护盾，减伤，保护性效果
- **拔罐/刮痧**：爆发但需准备，需要前置条件

**体系机制**：
```gdscript
# 中医特色：调和
class TraditionalMechanic:
    var harmony_stacks: int = 0  # 调和层数
    
    func on_traditional_card_played(card: CardInstance):
        # 打出中医卡牌积累调和
        harmony_stacks += 1
        
        # 调和效果：每3层恢复1点气血
        if harmony_stacks >= 3:
            heal(1)
            harmony_stacks = 0
    
    func get_traditional_bonus() -> float:
        # 连续打出中医卡牌有小幅加成
        return 1.0 + (harmony_stacks * 0.05)  # 每层+5%
```

#### 规则3: 巫术体系特色（Shamanic）

**子类别**：
- **符咒**：控制效果、特殊机制、改变规则
- **祝由**：高风险高回报、消耗自身资源、一次性强力效果
- **驱邪**：对特定敌人类型（巫术诅咒）特攻

**体系机制**：
```gdscript
# 巫术特色：代价
class ShamanicMechanic:
    var corruption_level: int = 0  # 腐蚀等级（副作用累积）
    
    func on_shamanic_card_played(card: CardInstance):
        # 巫术卡牌可能有副作用
        if card.data.has_side_effect:
            apply_side_effect(card.data.side_effect)
            corruption_level += 1
    
    func get_shamanic_bonus() -> float:
        # 腐蚀越高，巫术效果越强（危险与力量并存）
        return 1.0 + (corruption_level * 0.1)  # 每层+10%
    
    func cleanse_corruption():
        # 特定卡牌或休息可以清除腐蚀
        corruption_level = max(corruption_level - 1, 0)
```

#### 规则4: 双体系平衡机制

**互补设计**：
```gdscript
# 某些敌人对特定体系有抗性
class EnemyResistance:
    var traditional_resistance: float = 0.0  # 中医抗性（0-1）
    var shamanic_resistance: float = 0.0     # 巫术抗性（0-1）
    
    func calculate_damage_incoming(damage: int, category: HealingCategory) -> int:
        match category:
            HealingCategory.TRADITIONAL:
                return int(damage * (1.0 - traditional_resistance))
            HealingCategory.SHAMANIC:
                return int(damage * (1.0 - shamanic_resistance))
```

**跨体系配合**：
```gdscript
# 鼓励混搭的设计
class CrossSystemBonus:
    func check_cross_system_bonus(last_category: HealingCategory, 
                                   current_category: HealingCategory) -> float:
        if last_category != current_category:
            # 切换体系有小幅奖励
            return 1.1  # +10%
        return 1.0
```

#### 规则5: 体系识别和UI

```gdscript
# 卡牌视觉标识
class SystemVisualIdentifier:
    func get_system_icon(category: HealingCategory) -> String:
        match category:
            HealingCategory.TRADITIONAL:
                return "🌿"  # 草药图标
            HealingCategory.SHAMANIC:
                return "🔮"  # 水晶/符咒图标
    
    func get_system_color(category: HealingCategory) -> Color:
        match category:
            HealingCategory.TRADITIONAL:
                return Color(0.2, 0.6, 0.3)  # 绿色（自然）
            HealingCategory.SHAMANIC:
                return Color(0.6, 0.2, 0.6)  # 紫色（神秘）
```

### States and Transitions

双治疗体系主要追踪玩家在战斗中的体系偏好状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Balanced | 未明显偏向任一体系 | 连续打出3张同体系卡牌 | 无特殊加成 |
| TraditionalFocus | 连续打出3+张中医卡牌 | 打出巫术卡牌 | 中医效果+10%，巫术效果-5% |
| ShamanicFocus | 连续打出3+张巫术卡牌 | 打出中医卡牌 | 巫术效果+10%，中医效果-5% |
| Hybrid | 交替打出两种体系卡牌 | 连续打出3张同体系卡牌 | 切换体系时+15%首卡加成 |

**状态转换流程**：
```
Balanced → TraditionalFocus：连续打出3张中医卡牌
Balanced → ShamanicFocus：连续打出3张巫术卡牌
Balanced → Hybrid：交替打出两种体系（如中医→巫术→中医）

TraditionalFocus → Balanced：打出巫术卡牌打破专注
TraditionalFocus → Hybrid：打出巫术卡牌后继续交替

ShamanicFocus → Balanced：打出中医卡牌打破专注
ShamanicFocus → Hybrid：打出中医卡牌后继续交替

Hybrid → TraditionalFocus：连续打出3张中医卡牌
Hybrid → ShamanicFocus：连续打出3张巫术卡牌
Hybrid → Balanced：停止交替，随机出牌
```

**调和层数管理（中医）**：
```
Harmony(0) → Harmony(1) → Harmony(2) → Harmony(3)
                                          ↓
                                    触发回血，重置为0
```

**腐蚀等级管理（巫术）**：
```
Corruption(0) ←→ Corruption(1) ←→ Corruption(2) ←→ Corruption(n)
      ↑（净化）              ↑（净化）              ↑（继续累积）
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 获取卡牌的Category标签（中医/巫术） |
| **卡组构筑系统** | 双向依赖 | 卡组系统查询体系构成，本系统提供体系加成 |
| **商店系统** | 下游依赖 | 商店可按体系筛选卡牌 |
| **战斗回合系统** | 下游依赖 | 回合系统通知卡牌打出，本系统计算体系加成 |
| **敌人数据系统** | 下游依赖 | 敌人可能有体系抗性 |
| **战斗UI系统** | 下游依赖 | 显示当前体系专注状态和调和/腐蚀层数 |
| **状态效果系统** | 双向依赖 | 状态可能影响体系效果，体系机制产生状态 |

**关键接口定义**：

```gdscript
# 双治疗体系提供的接口
class DualHealingSystem:
    func get_card_category(card: CardInstance) -> HealingCategory
    func on_card_played(card: CardInstance) -> SystemBonus
    func get_current_focus() -> FocusState
    func get_harmony_stacks() -> int           # 中医调和层数
    func get_corruption_level() -> int         # 巫术腐蚀等级
    func get_system_bonus(category: HealingCategory) -> float
    func cleanse_corruption()
    
# 外部系统调用的接口
class SystemProvider:
    func get_tradition_bonus() -> float
    func get_shamanic_bonus() -> float
    func is_traditional_focus() -> bool
    func is_shamanic_focus() -> bool
```

## Formulas

### 公式1: 体系专注加成

```
focus_bonus = base_bonus + focus_stacks * stack_multiplier

# 中医专注
traditional_focus_bonus = 1.0 + traditional_stacks * 0.1  # 每层+10%

# 巫术专注  
shamanic_focus_bonus = 1.0 + shamanic_stacks * 0.1

# 专注衰减（打出其他体系卡牌时）
new_stacks = max(current_stacks - decay_amount, 0)
decay_amount = 2  # 打出异体系卡牌时减少2层
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| focus_stacks | int | 0-10 | 专注层数 |
| stack_multiplier | float | 0.05-0.15 | 每层加成比例 |
| decay_amount | int | 1-3 | 专注衰减量 |

### 公式2: 调和效果（中医）

```
harmony_heal = base_harmony_heal + bonus_per_stack * harmony_stacks
harmony_heal = 1 + 0 * harmony_stacks  # 固定恢复1点

trigger_heal = (harmony_stacks >= 3)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| harmony_stacks | int | 0-3 | 调和层数，3层触发 |
| base_harmony_heal | int | 1 | 基础恢复量 |

### 公式3: 腐蚀加成（巫术）

```
corruption_bonus = 1.0 + corruption_level * 0.1  # 每层+10%

# 副作用概率
side_effect_chance = base_chance + corruption_level * 0.05
side_effect_chance = 0.2 + corruption_level * 0.05  # 基础20%，每层+5%
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| corruption_level | int | 0-5 | 腐蚀等级 |
| side_effect_chance | float | 0.2-0.45 | 副作用触发概率 |

### 公式4: 跨体系切换奖励

```
switch_bonus = 1.15  # +15%

# 适用条件：上一张卡牌体系 ≠ 当前卡牌体系
is_switch = (last_category != current_category)
```

### 公式5: 敌人抗性计算

```
actual_damage = base_damage * (1.0 - resistance)

# 抗性示例
normal_enemy_resistance = 0.0
resistant_enemy_resistance = 0.3  # 30%抗性
immune_enemy_resistance = 0.8     # 80%抗性（非完全免疫）
```

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 玩家卡组全是中医卡牌 | 中医专注最大化，但遇到中医抗性敌人时困难 | 专精的代价 |
| 玩家卡组全是巫术卡牌 | 腐蚀快速累积，高风险高回报 | 专精的风险 |
| 调和层数3层时满血 | 治疗溢出浪费，只触发调和效果 | 资源管理 |
| 腐蚀等级达到上限 | 不再增加，但副作用概率继续上升 | 防止无限累积 |
| 敌人对双体系都有抗性 | 选择抗性较低的一系，或混搭突破 | 策略选择 |
| 特殊卡牌无体系标签 | 不影响专注层数，不触发体系机制 | 特殊设计 |
| 战斗中无法打出任何卡牌 | 体系机制不触发，等待下一回合 | 无行动不触发 |
| 同时打出多张卡牌（如果有） | 按顺序处理，每张独立计算体系 | 保持逻辑 |
| 商店中没有玩家想要的体系卡牌 | 刷新商店或接受随机性 | Roguelike元素 |
| 体系加成使伤害为负数 | Clamp到0或最小伤害值 | 防止异常 |
| 切换体系奖励与专注冲突 | 优先计算切换奖励，然后更新专注 | 避免重复加成 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 获取卡牌的Category标签 |
| 卡组构筑系统 | 双向依赖 | 卡组构成影响体系状态 |
| 商店系统 | 下游依赖 | 按体系筛选和展示卡牌 |
| 战斗回合系统 | 下游依赖 | 卡牌打出时触发体系机制 |
| 敌人数据系统 | 下游依赖 | 敌人可能有体系抗性 |
| 战斗UI系统 | 下游依赖 | 显示体系状态和层数 |
| 状态效果系统 | 双向依赖 | 体系机制产生状态，状态影响体系 |

**关键接口契约**：

```gdscript
# 卡牌数据系统提供
class CardData:
    @export var category: HealingCategory  # TRADITIONAL or SHAMANIC
    
# 双治疗体系对外提供
class SystemProvider:
    func get_current_focus() -> FocusState
    func get_system_bonus(category: HealingCategory) -> float
    func get_harmony_stacks() -> int
    func get_corruption_level() -> int
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 专注层数上限 | 10层 | 5-20层 | 更极端的专精加成 | 专精收益上限 |
| 专注加成每层 | 10% | 5%-20% | 专精收益更高 | 专精收益更低 |
| 专注衰减量 | 2层 | 1-5层 | 更难维持专注 | 专注更容易维持 |
| 调和触发层数 | 3层 | 2-5层 | 更频繁的治疗 | 更慢的治疗 |
| 调和恢复量 | 1点 | 1-5点 | 更强的恢复 | 更弱的恢复 |
| 腐蚀上限 | 5层 | 3-10层 | 更高的风险上限 | 更低的风险 |
| 腐蚀每层加成 | 10% | 5%-20% | 更高的风险回报 | 更低的风险回报 |
| 切换体系奖励 | 15% | 5%-25% | 更鼓励混搭 | 混搭收益低 |
| 敌人抗性范围 | 0-30% | 0-50% | 更强的敌人克制 | 更弱的敌人克制 |
| 中医卡牌占比 | 60% | 40%-80% | 更稳健的游戏环境 | 更激进的游戏环境 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 中医和巫术卡牌正确分类
- [ ] 体系专注状态正确计算和更新
- [ ] 中医调和层数正确累积和触发
- [ ] 巫术腐蚀等级正确累积和效果应用
- [ ] 体系加成正确应用到卡牌效果
- [ ] 切换体系奖励正确计算
- [ ] 敌人体系抗性正确生效
- [ ] 体系状态正确显示在UI上
- [ ] 腐蚀净化机制正确工作
- [ ] 双体系平衡性符合设计目标（胜率差异<10%）
- [ ] 混搭策略有可行性（不弱于纯体系>20%）
- [ ] 系统响应时间<5ms

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| MVP中中医和巫术卡牌比例？ | game-designer | 2025-04-10 | 暂定60:40（中医略多） |
| 是否有纯体系专属强力卡牌？ | game-designer | 2025-04-10 | 有，但需要跨体系卡牌配合 |
| 调和/腐蚀层数是否跨战斗保留？ | game-designer | 2025-04-10 | 不保留，每场战斗独立 |
| 是否有手段查看敌人抗性？ | game-designer | 2025-04-15 | 通过敌人意图系统显示 |
| 体系平衡性如何测试？ | game-designer | 2025-04-20 | 自动化测试+人工体验 |
| 是否需要体系专属遗物？ | game-designer | 2025-04-15 | 垂直切片阶段添加 |
