# 元进度系统 (Meta Progression System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 发现、成就感

---

## Overview

元进度系统是百邪录的跨运行成长系统，负责管理玩家在多次游戏运行之间永久保留的解锁内容。系统追踪玩家的解锁进度，包括新卡牌、新道具（遗物）、新角色和新难度等级。玩家在单次运行中通过战斗、事件、成就等途径获得解锁进度，系统将这些进度保存到存档中，使玩家在下次运行时可以访问已解锁的内容。系统与存档系统集成进行数据持久化，与卡牌数据系统集成管理卡牌解锁状态，为商店系统和地图生成系统提供解锁内容数据。这是Roguelike游戏"永久进步感"的核心实现，为玩家提供长期目标和重复游玩的动力。

## Player Fantasy

玩家应该感受到**长期进步的成就感和探索的期待感**：

- **解锁的满足感**：看到"新卡牌已解锁"提示的成就感
- **收藏的乐趣**：查看已收集卡牌的收藏乐趣
- **成长的轨迹**：回顾从第一张卡牌到全收集的成长历程
- **目标感**：有明确的短期目标（"再赢一次就解锁新角色"）
- **重复动力**：每次失败都觉得"至少我离解锁更近了一步"

玩家不应该感到"这次运行白玩了"，而是感到**每次尝试都有价值**——即使没通关，也获得了元进度。这是Roguelike游戏让玩家愿意"再来一局"的关键心理机制。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 解锁内容类型

```gdscript
enum UnlockType:
    CARD,       # 卡牌解锁
    RELIC,      # 道具/遗物解锁
    CHARACTER,  # 角色解锁
    DIFFICULTY, # 难度解锁
    ACHIEVEMENT # 成就解锁

class UnlockData:
    @export var unlock_id: String
    @export var unlock_type: UnlockType
    @export var unlock_name: String
    @export var description: String
    @export var unlock_condition: UnlockCondition
    @export var is_unlocked: bool = false
    @export var unlock_progress: float = 0.0  # 进度（0-1）
    @export var icon_path: String
```

#### 规则2: 解锁条件定义

```gdscript
class UnlockCondition:
    @export var condition_type: ConditionType
    @export var target_value: int
    @export var current_value: int = 0
    
    enum ConditionType:
        WIN_CHAPTER,      # 通关特定章节
        WIN_RUN,          # 通关完整运行
        USE_CARD_TIMES,   # 使用某卡牌N次
        DEFEAT_ENEMY,     # 击败特定敌人
        REACH_COMBO,      # 达到特定连携数
        PLAY_TIME,        # 游戏时长
        COMPLETE_ACHIEVEMENT  # 完成特定成就
    
    func check_condition(context: GameContext) -> bool:
        match condition_type:
            ConditionType.WIN_CHAPTER:
                return context.chapters_won >= target_value
            ConditionType.WIN_RUN:
                return context.runs_won >= target_value
            ConditionType.USE_CARD_TIMES:
                return context.get_card_usage(target_card_id) >= target_value
            ConditionType.DEFEAT_ENEMY:
                return context.get_enemy_defeats(target_enemy_id) >= target_value
            ConditionType.REACH_COMBO:
                return context.max_combo_reached >= target_value
            ConditionType.PLAY_TIME:
                return context.total_play_time >= target_value
            _:
                return false
```

#### 规则3: 元进度追踪

```gdscript
class MetaProgressionSystem:
    var unlocks: Dictionary  # unlock_id -> UnlockData
    var player_stats: PlayerStats
    var unlocked_cards: Array[String]
    var unlocked_relics: Array[String]
    var unlocked_characters: Array[String]
    var unlocked_difficulties: Array[int]
    
    func initialize():
        """从存档加载解锁数据"""
        var save_data = SaveSystem.load_meta_progress()
        unlocks = save_data.unlocks
        player_stats = save_data.player_stats
    
    func check_unlocks(context: GameContext) -> Array[UnlockData]:
        """检查是否有新的解锁"""
        var newly_unlocked: Array[UnlockData] = []
        
        for unlock in unlocks.values():
            if not unlock.is_unlocked:
                if unlock.unlock_condition.check_condition(context):
                    unlock.is_unlocked = true
                    unlock.unlock_progress = 1.0
                    newly_unlocked.append(unlock)
                    
                    # 添加到对应解锁列表
                    add_to_unlocked_list(unlock)
        
        # 保存更新
        if newly_unlocked.size() > 0:
            SaveSystem.save_meta_progress(self)
        
        return newly_unlocked
    
    func add_to_unlocked_list(unlock: UnlockData):
        """添加到对应解锁列表"""
        match unlock.unlock_type:
            UnlockType.CARD:
                unlocked_cards.append(unlock.unlock_id)
            UnlockType.RELIC:
                unlocked_relics.append(unlock.unlock_id)
            UnlockType.CHARACTER:
                unlocked_characters.append(unlock.unlock_id)
            UnlockType.DIFFICULTY:
                unlocked_difficulties.append(int(unlock.unlock_id))
```

