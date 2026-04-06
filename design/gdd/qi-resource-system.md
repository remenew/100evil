# 气血资源系统 (Qi Resource System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度、连携爽感

---

## Overview

气血资源系统是百邪录的核心资源管理机制，模拟战斗中"医者"的能量限制。每回合玩家获得固定数量的气血点数，用于打出卡牌。每张卡牌消耗特定数量的气血，玩家必须在有限的资源下做出攻防决策：是消耗大量气血打出强力攻击卡牌，还是保留气血用于防御和后续回合？该系统创造了紧张感与策略深度，是30秒核心循环的关键组成部分。

## Player Fantasy

玩家应该感受到一种**资源紧张的策略压力**和**精打细算的掌控感**。每一回合的气血都是有限的，玩家必须像真正的医者一样审慎决策：

- **紧张感**：看着有限的气血点数，思考"这张牌打不打？留不留到下一回合？"
- **权衡感**：高消耗强力卡牌 vs 低消耗灵活卡牌之间的选择
- **成长感**：随着游戏进程，获得增加气血上限或每回合恢复量的能力
- **失误代价**：气血耗尽时的无力感，促使玩家更谨慎规划

玩家应该觉得气血是**珍贵且有限的**，而不是无限的。这种稀缺性创造了有意义的决策，而非机械的点击。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 气血基础机制

```gdscript
class QiResourceSystem:
    @export var current_qi: int = 0           # 当前气血值
    @export var max_qi: int = 3               # 气血上限
    @export var qi_per_turn: int = 3          # 每回合恢复气血
    @export var base_max_qi: int = 3          # 基础上限（可被修改）
```

**核心流程**：
1. **回合开始**：恢复 `qi_per_turn` 点气血，不超过 `max_qi`
2. **打出卡牌**：扣除卡牌的 `qi_cost`，如果 `current_qi < qi_cost` 则无法打出
3. **回合结束**：未使用的气血**不保留**到下一回合（Roguelike标准设计）

#### 规则2: 气血显示与反馈

- 当前气血以数字+图标形式显示在战斗UI中
- 可打出的卡牌高亮显示，不可打出的卡牌变灰
- 气血变化时播放音效和动画

#### 规则3: 气血修改来源

气血可以被以下方式修改：
- **状态效果**：如"迟缓"减少下回合获得的气血
- **敌人能力**：某些敌人可能窃取或封锁气血
- **卡牌效果**：某些卡牌可以恢复额外气血或增加上限

### States and Transitions

气血资源系统的状态相对简单，主要是数值变化：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Full | 当前气血 = 上限 | 打出卡牌 | 可以打出任何消耗 ≤ 当前气血的卡牌 |
| Available | 0 < 当前气血 < 上限 | 打出卡牌或回合结束 | 可以打出消耗 ≤ 当前气血的卡牌 |
| Depleted | 当前气血 = 0 | 回合结束（下回合恢复） | 无法打出任何需要气血的卡牌 |

**状态转换流程**：
1. **回合开始**：无论上一回合剩余多少，恢复至 `min(current_qi + qi_per_turn, max_qi)`
2. **打出卡牌**：`current_qi -= card.qi_cost`
3. **回合结束**：气血**不保留**（重置为0或保持，视设计而定）

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 上游依赖 | 需要卡牌的`qi_cost`属性 |
| **卡组构筑系统** | 下游依赖 | 系统告知当前气血，系统判断是否可打出卡牌 |
| **战斗回合系统** | 双向依赖 | 回合开始恢复气血，回合中消耗气血，回合结束结算 |
| **状态效果系统** | 双向依赖 | 状态可以修改气血恢复量、上限、当前值 |
| **战斗UI系统** | 下游依赖 | 提供当前气血值用于UI显示 |

**关键接口定义**：

```gdscript
# 气血资源系统提供的接口
class QiResourceSystem:
    func get_current_qi() -> int
    func get_max_qi() -> int
    func can_afford(qi_cost: int) -> bool
    func spend_qi(amount: int) -> bool  # 返回是否成功
    func restore_qi(amount: int)        # 恢复气血（不超过上限）
    func on_turn_start()                # 回合开始调用
    
# 外部系统调用的接口
interface QiConsumer:
    func get_qi_cost() -> int           # 卡牌提供此接口
```

