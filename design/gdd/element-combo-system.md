# 五行连携机制 (Element Combo System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、连携爽感、文化韵味

---

## Overview

五行连携机制是百邪录的核心爽点系统，将中医五行理论（金、木、水、火、土）融入卡牌战斗。系统追踪玩家在一回合内连续打出的卡牌五行属性，当相邻两张卡牌形成"相生"关系（如金→水）时触发连携加成，当形成"相克"关系（如火→金）时触发突破效果。系统为玩家提供发现和执行Combo的深度策略空间——玩家需要记忆五行相生链、规划出牌顺序、权衡即时收益与连携收益，是游戏"连携爽感"支柱的核心实现。系统与卡牌数据系统配合获取五行属性，与战斗回合系统集成在卡牌打出时计算连携，与状态效果系统联动（某些状态可影响连携效果）。

## Player Fantasy

玩家应该感受到**发现Combo的智力快感和执行连携的视觉/数值爽感**：

- **顿悟时刻**：突然发现"原来我可以这样连携"的顿悟感
- **规划成就感**：成功规划并执行一长串连携链的满足感
- **数字爽感**：看到连携触发时伤害数字爆炸增长的视觉冲击
- **节奏感**：打出连携时流畅的"啪啪啪"节奏
- **掌控感**：理解并运用五行规则的掌控感
- **高风险高回报**：选择"继续连携"还是"见好就收"的决策张力

连携应该是**即时的、强烈的、可预测的**——玩家知道打出这张牌会触发连携，看到明确的视觉反馈，感受到数值的显著提升。这种"我知道我会变强"的预期和"哇真的变强了"的反馈创造了核心的爽感循环。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 五行相生相克关系

```gdscript
# 五行枚举
enum Element {
    METAL,    # 金
    WOOD,     # 木
    WATER,    # 水
    FIRE,     # 火
    EARTH,    # 土
    SPECIAL   # 特殊（无五行，不参与连携）
}

# 相生关系：金→水→木→火→土→金
const GENERATING_CYCLE = {
    Element.METAL: Element.WATER,
    Element.WATER: Element.WOOD,
    Element.WOOD: Element.FIRE,
    Element.FIRE: Element.EARTH,
    Element.EARTH: Element.METAL
}

# 相克关系：金→木→土→水→火→金
const OVERCOMING_CYCLE = {
    Element.METAL: Element.WOOD,
    Element.WOOD: Element.EARTH,
    Element.EARTH: Element.WATER,
    Element.WATER: Element.FIRE,
    Element.FIRE: Element.METAL
}

func get_generating_element(element: Element) -> Element:
    """获取相生元素（我生）"""
    return GENERATING_CYCLE.get(element, Element.SPECIAL)

func get_overcoming_element(element: Element) -> Element:
    """获取相克元素（我克）"""
    return OVERCOMING_CYCLE.get(element, Element.SPECIAL)

func get_element_relationship(from: Element, to: Element) -> ElementRelationship:
    """判断两个五行之间的关系"""
    if from == Element.SPECIAL or to == Element.SPECIAL:
        return ElementRelationship.NEUTRAL
    
    if get_generating_element(from) == to:
        return ElementRelationship.GENERATING  # 相生：我生你
    elif get_generating_element(to) == from:
        return ElementRelationship.GENERATED_BY  # 被生：你生我
    elif get_overcoming_element(from) == to:
        return ElementRelationship.OVERCOMING  # 相克：我克你
    elif get_overcoming_element(to) == from:
        return ElementRelationship.OVERCOME_BY  # 被克：你克我
    else:
        return ElementRelationship.NEUTRAL  # 无关系

enum ElementRelationship:
    GENERATING,    # 相生（我生你）
    GENERATED_BY,  # 被生（你生我）
    OVERCOMING,    # 相克（我克你）
    OVERCOME_BY,   # 被克（你克我）
    NEUTRAL        # 无关系（相同或特殊）
```

#### 规则2: 连携追踪系统

