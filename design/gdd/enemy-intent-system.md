# 敌人意图系统 (Enemy Intent System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 策略深度

---

## Overview

敌人意图系统是百邪录的核心策略信息系统，在玩家回合时显示敌人下一回合的行动预告。系统从敌人数据系统获取敌人AI决策的下一步行动，将行动类型、目标、伤害数值等关键信息转化为玩家可理解的视觉提示。系统支持多种意图类型（攻击、防御、特殊能力、状态施加等），并提供精确或模糊的预告模式。通过提前告知敌人行动，系统赋予玩家策略规划的空间——玩家可以决定是优先攻击、建立防御、还是准备特定对策。系统与战斗回合系统集成，在回合切换时更新意图，与战斗UI系统配合提供清晰的视觉反馈，是游戏"策略深度"支柱的关键实现。

## Player Fantasy

玩家应该感受到**信息优势和战术规划的乐趣**：

- **预判的掌控感**：看到敌人意图后，思考"我要如何应对"的掌控感
- **防御的满足感**：成功预判敌人攻击并做好防御的满足感
- **风险权衡**："攻击还是防御？"的紧张决策
- **信息的价值**：理解敌人行为模式后的成就感
- **避免意外的安全感**：不会被突如其来的高伤害击倒

玩家不应该感到**被随机性惩罚**，而是感到**信息透明、策略可行**。每次敌人意图的显示都是一次小型谜题——"我有这些信息，现在怎么最优应对？"

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 意图类型定义

```gdscript
enum IntentType:
    ATTACK,         # 攻击意图
    ATTACK_BUFF,    # 强化后攻击
    DEFENSE,        # 防御意图
    DEBUFF,         # 施加减益
    BUFF,           # 自我增益
    SPECIAL,        # 特殊能力
    UNKNOWN         # 未知（模糊预告）

class EnemyIntent:
    @export var intent_type: IntentType      # 意图类型
    @export var damage: int = 0              # 预计伤害（如果有）
    @export var damage_range: Vector2        # 伤害范围（如果随机）
    @export var target: Target               # 目标
    @export var status_effect: StatusEffect  # 要施加的状态（如果有）
    @export var description: String          # 描述文本
    @export var icon_path: String            # 图标路径
    @export var certainty: float = 1.0       # 确定性（1.0=精确，<1.0=模糊）
```

#### 规则2: 意图生成系统

```gdscript
class EnemyIntentSystem:
    var current_intents: Dictionary  # 敌人 -> 意图
    
    func update_intents(enemies: Array[EnemyInstance]):
        """在玩家回合开始时更新敌人意图"""
        current_intents.clear()
        
        for enemy in enemies:
            if not enemy.is_alive():
                continue
                
            var intent = generate_intent(enemy)
            current_intents[enemy] = intent
    
    func generate_intent(enemy: EnemyInstance) -> EnemyIntent:
        """生成敌人意图"""
        # 获取敌人AI决策的下一步行动
        var planned_action = enemy.ai.decide_action(create_battle_context())
        
        # 将行动转换为意图
        return convert_action_to_intent(planned_action, enemy)
    
    func convert_action_to_intent(action: EnemyAction, enemy: EnemyInstance) -> EnemyIntent:
        """将行动转换为意图表示"""
        var intent = EnemyIntent.new()
        
        # 根据行动类型设置意图
        if action is EnemyAttack:
            intent.intent_type = IntentType.ATTACK
            intent.damage = calculate_expected_damage(action, enemy)
            intent.target = action.target
            intent.icon_path = "icons/intent_attack.png"
            intent.description = build_attack_description(action)
            
        elif action is EnemyDefense:
            intent.intent_type = IntentType.DEFENSE
            intent.icon_path = "icons/intent_defense.png"
            intent.description = "敌人正在准备防御"
            
        elif action is EnemyDebuff:
            intent.intent_type = IntentType.DEBUFF
            intent.status_effect = action.status_effect
            intent.icon_path = "icons/intent_debuff.png"
            intent.description = build_debuff_description(action)
            
        elif action is EnemyBuff:
            intent.intent_type = IntentType.BUFF
            intent.icon_path = "icons/intent_buff.png"
            intent.description = "敌人正在积蓄力量"
            
        elif action is EnemySpecial:
            intent.intent_type = IntentType.SPECIAL
            intent.icon_path = "icons/intent_special.png"
            intent.description = "敌人正在准备特殊能力"
            
        else:
            intent.intent_type = IntentType.UNKNOWN
            intent.icon_path = "icons/intent_unknown.png"
            intent.description = "敌人的意图不明"
        
        return intent
```

