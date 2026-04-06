# 卡组构筑系统 (Deck Building System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、体系平等、连携爽感

---

## Overview

卡组构筑系统是百邪录的核心玩法系统，负责管理玩家在一次Roguelike运行中的卡牌集合。系统处理牌库（Deck）、手牌（Hand）、弃牌堆（Discard Pile）和消耗堆（Exhaust Pile）四个区域，实现抽牌、洗牌、弃牌、卡牌奖励添加等核心机制。玩家通过战斗奖励、商店购买、事件选择等方式不断构筑和优化自己的卡组，这是Roguelike体验的核心循环。系统与卡牌数据系统紧密配合，为战斗回合系统提供可用的卡牌资源。

## Player Fantasy

玩家应该感受到**构筑的成就感和牌库掌控感**：

- **构筑乐趣**：看到卡组从薄弱的基础牌逐渐成长为强大的Combo引擎
- **抽牌期待**：每次抽牌时对"下一张会是什么"的期待和惊喜
- **精简决策**：决定移除哪张卡牌以优化牌库的紧张感（"这张牌曾经帮过我，但现在..."）
- **Combo就绪**：当关键卡牌同时在手时的兴奋感（"就是现在！"）
- **牌库理解**：逐渐理解自己构筑的牌库特性（高抽牌、高爆发、控制型等）

玩家应该感到卡组是**自己的创造物**，而非随机分配。每张加入或移除的卡牌都是个人策略选择的体现。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 卡牌区域定义

系统管理四个卡牌区域：

```gdscript
class DeckBuildingSystem:
    var deck: Array[CardInstance]           # 牌库：未抽到的卡牌
    var hand: Array[CardInstance]           # 手牌：当前可用的卡牌
    var discard_pile: Array[CardInstance]   # 弃牌堆：已使用的卡牌
    var exhaust_pile: Array[CardInstance]   # 消耗堆：本局不再可用的卡牌
    var max_hand_size: int = 10             # 手牌上限
```

**区域说明**：
- **牌库（Deck）**：游戏开始时洗牌，抽牌从此区域取出
- **手牌（Hand）**：玩家当前可以打出的卡牌
- **弃牌堆（Discard Pile）**：打出的卡牌进入此处，牌库空时洗牌回到牌库
- **消耗堆（Exhaust Pile）**：被消耗的卡牌（如祝由类卡牌），本局不再使用

#### 规则2: 抽牌机制

```gdscript
func draw_cards(count: int) -> Array[CardInstance]:
    var drawn: Array[CardInstance] = []
    
    for i in range(count):
        # 检查手牌上限
        if hand.size() >= max_hand_size:
            break
            
        # 牌库为空时洗牌
        if deck.is_empty():
            if discard_pile.is_empty():
                break  # 无牌可抽
            shuffle_discard_into_deck()
            
        # 从牌库顶部抽牌
        var card = deck.pop_front()
        hand.append(card)
        drawn.append(card)
        
    return drawn
```

#### 规则3: 卡牌打出与弃置

```gdscript
func play_card(card: CardInstance, target = null) -> bool:
    # 检查手牌中是否存在
    if not hand.has(card):
        return false
        
    # 移除手牌
    hand.erase(card)
    
    # 根据卡牌类型进入不同区域
    if card.data.is_exhaustible:
        exhaust_pile.append(card)
        card.state = CardState.EXHAUSTED
    else:
        discard_pile.append(card)
        card.state = CardState.DISCARDED
        
    return true

func discard_card(card: CardInstance):
    hand.erase(card)
    discard_pile.append(card)
    card.state = CardState.DISCARDED
```

#### 规则4: 卡组构筑（添加/移除卡牌）