#### 规则4: 解锁内容使用

```gdscript
    func is_unlocked(unlock_id: String) -> bool:
        """检查是否已解锁"""
        if unlocks.has(unlock_id):
            return unlocks[unlock_id].is_unlocked
        return false
    
    func get_unlocked_cards() -> Array[String]:
        """获取已解锁卡牌ID列表"""
        return unlocked_cards
    
    func get_available_cards_for_run() -> Array[String]:
        """获取本次运行可用的卡牌（已解锁的）"""
        return unlocked_cards
    
    func get_available_characters() -> Array[String]:
        """获取可用角色"""
        return unlocked_characters
    
    func is_difficulty_unlocked(difficulty: int) -> bool:
        """检查难度是否解锁"""
        return difficulty in unlocked_difficulties
```

#### 规则5: 解锁进度追踪

```gdscript
    func update_progress(unlock_id: String, progress_delta: float):
        """更新解锁进度"""
        if unlocks.has(unlock_id) and not unlocks[unlock_id].is_unlocked:
            var unlock = unlocks[unlock_id]
            unlock.unlock_progress += progress_delta
            
            # 检查是否达到解锁条件
            if unlock.unlock_progress >= 1.0:
                unlock.is_unlocked = true
                add_to_unlocked_list(unlock)
                SaveSystem.save_meta_progress(self)
    
    func get_progress(unlock_id: String) -> float:
        """获取解锁进度"""
        if unlocks.has(unlock_id):
            return unlocks[unlock_id].unlock_progress
        return 0.0
```

### States and Transitions

元进度系统的状态（基于解锁状态）：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Locked | 未达成解锁条件 | 达成解锁条件 | 不可用，显示锁定状态 |
| InProgress | 开始解锁进度 | 进度达到100% | 显示进度条，部分信息可见 |
| Unlocked | 达成解锁条件 | — | 完全可用，已加入可用池 |
| New | 刚解锁 | 玩家查看后 | 高亮显示"新"标记 |

**状态转换流程**：
```
Locked → InProgress：玩家开始满足解锁条件（如击败敌人计数）
InProgress → Unlocked：进度达到100%
Locked → Unlocked：直接达成解锁条件（如通关）
Unlocked → New：刚解锁时标记为"新"
New → Unlocked：玩家查看后移除"新"标记
```

**解锁进度追踪**：
```
Progress(0%) → Progress(50%) → Progress(100%)
                                      ↓
                                State: Unlocked
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **存档系统** | 双向依赖 | 加载/保存元进度数据 |
| **卡牌数据系统** | 下游依赖 | 提供可用卡牌列表 |
| **卡组构筑系统** | 下游依赖 | 提供运行中可用的解锁卡牌 |
| **商店系统** | 下游依赖 | 提供可购买的解锁内容 |
| **地图生成系统** | 下游依赖 | 根据解锁内容生成地图节点 |
| **战斗回合系统** | 上游依赖 | 收集战斗数据用于解锁判定 |
| **战斗UI系统** | 下游依赖 | 显示解锁进度和提示 |

**关键接口定义**：

```gdscript
# 元进度系统提供的接口
class MetaProgressionSystem:
    func is_unlocked(unlock_id: String) -> bool
    func get_unlocked_cards() -> Array[String]
    func get_unlocked_relics() -> Array[String]
    func get_unlocked_characters() -> Array[String]
    func check_unlocks(context: GameContext) -> Array[UnlockData]
    func update_progress(unlock_id: String, delta: float)
    func get_progress(unlock_id: String) -> float
    
# 外部系统调用的接口
class ProgressProvider:
    func on_battle_won(enemy: EnemyInstance)
    func on_chapter_cleared(chapter: int)
    func on_run_completed(victory: bool)
    func on_card_played(card: CardInstance)
    func on_combo_achieved(combo_count: int)
```

## Formulas

### 公式1: 解锁进度计算

```
progress = current_value / target_value
progress = clamp(progress, 0.0, 1.0)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| current_value | int | 0-999 | 当前进度值 |
| target_value | int | 1-999 | 目标值 |
| progress | float | 0.0-1.0 | 进度百分比 |

### 公式2: 解锁内容数量估算

```
# MVP阶段预计解锁内容
total_unlocks = cards + relics + characters + difficulties

MVP阶段：
- cards: 20张基础卡牌
- relics: 5个基础道具
- characters: 2个基础角色
- difficulties: 1个基础难度

total_unlocks = 20 + 5 + 2 + 1 = 28
```

### 公式3: 解锁时间估算