```gdscript
class ElementComboSystem:
    var current_combo_chain: Array[Element]  # 当前连携链
    var last_played_element: Element = Element.SPECIAL  # 上一张牌的五行
    var current_combo_count: int = 0  # 当前连携数
    var max_combo_count: int = 0  # 本回合最高连携
    
    func on_card_played(card: CardInstance) -> ComboResult:
        """卡牌打出时调用，检查连携"""
        var element = card.data.element
        
        # 特殊五行不参与连携
        if element == Element.SPECIAL:
            reset_combo()
            return ComboResult.NO_COMBO
        
        # 检查与上一张牌的关系
        var relationship = get_element_relationship(last_played_element, element)
        
        var result = ComboResult.NO_COMBO
        var bonus_multiplier = 1.0
        
        match relationship:
            ElementRelationship.GENERATING:
                # 相生连携：上一张生这一张
                result = ComboResult.GENERATING_COMBO
                bonus_multiplier = get_generating_bonus()
                current_combo_count += 1
                current_combo_chain.append(element)
                
            ElementRelationship.OVERCOMING:
                # 相克突破：上一张克这一张
                result = ComboResult.OVERCOMING_BREAK
                bonus_multiplier = get_overcoming_bonus()
                reset_combo()  # 相克打破连携链
                
            _:
                # 无关系或相同，连携中断
                reset_combo()
                current_combo_chain.append(element)
        
        last_played_element = element
        max_combo_count = max(max_combo_count, current_combo_count)
        
        return ComboResultData.new(result, bonus_multiplier, current_combo_count)
    
    func reset_combo():
        """重置连携链"""
        current_combo_chain.clear()
        current_combo_count = 0
        last_played_element = Element.SPECIAL
    
    func on_turn_end():
        """回合结束时重置"""
        reset_combo()
        max_combo_count = 0
```

#### 规则3: 连携效果计算

```gdscript
    func get_generating_bonus() -> float:
        """获取相生连携加成"""
        # 基础加成
        var base_bonus = 1.5  # +50%
        
        # 连携链长度加成（可选）
        var chain_bonus = 1.0 + (current_combo_count * 0.1)  # 每层+10%
        
        return base_bonus * chain_bonus
    
    func get_overcoming_bonus() -> float:
        """获取相克突破加成"""
        # 相克效果：无视防御的百分比
        return 0.4  # 无视40%防御
    
    func apply_combo_to_card(card: CardInstance, combo_result: ComboResultData) -> CardEffect:
        """将连携效果应用到卡牌"""
        var modified_effect = card.data.base_effects.duplicate()
        
        match combo_result.result_type:
            ComboResult.GENERATING_COMBO:
                # 相生：效果增强
                for effect in modified_effect:
                    if effect is DamageEffect:
                        effect.amount = int(effect.amount * combo_result.multiplier)
                    elif effect is HealEffect:
                        effect.amount = int(effect.amount * combo_result.multiplier)
                    elif effect is ShieldEffect:
                        effect.amount = int(effect.amount * combo_result.multiplier)
                        
            ComboResult.OVERCOMING_BREAK:
                # 相克：无视部分防御
                for effect in modified_effect:
                    if effect is DamageEffect:
                        effect.defense_penetrate = combo_result.multiplier
        
        return modified_effect

enum ComboResult:
    NO_COMBO           # 无连携
    GENERATING_COMBO   # 相生连携
    OVERCOMING_BREAK   # 相克突破

class ComboResultData:
    var result_type: ComboResult
    var multiplier: float
    var combo_count: int
    
    func _init(type: ComboResult, mult: float, count: int):
        result_type = type
        multiplier = mult
        combo_count = count
```

#### 规则4: 连携视觉反馈

```gdscript
    func show_combo_feedback(result: ComboResultData, card: CardInstance):
        """显示连携视觉反馈"""
        match result.result_type:
            ComboResult.GENERATING_COMBO:
                # 相生连携特效
                VFXSystem.play_combo_effect(
                    card.position,
                    result.combo_count,
                    VFXType.GENERATING
                )
                
                # 显示连携数
                UI.show_combo_counter(result.combo_count)
                
                # 播放音效
                Audio.play_combo_sound(result.combo_count)
                
            ComboResult.OVERCOMING_BREAK:
                # 相克突破特效
                VFXSystem.play_break_effect(
                    card.position,
                    VFXType.OVERCOMING
                )
                
                # 播放突破音效
                Audio.play_break_sound()
                
            ComboResult.NO_COMBO:
                # 连携中断
                UI.hide_combo_counter()
```

#### 规则5: 连携链可视化

```gdscript
    func get_combo_chain_preview(hand: Array[CardInstance]) -> Dictionary:
        """预览手牌的可能连携链"""
        var previews = {}
        
        for card in hand:
            if card.data.element == Element.SPECIAL:
                continue
                
            var element = card.data.element
            var relationship = get_element_relationship(last_played_element, element)
            
            previews[card.card_id] = {
                "relationship": relationship,
                "would_trigger_combo": relationship == ElementRelationship.GENERATING,
                "would_break_combo": relationship == ElementRelationship.OVERCOMING,
                "projected_bonus": get_projected_bonus(relationship)
            }
        
        return previews
    
    func get_projected_bonus(relationship: ElementRelationship) -> float:
        """获取预计加成"""
        match relationship:
            ElementRelationship.GENERATING:
                return get_generating_bonus()
            ElementRelationship.OVERCOMING:
                return 1.0  # 相克不提供伤害加成，提供破防
            _:
                return 1.0
```