```gdscript
func add_card_to_deck(card_data: CardData, location: AddLocation = AddLocation.DECK_BOTTOM):
    var card = CardInstance.new(card_data)
    
    match location:
        AddLocation.DECK_TOP:
            deck.push_front(card)
        AddLocation.DECK_BOTTOM:
            deck.append(card)
        AddLocation.DECK_RANDOM:
            deck.insert(randi() % (deck.size() + 1), card)
        AddLocation.HAND:
            if hand.size() < max_hand_size:
                hand.append(card)
            else:
                deck.append(card)

func remove_card_from_deck(card: CardInstance):
    # 可以从牌库或弃牌堆移除
    if deck.has(card):
        deck.erase(card)
    elif discard_pile.has(card):
        discard_pile.erase(card)
    # 不能从手牌直接移除（需要先打出或丢弃）
```

#### 规则5: 战斗开始时初始化

```gdscript
func initialize_combat():
    # 将所有卡牌移回牌库
    deck.append_array(hand)
    deck.append_array(discard_pile)
    hand.clear()
    discard_pile.clear()
    
    # 洗牌
    deck.shuffle()
    
    # 初始抽牌（通常是5张）
    draw_cards(5)
```

### States and Transitions

卡牌实例的状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| InDeck | 卡牌加入牌库 | 抽牌时 | 在牌库中等待被抽取 |
| InHand | 抽牌后 | 打出、弃置 | 在手牌中可被选择使用 |
| Discarded | 卡牌打出后、主动弃置 | 牌库空时洗牌 | 在弃牌堆中，可被洗回牌库 |
| Exhausted | 消耗类卡牌打出 | 本局结束 | 本局不再可用 |

**状态转换流程**：
```
# 标准流程
InDeck → InHand (抽牌) → Discarded (打出) → InDeck (洗牌)

# 消耗类卡牌
InDeck → InHand (抽牌) → Exhausted (打出) → [本局不再使用]

# 手牌超限
InDeck → InHand (抽牌) → Discarded (手牌超限强制弃置)

# 卡牌移除
InDeck/Discarded → [从游戏中移除] (通过商店或事件)
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 从卡牌数据系统加载卡牌定义，创建CardInstance |
| **战斗回合系统** | 下游依赖 | 为战斗系统提供抽牌、打出、弃牌接口 |
| **商店系统** | 双向依赖 | 商店添加卡牌到卡组，卡组系统提供当前卡组信息 |
| **事件系统** | 双向依赖 | 事件可以添加/移除卡牌，卡组系统执行具体操作 |
| **战斗UI系统** | 下游依赖 | 提供手牌数据用于UI显示 |
| **卡组UI系统** | 下游依赖 | 提供完整卡组数据用于查看 |
| **存档系统** | 双向依赖 | 保存/恢复当前卡组状态 |

**关键接口定义**：

```gdscript
# 卡组构筑系统提供的接口
class DeckBuildingSystem:
    func draw_cards(count: int) -> Array[CardInstance]
    func play_card(card: CardInstance) -> bool
    func discard_card(card: CardInstance)
    func add_card(card_data: CardData, location: AddLocation)
    func remove_card(card: CardInstance) -> bool
    func get_hand() -> Array[CardInstance]
    func get_deck_count() -> int
    func get_discard_count() -> int
    func shuffle_deck()
    func initialize_combat()
    
# 外部系统调用的接口
interface DeckProvider:
    func get_draw_pile() -> Array[CardInstance]
    func get_hand() -> Array[CardInstance]
    func can_play_card(card: CardInstance) -> bool
```

## Formulas

### 公式1: 手牌上限检查

```
can_draw = hand_size < max_hand_size
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| hand_size | int | 0-max_hand_size | 当前手牌数量 |
| max_hand_size | int | 5-15 | 手牌上限 |

### 公式2: 牌库剩余卡牌数

```
deck_count = deck.size()
discard_count = discard_pile.size()
total_available = deck_count + discard_count
```

**说明**：当deck_count为0时，如果需要抽牌，则将discard_pile洗牌后移入deck

### 公式3: 抽牌期望值

```
expected_draw = min(requested_count, max_hand_size - hand_size, total_available)
```