#### 规则3: 伤害预估计算

```gdscript
    func calculate_expected_damage(action: EnemyAttack, enemy: EnemyInstance) -> int:
        """计算敌人预计伤害"""
        var base_damage = action.damage
        
        # 获取玩家状态（考虑防御、状态等）
        var player = BattleSystem.get_player()
        var player_defense = player.get_defense()
        
        # 预计实际伤害
        var expected_damage = max(base_damage - player_defense, 0)
        
        # 如果有随机波动，显示范围
        if action.damage_variance > 0:
            var min_damage = expected_damage * (1.0 - action.damage_variance)
            var max_damage = expected_damage * (1.0 + action.damage_variance)
            return Vector2(min_damage, max_damage)
        
        return expected_damage
    
    func get_damage_display(intent: EnemyIntent) -> String:
        """获取伤害显示文本"""
        if intent.damage is Vector2:
            return "%d-%d" % [intent.damage.x, intent.damage.y]
        else:
            return str(intent.damage)
```

#### 规则4: 意图UI显示

```gdscript
    func display_intents():
        """显示所有敌人的意图"""
        for enemy in current_intents.keys():
            var intent = current_intents[enemy]
            
            # 在敌人头顶显示意图图标
            var intent_icon = IntentIcon.new(intent)
            enemy.ui.attach_intent_icon(intent_icon)
            
            # 显示伤害数值（如果有）
            if intent.damage > 0:
                intent_icon.show_damage(intent.get_damage_display())
```

#### 规则5: 隐藏与揭示

```gdscript
    # 某些敌人可能有"隐藏意图"能力
    func is_intent_hidden(enemy: EnemyInstance) -> bool:
        """检查意图是否被隐藏"""
        # 检查敌人是否有"模糊"能力
        if enemy.has_ability("hide_intent"):
            return true
        
        # 检查玩家是否有"洞察"能力
        if Player.has_ability("see_through"):
            return false
            
        return false
    
    func get_revealed_intent(enemy: EnemyInstance) -> EnemyIntent:
        """获取揭示后的意图（如果有隐藏则模糊化）"""
        var intent = current_intents[enemy]
        
        if is_intent_hidden(enemy):
            # 返回模糊版本
            return make_intent_vague(intent)
        
        return intent
    
    func make_intent_vague(intent: EnemyIntent) -> EnemyIntent:
        """将意图模糊化"""
        var vague = EnemyIntent.new()
        vague.intent_type = IntentType.UNKNOWN
        vague.description = "无法看透敌人的意图"
        vague.icon_path = "icons/intent_vague.png"
        vague.certainty = 0.0
        return vague
```

### States and Transitions

敌人意图系统的状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Hidden | 敌人回合进行中 | 玩家回合开始 | 意图未显示，玩家无法看到 |
| Revealed | 玩家回合开始 | 敌人行动 | 意图完全显示，玩家可看到详细信息 |
| Vague | 玩家回合开始（敌人有隐藏能力） | 敌人行动 | 意图模糊显示，信息不完整 |
| Executing | 敌人行动开始 | 敌人行动完成 | 意图正在被执行 |
| Completed | 敌人行动完成 | 玩家回合开始 | 意图已完成，等待下一回合更新 |