### States and Transitions

连携系统的状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| NoCombo | 回合开始或连携中断 | 打出相生牌 | 无连携状态，等待连携开始 |
| ComboActive | 打出相生牌 | 连携中断或相克 | 连携进行中，累积连携数 |
| BreakActive | 打出相克牌 | 下一张牌 | 突破状态，无视防御 |
| ChainBroken | 打出非相生牌 | 打出相生牌 | 连携中断，重新开始计数 |

**状态转换流程**：
```
NoCombo → ComboActive：打出相生牌（上一张生这一张）
ComboActive → ComboActive：继续打出相生牌（连携链延长）
ComboActive → BreakActive：打出相克牌（上一张克这一张）
ComboActive → ChainBroken：打出无关系牌（连携中断）
BreakActive → ChainBroken：下一张牌（突破只生效一次）
ChainBroken → ComboActive：打出相生牌（重新开始连携）
ChainBroken → NoCombo：回合结束
ComboActive → NoCombo：回合结束
```

**连携链长度管理**：
```
ChainLength(0) → ChainLength(1)：第一次相生连携
ChainLength(n) → ChainLength(n+1)：继续相生连携
ChainLength(n) → ChainLength(0)：连携中断（相克或无关系）
```

**五行关系判定流程**：
```
打出卡牌 → 获取五行 → 与上一张比较 → 判定关系
  → 相生：连携加成
  → 相克：突破效果
  → 其他：连携中断
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 获取卡牌的五行属性 |
| **战斗回合系统** | 下游依赖 | 回合系统调用连携检查，连携系统返回加成结果 |
| **状态效果系统** | 双向依赖 | 状态可以修改连携效果（如"混乱"改变五行关系），连携效果可以触发状态 |
| **敌人数据系统** | 下游依赖 | 敌人五行属性影响连携策略 |
| **战斗UI系统** | 下游依赖 | 显示连携计数、连携链、预计加成 |
| **动画系统** | 下游依赖 | 触发连携特效、五行光效 |
| **音效系统** | 下游依赖 | 播放连携音效 |

**关键接口定义**：

```gdscript
# 五行连携系统提供的接口
class ElementComboSystem:
    func on_card_played(card: CardInstance) -> ComboResultData
    func get_element_relationship(from: Element, to: Element) -> ElementRelationship
    func get_combo_chain_preview(hand: Array[CardInstance]) -> Dictionary
    func get_current_combo_count() -> int
    func get_last_element() -> Element
    func reset_combo()
    func on_turn_end()
    
# 外部系统调用的接口
class ComboProvider:
    func would_trigger_combo(element: Element) -> bool
    func get_projected_bonus(element: Element) -> float
    func get_current_chain() -> Array[Element]
```

## Formulas

### 公式1: 相生连携伤害加成

```
final_damage = base_damage × combo_multiplier

combo_multiplier = base_generating_bonus × chain_bonus
combo_multiplier = 1.5 × (1 + combo_count × 0.1)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| base_damage | int | 5-100 | 卡牌基础伤害 |
| base_generating_bonus | float | 1.5 | 基础相生加成（50%） |
| chain_bonus | float | 1.0-2.0 | 连携链长度加成 |
| combo_count | int | 0-10 | 当前连携数 |
| combo_multiplier | float | 1.0-3.0 | 最终加成系数 |

**示例**：
- 第1连携：1.5 × (1 + 1×0.1) = 1.65 → +65%
- 第2连携：1.5 × (1 + 2×0.1) = 1.80 → +80%
- 第3连携：1.5 × (1 + 3×0.1) = 1.95 → +95%

### 公式2: 相克突破防御穿透

```
defense_ignored = enemy_defense × overcoming_rate
defense_ignored = enemy_defense × 0.4

actual_damage = max(damage - (enemy_defense - defense_ignored), min_damage)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| enemy_defense | int | 0-10 | 敌人防御值 |
| overcoming_rate | float | 0.4 | 防御无视比例 |
| defense_ignored | float | 0-4 | 无视的防御值 |

### 公式3: 五行关系判定

```
if element_to == GENERATING_CYCLE[element_from]:
    relationship = GENERATING  # 相生
elif element_to == OVERCOMING_CYCLE[element_from]:
    relationship = OVERCOMING  # 相克
else:
    relationship = NEUTRAL  # 无关系