```
estimated_time = target_value / average_rate

示例：
- 解锁条件：使用某卡牌10次
- 平均使用速率：每运行2次
- estimated_time = 10 / 2 = 5次运行
```

### 公式4: 解锁提示显示

```
show_hint = (progress > 0.5) and (not is_unlocked)

显示条件：进度超过50%且未解锁
```

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 存档损坏导致解锁数据丢失 | 从备份恢复，或重新开始解锁 | 数据安全 |
| 解锁条件同时满足多个 | 同时解锁多个内容 | 合理行为 |
| 重复解锁已解锁内容 | 忽略，不重复添加 | 防止重复 |
| 解锁进度超过100% | Clamp到100% | 防止溢出 |
| 玩家修改存档解锁全部 | 检测异常，可选择重置 | 反作弊 |
| 解锁内容依赖被移除 | 显示为"已移除"，保留解锁状态 | 向后兼容 |
| 解锁提示在战斗中显示 | 延迟到战斗结束后显示 | 不干扰战斗 |
| 多个解锁同时完成 | 依次显示，或合并显示 | 清晰展示 |
| 新玩家首次游戏 | 从0开始，显示初始解锁内容 | 正常流程 |
| 解锁条件为"通关一次"但玩家已通关多次 | 视为已解锁 | 条件满足即解锁 |
| 解锁内容在运行中被禁用 | 不影响解锁状态，只是暂时不可用 | 数据与运行分离 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 存档系统 | 双向依赖 | 保存和加载元进度数据 |
| 卡牌数据系统 | 下游依赖 | 管理卡牌解锁状态 |
| 卡组构筑系统 | 下游依赖 | 提供可用卡牌 |
| 商店系统 | 下游依赖 | 提供可购买内容 |
| 地图生成系统 | 下游依赖 | 生成地图内容 |
| 战斗回合系统 | 上游依赖 | 收集战斗数据 |
| 战斗UI系统 | 下游依赖 | 显示解锁提示 |

**关键接口契约**：

```gdscript
# 存档系统提供
class SaveSystem:
    func load_meta_progress() -> MetaProgressData
    func save_meta_progress(data: MetaProgressionSystem)
    
# 元进度系统对外提供
class ProgressProvider:
    func is_unlocked(unlock_id: String) -> bool
    func get_unlocked_cards() -> Array[String]
    func on_battle_end(context: BattleContext)
    func on_run_end(context: RunContext)
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 初始解锁卡牌数 | 10张 | 5-20张 | 更快的游戏节奏 | 更慢的成长曲线 |
| 解锁条件难度 | 中等 | 简单/中等/困难 | 更容易解锁 | 更有挑战性 |
| 解锁提示显示时机 | 战斗后 | 即时/战斗后/菜单中 | 即时反馈 | 不干扰游戏 |
| "新"标记持续时间 | 首次查看 | 首次/24小时/永久 | 更清晰的提示 | 更快的消失 |
| 解锁进度显示精度 | 整数% | 整数/一位小数/两位小数 | 更精确 | 更简洁 |
| 解锁内容预览 | 部分 | 无/部分/全部 | 更多期待 | 更多惊喜 |
| 解锁奖励额外内容 | 无 | 无/美术/故事 | 更多收集动力 | 更简洁 |
| 解锁速度倍率 | 1.0x | 0.5x-2.0x | 更快解锁 | 更慢解锁 |
| 重复解锁防止 | 是 | 是/否 | 防止重复 | 可重复获得 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 元进度数据正确保存和加载
- [ ] 解锁条件正确检测和判定
- [ ] 新解锁内容正确添加到可用池
- [ ] 已解锁内容正确标记为可用
- [ ] 解锁进度正确计算和显示
- [ ] 解锁提示在合适时机显示
- [ ] "新"标记正确添加和移除
- [ ] 未解锁内容正确隐藏或模糊显示
- [ ] 解锁数据在运行间正确保留
- [ ] 存档损坏时能恢复或重新开始
- [ ] 解锁内容数量符合MVP规划
- [ ] 解锁难度曲线合理（前期快，后期慢）
- [ ] 系统响应时间<10ms

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| MVP阶段解锁内容具体有哪些？ | game-designer | 2025-04-10 | 20卡牌+5道具+2角色+1难度 |
| 是否有付费解锁内容？ | business | 2025-04-15 | 买断制，无内购 |
| 解锁是否有时间限制？ | game-designer | 2025-04-10 | 无限制，永久有效 |
| 是否有赛季/活动解锁内容？ | game-designer | 2025-04-15 | 后续更新考虑 |
| 解锁内容如何预览？ | ux-designer | 2025-04-15 | 解锁界面显示条件和进度 |
| 是否有全球解锁进度？ | game-designer | 2025-04-15 | 暂不考虑，纯单机 |
| 解锁失败是否有补偿？ | game-designer | 2025-04-10 | 失败后保留进度，无额外补偿 |