## Formulas

### 公式1: 回合开始气血恢复

```
new_qi = min(current_qi + qi_per_turn, max_qi)
```

| 变量 | 类型 | 范围 | 来源 | 说明 |
|------|------|------|------|------|
| current_qi | int | 0-max_qi | 系统状态 | 当前回合剩余气血 |
| qi_per_turn | int | 2-5 | 全局配置 | 每回合基础恢复量 |
| max_qi | int | 3-10 | 系统状态 | 当前气血上限 |

**预期输出范围**：3-10（MVP阶段固定为3）

### 公式2: 卡牌可打出判定

```
can_play = current_qi >= card_qi_cost
```

**边界情况**：当`card_qi_cost = 0`（特殊卡牌），总是可打出

### 公式3: 气血上限动态修改

```
max_qi = base_max_qi + bonus_max_qi
```

| 变量 | 类型 | 范围 | 来源 | 说明 |
|------|------|------|------|------|
| base_max_qi | int | 3 | 常量 | 基础上限 |
| bonus_max_qi | int | 0-5 | 状态/装备 | 额外加成 |

**边界情况**：`max_qi`最低为1（防止死锁）

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 气血为负数 | Clamp到0，记录错误 | 防止数值异常 |
| 气血超过上限 | Clamp到max_qi | 防止溢出 |
| 卡牌消耗为0 | 允许免费打出 | 特殊机制设计 |
| 回合结束有剩余气血 | 不保留（可选：保留到下一回合上限） | Roguelike标准 |
| 状态减少气血到0以下 | 保持为0，不阻止当前卡牌执行 | 已打出的卡牌应生效 |
| max_qi被减少到0以下 | 保持为1 | 防止死锁 |
| 多段效果分次消耗气血 | 总消耗不超过当前气血 | 防止透支 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 卡牌数据系统 | 上游依赖 | 需要卡牌的`qi_cost`属性 |
| 卡组构筑系统 | 被本系统依赖 | 使用气血判定是否可打出卡牌 |
| 战斗回合系统 | 双向依赖 | 回合开始恢复气血，回合中消耗 |
| 状态效果系统 | 双向依赖 | 状态可以修改气血各种属性 |
| 战斗UI系统 | 被本系统依赖 | 显示当前气血值 |

**关键接口契约**：

```gdscript
# 卡牌数据系统需提供
interface CardData:
    @export var qi_cost: int  # 1-4
    
# 本系统对外提供
interface QiResourceProvider:
    func get_current_qi() -> int
    func get_max_qi() -> int
    func can_afford(cost: int) -> bool
    func spend_qi(amount: int) -> bool
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 每回合气血恢复 | 3 | 2-5 | 更宽松的资源，策略深度降低 | 更紧张的资源，决策压力增大 |
| 气血上限 | 3 | 3-10 | 可积累更多资源，支持高消耗卡牌 | 限制爆发，强制低费策略 |
| 气血保留 | 0% | 0%-50% | 跨回合规划，降低即时压力 | 严格每回合独立决策 |
| 低气血警告阈值 | 1 | 0-2 | 更早提醒资源紧张 | 更少干扰 |
| 高消耗卡牌占比 | 20% | 10%-40% | 更多强力选择，但更难打出 | 更流畅但平淡的体验 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 回合开始正确恢复气血（不超过上限）
- [ ] 气血不足时无法打出高消耗卡牌
- [ ] 气血充足时正确扣除消耗
- [ ] 气血数值正确显示在UI上
- [ ] 状态效果正确修改气血（上限、恢复量、当前值）
- [ ] 气血边界值处理正确（0和max）
- [ ] 系统响应时间<1ms
- [ ] 卡牌可打出状态正确更新（高亮/变灰）

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 回合结束气血是否保留？ | game-designer | 2025-04-10 | 原型测试后决定 |
| 是否有手段跨回合存储气血？ | game-designer | 2025-04-15 | 可能通过特殊卡牌实现 |
| 气血上限是否随章节提升？ | game-designer | 2025-04-15 | 待平衡测试 |
| 低气血时是否有惩罚机制？ | game-designer | 2025-04-10 | 如"虚弱"状态？ |
