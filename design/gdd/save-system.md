# 存档系统 (Save System)

> **Status**: Designed (Pending Review)
> **Author**: game-designer + user
> **Last Updated**: 2025-04-03
> **Implements Pillar**: 发现、成就感

---

## Overview

存档系统是百邪录的数据持久化基础设施，负责保存玩家的游戏进度。系统需要处理两类数据：1) **元进度（Meta-Progression）**——跨运行永久保留的解锁内容，包括已解锁的卡牌、道具、角色、难度和成就；2) **运行中存档（Run Save）**——当前Roguelike运行的临时状态，包括地图进度、当前卡组、生命值等。系统采用Godot的FileAccess API实现，支持自动存档和手动存档，确保玩家进度安全且不丢失。

## Player Fantasy

玩家应该感受到**安全感和成就感**：

- **安全感**：知道辛苦解锁的内容不会丢失，可以放心退出游戏
- **成就感**：看到解锁进度被永久保存，有收集完成的满足感
- **连续性**：下次打开游戏时，可以从上次离开的地方继续Roguelike运行
- **无压力**：自动存档机制让玩家无需担心忘记手动保存

玩家不应该感受到存档的存在——它应该是透明的、可靠的、不出错的。好的存档系统让玩家忘记它的存在，只在需要时（继续游戏、查看解锁）才意识到它的价值。

## Detailed Design

## Detailed Design

### Core Rules

#### 规则1: 存档数据分类

系统保存两类数据：

```gdscript
# 元进度数据 - 跨运行永久保留
class MetaProgressData:
    var unlocked_cards: Array[String]        # 已解锁卡牌ID列表
    var unlocked_items: Array[String]        # 已解锁道具ID列表
    var unlocked_characters: Array[String]   # 已解锁角色ID列表
    var unlocked_difficulties: Array[int]    # 已解锁难度等级
    var achievements: Dictionary             # 成就完成状态
    var total_runs: int                      # 总运行次数
    var total_wins: int                      # 总通关次数
    var last_played: int                     # 最后游玩时间戳

# 运行中存档 - 单次运行的临时状态
class RunSaveData:
    var seed: int                            # 地图生成种子
    var current_chapter: int                 # 当前章节
    var current_node: String                 # 当前节点ID
    var player_health: int                   # 当前生命值
    var player_max_health: int               # 最大生命值
    var current_deck: Array[String]          # 当前卡组卡牌ID列表
    var current_gold: int                    # 当前金币
    var acquired_items: Array[String]        # 当前获得道具
    var completed_nodes: Array[String]       # 已完成节点
```

#### 规则2: 存档触发机制

| 触发类型 | 时机 | 保存内容 |
|----------|------|----------|
| **自动存档（元进度）** | 解锁新内容时、运行结束时 | MetaProgressData |
| **自动存档（运行中）** | 进入新节点时、战斗胜利后 | RunSaveData |
| **手动存档** | 玩家主动选择"保存并退出" | MetaProgressData + RunSaveData |
| **备份存档** | 每次存档时创建.bak文件 | 同上 |

#### 规则3: 存档文件结构

```
save/
├── meta_progress.json          # 元进度主存档
├── meta_progress.json.bak      # 元进度备份
├── run_save.json               # 运行中存档（存在表示有进行中运行）
├── run_save.json.bak           # 运行中备份
└── settings.json               # 设置（音量、分辨率等）
```

#### 规则4: 存档加载流程

1. **启动游戏时**：加载元进度，检查是否存在运行中存档
2. **继续游戏时**：加载运行中存档，恢复 Roguelike 运行
3. **新游戏时**：删除运行中存档（如果有），开始新运行
4. **运行结束时**：更新元进度，删除运行中存档

### States and Transitions

存档系统本身的状态比较简单，主要是文件操作状态：

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Idle | 游戏启动、存档完成 | 收到存档请求 | 等待存档操作 |
| Saving | 收到存档请求 | 写入完成 | 执行存档写入操作 |
| Loading | 收到读档请求 | 读取完成 | 执行存档读取操作 |
| Error | 读写失败 | 用户确认 | 显示错误信息，提供恢复选项 |

**状态转换流程**：
1. Idle → Saving：触发存档条件满足（自动或手动）
2. Saving → Idle：存档成功完成
3. Saving → Error：存档失败（磁盘满、权限问题等）
4. Idle → Loading：游戏启动或继续游戏
5. Loading → Idle：读档成功
6. Loading → Error：读档失败（文件损坏、不存在）

### Interactions with Other Systems

| 系统 | 关系 | 数据流 |
|------|------|--------|
| **卡牌数据系统** | 下游依赖 | 元进度系统查询已解锁卡牌ID，存档系统保存这些ID |
| **元进度系统** | 上游依赖 | 元进度系统通知存档系统何时保存（解锁时） |
| **地图生成系统** | 下游依赖 | 地图系统需要运行中存档的种子来恢复地图 |
| **卡组构筑系统** | 下游依赖 | 卡组系统需要运行中存档的卡组数据 |
| **战斗回合系统** | 下游依赖 | 战斗系统需要运行中存档的玩家状态 |

**关键接口定义**：