**状态转换流程**：
```
Hidden → Revealed：玩家回合开始，正常敌人显示意图
Hidden → Vague：玩家回合开始，特殊敌人意图被隐藏
Revealed → Executing：敌人回合开始，执行显示的行动
Vague → Executing：敌人回合开始，执行隐藏的行动
Executing → Completed：敌人行动完成
Completed → Hidden：玩家回合开始，准备显示新意图
```

**回合流程中的意图状态**：
```
[玩家回合开始]
    ↓
[更新意图] → 查询敌人AI → 生成意图 → 显示意图
    ↓
[玩家看到意图，做出决策]
    ↓
[玩家回合结束]
    ↓
[敌人回合开始]
    ↓
[执行意图显示的行动]
    ↓
[敌人回合结束]
    ↓
[循环]
```

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **敌人数据系统** | 上游依赖 | 获取敌人AI决策的行动 |
| **战斗回合系统** | 双向依赖 | 回合系统通知更新意图，本系统提供意图信息 |
| **战斗UI系统** | 下游依赖 | 提供意图数据用于UI显示 |
| **状态效果系统** | 下游依赖 | 状态可能影响意图显示（如"洞察"揭示隐藏意图） |
| **卡组构筑系统** | 下游依赖 | 玩家根据意图选择卡牌 |

**关键接口定义**：

```gdscript
# 敌人意图系统提供的接口
class EnemyIntentSystem:
    func update_intents(enemies: Array[EnemyInstance])
    func get_intent(enemy: EnemyInstance) -> EnemyIntent
    func get_all_intents() -> Dictionary
    func clear_intents()
    func is_intent_hidden(enemy: EnemyInstance) -> bool
    func reveal_hidden_intent(enemy: EnemyInstance)
    
# 外部系统调用的接口
class IntentProvider:
    func get_current_intent(enemy: EnemyInstance) -> EnemyIntent
    func has_intent(enemy: EnemyInstance) -> bool
    func get_intent_damage(enemy: EnemyInstance) -> int
    func get_intent_type(enemy: EnemyInstance) -> IntentType
```

## Formulas

### 公式1: 预计伤害计算

```
expected_damage = base_damage + damage_bonus - player_defense
expected_damage = max(expected_damage, 0)

# 如果有波动
min_damage = expected_damage * (1.0 - variance)
max_damage = expected_damage * (1.0 + variance)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| base_damage | int | 1-100 | 敌人基础伤害 |
| damage_bonus | int | 0-50 | 伤害加成（状态、能力等） |
| player_defense | int | 0-20 | 玩家当前防御 |
| variance | float | 0.0-0.3 | 伤害波动范围 |

### 公式2: 意图隐藏概率

```
hide_chance = base_hide_chance + enemy_level * level_bonus
hide_chance = min(hide_chance, max_hide_chance)

is_hidden = random() < hide_chance
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| base_hide_chance | float | 0.0-0.2 | 基础隐藏概率 |
| level_bonus | float | 0.02 | 每级增加的隐藏概率 |
| max_hide_chance | float | 0.5 | 最大隐藏概率 |

### 公式3: 意图图标大小

```
icon_scale = base_scale * (1 + damage_intensity)
icon_scale = 1.0 * (1 + min(damage / max_damage, 1.0) * 0.5)
```

**说明**：高伤害意图图标更大，提示玩家注意

### 公式4: 多敌人意图显示位置