| 变量 | 类型 | 说明 |
|------|------|------|
| requested_count | int | 请求抽牌数量 |
| max_hand_size | int | 手牌上限 |
| hand_size | int | 当前手牌数 |
| total_available | int | 可用卡牌总数（牌库+弃牌堆） |

**边界情况**：当total_available为0时，expected_draw为0

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 牌库为空但弃牌堆有牌 | 自动洗牌后继续抽牌 | 保持游戏流畅性 |
| 牌库和弃牌堆都为空 | 停止抽牌，无法抽取更多 | 无牌可抽 |
| 手牌达到上限时抽牌 | 只抽到手牌满为止 | 防止超出上限 |
| 打出消耗类卡牌 | 进入消耗堆，本局不再使用 | 祝由类高风险设计 |
| 战斗中卡牌被强制移除 | 从当前区域移除，不影响其他区域 | 某些敌人效果 |
| 抽牌效果叠加 | 累加计算，但受手牌上限限制 | 多个抽牌效果同时触发 |
| 手牌中有卡牌但被沉默 | 卡牌可以打出但无效果 | 状态效果系统处理 |
| 卡组被清空（极端情况） | 游戏结束或进入特殊状态 | 防止死锁 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 需要CardData创建CardInstance |
| 战斗回合系统 | 被本系统依赖 | 调用抽牌、打出等接口 |
| 商店系统 | 双向依赖 | 商店添加卡牌，卡组提供信息 |
| 事件系统 | 双向依赖 | 事件修改卡组 |
| 战斗UI系统 | 被本系统依赖 | 显示手牌信息 |
| 卡组UI系统 | 被本系统依赖 | 显示完整卡组 |
| 存档系统 | 双向依赖 | 保存/恢复卡组状态 |

**关键接口契约**：

```gdscript
# 卡牌数据系统提供
class CardData:
    @export var card_id: String
    @export var qi_cost: int
    @export var is_exhaustible: bool
    
# 本系统对外提供
class DeckProvider:
    func draw_cards(count: int) -> Array[CardInstance]
    func play_card(card: CardInstance) -> bool
    func get_hand() -> Array[CardInstance]
    func get_deck_info() -> DeckInfo
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 初始手牌上限 | 10 | 5-15 | 更多手牌选择，降低紧张感 | 更严格的资源管理 |
| 初始抽牌数 | 5 | 3-7 | 更快开始Combo，降低前期随机性 | 更慢的游戏节奏 |
| 牌库最小数量 | 10 | 5-20 | 更稳定的抽牌期望 | 更快看到关键卡牌 |
| 手牌超限惩罚 | 自动弃置 | 自动弃置/无法抽牌 | 强制精简（无） | 严格限制（无法抽牌） |
| 抽牌动画时长 | 0.3秒 | 0.1-1.0秒 | 更流畅视觉体验 | 更快游戏节奏 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 牌库、手牌、弃牌堆、消耗堆四个区域数据正确
- [ ] 抽牌功能正确（包括牌库空时自动洗牌）
- [ ] 手牌上限正确限制抽牌数量
- [ ] 卡牌打出后进入正确区域（弃牌堆/消耗堆）
- [ ] 添加卡牌到卡组功能正确（支持不同位置）
- [ ] 移除卡牌功能正确
- [ ] 战斗开始时初始化正确（洗牌、初始抽牌）
- [ ] 卡组状态正确保存和加载
- [ ] 抽牌动画流畅，响应时间<0.5秒

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 是否支持卡牌升级（战斗中临时强化）？ | game-designer | 2025-04-15 | 待垂直切片阶段决定 |
| 初始卡组包含多少张基础牌？ | game-designer | 2025-04-10 | MVP暂定10张 |
| 是否有最大卡组数量限制？ | game-designer | 2025-04-10 | 防止卡组过大导致洗牌频繁 |
| 消耗堆卡牌是否可在休息点恢复？ | game-designer | 2025-04-10 | 影响祝由类卡牌平衡 |
| 卡牌打出顺序是否影响连携计算？ | game-designer | 2025-04-10 | 由五行连携机制系统决定 |