```

### 公式4: 连携链长度限制

```
max_chain_bonus = 2.0  # 最大100%额外加成
effective_combo_count = min(combo_count, 10)  # 最大10层
chain_bonus = 1.0 + (effective_combo_count × 0.1)
```

**说明**：防止连携链过长导致伤害爆炸

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 特殊五行卡牌（无属性） | 不参与连携，中断当前连携链 | 特殊卡牌的设计意图 |
| 连续打出相同五行 | 连携中断（相生需要不同元素） | 五行相生的定义 |
| 连携加成超过上限 | Clamp到最大加成（200%） | 防止数值爆炸 |
| 多张卡牌同时打出（如果有） | 按顺序处理，每张独立判定连携 | 保持逻辑一致性 |
| 敌人死亡后的连携 | 继续计算，直到所有效果执行完 | 效果应该完整 |
| 回合结束时仍有连携 | 连携重置，不保留到下一回合 | Roguelike设计原则 |
| 状态效果改变五行关系 | 使用修改后的关系判定 | 状态系统的权威性 |
| 被沉默的卡牌打出 | 正常计算连携（连携是独立系统） | 沉默只影响效果 |
| 玩家手牌无对应五行 | 无法继续连携，等待下一回合 | 策略的一部分 |
| 相克突破时伤害为0 | 显示突破效果，但伤害仍为0 | 突破不增加伤害，只破防 |
| 连携数显示超过10 | 显示"10+"或特殊图标 | UI清晰性 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 获取卡牌五行属性 |
| 战斗回合系统 | 下游依赖 | 回合系统调用连携检查 |
| 状态效果系统 | 双向依赖 | 状态可修改连携规则 |
| 敌人数据系统 | 下游依赖 | 敌人五行属性影响策略 |
| 战斗UI系统 | 下游依赖 | 显示连携信息 |
| 动画系统 | 下游依赖 | 播放连携特效 |
| 音效系统 | 下游依赖 | 播放连携音效 |

**关键接口契约**：

```gdscript
# 卡牌数据系统提供
class CardData:
    @export var element: Element  # 五行属性
    
# 五行连携系统对外提供
class ComboProvider:
    func on_card_played(card: CardInstance) -> ComboResultData
    func get_current_combo_count() -> int
    func get_projected_bonus(element: Element) -> float
    func reset_combo()
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 相生基础加成 | 50% | 30%-100% | 连携更爽，但可能过于强力 | 连携收益降低，玩家不愿尝试 |
| 相生链长度加成 | 10%每层 | 0%-20% | 鼓励长连携 | 短连携和长连携差异小 |
| 相克防御穿透 | 40% | 20%-80% | 突破更强，防御价值降低 | 突破收益低，防御过强 |
| 最大连携层数 | 10层 | 5-20层 | 极限连携更爽 | 限制Build多样性 |
| 连携链显示上限 | 5张 | 3-10张 | 更清晰的连携预览 | 更简洁的UI |
| 连携动画速度 | 0.5秒 | 0.2-1.0秒 | 更震撼的视觉 | 更快游戏节奏 |
| 相生音效强度 | 中等 | 低-高 | 更强反馈 | 更低调 |
| 相克是否中断连携 | 是 | 是/否 | 策略选择（是=高风险） | 简单玩法（否=持续连携） |
| 特殊卡牌处理 | 中断 | 中断/忽略 | 严格连携规则 | 宽松连携规则 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 五行相生关系正确判定（金→水→木→火→土→金）
- [ ] 五行相克关系正确判定（金→木→土→水→火→金）
- [ ] 相生连携正确触发（+50%基础加成）
- [ ] 相克突破正确触发（无视40%防御）
- [ ] 连携链长度正确计算和显示
- [ ] 连携加成正确应用到卡牌效果
- [ ] 相克突破正确应用到防御计算
- [ ] 特殊五行卡牌不参与连携
- [ ] 回合结束时连携正确重置
- [ ] 连携视觉特效正确触发
- [ ] 连携音效正确播放
- [ ] 连携UI正确显示（计数、链、预计加成）
- [ ] 系统响应时间<5ms

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 连携效果是否包括治疗和护盾？ | game-designer | 2025-04-10 | 目前设计是，需要确认 |
| 是否有卡牌可以"刷新"连携而不中断？ | game-designer | 2025-04-10 | 如"万能"五行卡牌？ |
| 是否需要连携教学关卡？ | game-designer | 2025-04-10 | MVP必须包含 |
| 相克突破是否保留连携数？ | game-designer | 2025-04-10 | 目前设计不保留，确认？ |
| 连携UI显示多少张卡牌？ | ux-designer | 2025-04-15 | 设计建议5张 |
| 连携失败（中断）是否有反馈？ | game-designer | 2025-04-10 | 微弱音效或动画提示 |