```
position_x = enemy.position.x
position_y = enemy.position.y - offset_y
offset_y = 50 + enemy_index * 20  # 防止重叠
```

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 敌人在玩家回合被击败 | 移除意图显示 | 敌人已不存在 |
| 敌人意图伤害计算为负数 | 显示为0或"??" | 防止显示负数 |
| 多敌人同时攻击同一目标 | 分别显示每个意图 | 玩家需要知道总伤害 |
| 敌人意图在行动前改变 | 显示原意图，但实际执行新行动 | 模拟敌人的"欺骗"（可选） |
| 玩家有"预知"能力 | 显示下下回合的意图 | 特殊能力效果 |
| 敌人有"隐藏"能力 | 显示模糊或未知意图 | 敌人特殊机制 |
| 意图显示与实际行动不符（Bug） | 记录日志，保持游戏继续 | 防止崩溃 |
| 敌人行动被打断 | 意图不执行，显示打断效果 | 状态或效果影响 |
| 伤害波动为0-0 | 显示"0"或"-" | 清晰表达 |
| 意图图标位置重叠 | 自动调整位置，或缩小显示 | UI清晰性 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 敌人数据系统 | 上游依赖 | 获取敌人AI决策的行动 |
| 战斗回合系统 | 双向依赖 | 回合切换时更新意图 |
| 战斗UI系统 | 下游依赖 | 显示意图图标和信息 |
| 状态效果系统 | 下游依赖 | 状态影响意图显示（洞察/隐藏） |
| 卡组构筑系统 | 下游依赖 | 玩家根据意图选择卡牌 |

**关键接口契约**：

```gdscript
# 敌人数据系统提供
class EnemyAI:
    func decide_action(context: BattleContext) -> EnemyAction
    
# 敌人意图系统对外提供
class IntentProvider:
    func get_intent(enemy: EnemyInstance) -> EnemyIntent
    func get_intent_damage(enemy: EnemyInstance) -> int
    func is_intent_hidden(enemy: EnemyInstance) -> bool
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 意图显示提前回合 | 1回合 | 0-3回合 | 更多准备时间 | 更紧张的节奏 |
| 伤害波动显示 | 10% | 0-30% | 更精确的预估 | 更模糊的预估 |
| 意图图标大小 | 32px | 24-48px | 更显眼 | 更低调 |
| 意图位置偏移 | 50px | 30-80px | 不遮挡敌人 | 可能遮挡 |
| 隐藏意图概率 | 10% | 0-50% | 更多不确定性 | 更多信息 |
| 多敌人意图重叠处理 | 自动偏移 | 自动/手动/缩放 | 更清晰 | 更紧凑 |
| 意图显示动画时长 | 0.3秒 | 0.1-1.0秒 | 更平滑 | 更快速 |
| 高伤害意图警告阈值 | 20 | 10-50 | 更早警告 | 更晚警告 |
| 意图描述详细程度 | 中等 | 简略/中等/详细 | 更多信息 | 更简洁 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 敌人意图正确生成（基于AI决策）
- [ ] 攻击意图正确显示伤害数值
- [ ] 防御意图正确显示防御图标
- [ ] 特殊能力意图正确显示描述
- [ ] 多敌人意图正确显示（不重叠）
- [ ] 意图在玩家回合开始时正确更新
- [ ] 意图在敌人回合开始时正确执行
- [ ] 隐藏意图正确模糊化显示
- [ ] 高伤害意图有视觉警告
- [ ] 意图显示与实际行动一致
- [ ] 意图UI响应点击/悬停显示详情
- [ ] 意图图标正确跟随敌人位置
- [ ] 系统响应时间<5ms

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 是否所有敌人都显示意图？ | game-designer | 2025-04-10 | 所有敌人都显示，部分隐藏 |
| Boss意图是否更详细？ | game-designer | 2025-04-10 | Boss显示更多信息 |
| 意图显示伤害是否考虑玩家防御？ | game-designer | 2025-04-10 | 显示预计实际伤害 |
| 是否有卡牌可以"误导"敌人意图？ | game-designer | 2025-04-15 | 后续扩展功能 |
| 意图图标设计风格？ | art-director | 2025-04-20 | 水墨风，与整体一致 |
| 高伤害阈值如何设定？ | game-designer | 2025-04-10 | 基于玩家最大生命百分比 |