```gdscript
# 存档系统提供的接口
class SaveSystem:
    func save_meta_progress(data: MetaProgressData) -> bool
    func load_meta_progress() -> MetaProgressData
    func save_run(data: RunSaveData) -> bool
    func load_run() -> RunSaveData
    func has_run_in_progress() -> bool
    func delete_run_save()
    func create_backup()
    func restore_from_backup() -> bool
    
# 外部系统调用的接口
interface Saveable:
    func get_save_data() -> Dictionary
    func load_save_data(data: Dictionary)
```

## Formulas

### 公式1: 存档文件路径生成

```
save_path = user://save/[filename]
backup_path = user://save/[filename].bak
```

| 变量 | 类型 | 说明 |
|------|------|------|
| user:// | 路径前缀 | Godot用户数据目录，平台无关 |
| filename | String | 存档文件名 |

### 公式2: 存档完整性校验

```
checksum = hash(save_data)
is_valid = (stored_checksum == calculated_checksum)
```

**说明**：保存时计算数据哈希值并存储，读取时验证哈希，检测文件损坏。

### 公式3: 自动存档间隔

```
should_auto_save = (time_since_last_save > auto_save_interval) 
                   OR (significant_event_occurred)
```

| 变量 | 类型 | 范围 | 说明 |
|------|------|------|------|
| auto_save_interval | float | 30-300秒 | 自动存档最小间隔 |
| significant_event | bool | - | 重大事件（战斗胜利、解锁等） |

## Edge Cases

| 场景 | 预期行为 | 理由 |
|------|----------|------|
| 存档文件损坏 | 尝试从备份恢复，失败则重置为元进度初始值 | 保证游戏可启动 |
| 存档文件不存在 | 创建新的初始存档 | 首次启动或手动删除 |
| 磁盘空间不足 | 显示警告，提供清理选项，保留核心元进度 | 防止存档丢失 |
| 游戏崩溃时存档 | 使用原子写入（先写临时文件再重命名） | 防止半写存档 |
| 跨版本存档兼容 | 检测版本号，旧版本存档升级/重置 | 防止不兼容错误 |
| 多存档管理 | 支持多组存档（存档槽），默认1个 | 未来扩展 |
| 云存档冲突 | 提示用户选择本地或云端，或自动合并 | Steam等平台支持 |
| 作弊检测 | 元进度数据加密或签名，检测到修改可重置 | 保护游戏平衡 |

## Dependencies

| 系统 | 方向 | 依赖性质 |
|------|------|----------|
| 元进度系统 | 上游依赖 | 通知何时保存元进度数据 |
| 卡牌数据系统 | 被本系统依赖 | 加载已解锁卡牌ID列表 |
| 地图生成系统 | 被本系统依赖 | 保存/恢复地图种子 |
| 卡组构筑系统 | 被本系统依赖 | 保存/恢复当前卡组 |
| 战斗回合系统 | 被本系统依赖 | 保存/恢复玩家状态 |

**关键接口契约**：

```gdscript
# 所有需要保存的系统需实现
interface Saveable:
    func serialize() -> Dictionary
    func deserialize(data: Dictionary)
    func get_version() -> String  # 用于兼容性检查
    
# 存档系统对外提供
interface SaveProvider:
    func save(slot: int = 0) -> bool
    func load(slot: int = 0) -> bool
    func has_save(slot: int = 0) -> bool
    func delete_save(slot: int = 0)
```

## Tuning Knobs

| 参数 | 当前值 | 安全范围 | 增加效果 | 减少效果 |
|------|--------|----------|----------|----------|
| 自动存档间隔 | 60秒 | 30-300秒 | 更少进度丢失风险 | 更少磁盘写入，延长SSD寿命 |
| 最大备份数量 | 3 | 1-10 | 更多恢复点 | 更少磁盘空间占用 |
| 存档加密 | 否 | 是/否 | 防止修改，但增加加载时间 | 快速读写，可被修改 |
| 云存档同步 | 是 | 是/否 | 跨设备进度，但需要网络 | 纯本地，即时保存 |
| 存档槽数量 | 1 | 1-5 | 多个角色/进度 | 简单管理，减少UI复杂度 |

## Visual/Audio Requirements

[To be designed]

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|

## UI Requirements

[To be designed]

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|

## Acceptance Criteria

- [ ] 元进度正确保存和加载（解锁卡牌、成就等）
- [ ] 运行中存档正确保存和加载（地图、卡组、生命值）
- [ ] 游戏崩溃后存档不损坏（原子写入）
- [ ] 存档损坏时可从备份恢复
- [ ] 存档版本升级兼容旧版本
- [ ] 存档读写时间<100ms
- [ ] 存档文件大小<1MB
- [ ] 自动存档不中断游戏体验（异步写入）

## Open Questions

| 问题 | 负责人 | 截止日期 | 解决方案 |
|------|--------|----------|----------|
| 是否支持Steam云存档？ | tech-lead | 2025-04-15 | 需要集成Steam API |
| 存档加密方案选择？ | tech-lead | 2025-04-10 | 简单XOR、AES或开源方案 |
| 多存档槽是否MVP必需？ | game-designer | 2025-04-10 | 1个槽简化，多槽扩展性更好 |
| 运行中存档是否允许玩家手动删除？ | game-designer | 2025-04-10 | 允许"放弃本次运行"？ |
