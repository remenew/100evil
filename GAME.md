# 百邪录 - 游戏开发进度

## 项目状态

**当前阶段**: Production  
**最后更新**: 2025-04-04  
**已完成**: 6个核心系统

---

## 核心系统（已完成 ✅）

### 1. 卡牌数据系统
**文件**: `src/cards/`
- ✅ 12张初始卡牌（9中医 + 2巫术）
- ✅ 五行属性系统（金木水火土）
- ✅ 卡牌分类（中医/巫术）
- ✅ 稀有度系统（基础到传说）

### 2. 卡组构筑系统
**文件**: `src/cards/deck_manager.gd`
- ✅ 牌库/手牌/弃牌堆/消耗堆管理
- ✅ 自动洗牌和抽牌
- ✅ 手牌上限（10张）
- ✅ 卡牌打出和弃置

### 3. 气血资源系统
**文件**: `src/systems/qi_manager.gd`
- ✅ 每回合恢复（默认3点）
- ✅ 气血消耗检查
- ✅ 气血上限和加成管理

### 4. 五行连携机制
**文件**: `src/systems/element_combo_manager.gd`
- ✅ 相生连携（金→水→木→火→土）
- ✅ 相克突破（无视40%防御）
- ✅ 连携链追踪（+50%伤害每层）

### 5. 战斗回合系统
**文件**: `src/combat/`
- ✅ 6种战斗状态（基于ADR-0001）
- ✅ 玩家/敌人回合交替
- ✅ 战斗胜利/失败判定

### 6. 战斗UI系统
**文件**: `src/ui/`
- ✅ 卡牌显示（扇形布局）
- ✅ 状态面板（HP/Qi/护盾）
- ✅ 敌人显示（含意图）
- ✅ 连携链显示
- ✅ 结束回合按钮

---

## 项目结构

```
src/
├── cards/              ## 卡牌系统（6个文件）
│   ├── element.gd
│   ├── card_data.gd
│   ├── card_instance.gd
│   ├── card_database.gd
│   ├── card_factory.gd
│   └── deck_manager.gd
├── systems/            ## 游戏系统（2个文件）
│   ├── qi_manager.gd
│   └── element_combo_manager.gd
├── combat/             ## 战斗系统（5个文件）
│   ├── combat_manager.gd
│   ├── combat_entity.gd
│   ├── player.gd
│   ├── enemy.gd
│   └── combat_scene.gd
├── ui/                 ## UI系统（6个文件）
│   ├── card_ui.gd
│   ├── hand_display.gd
│   ├── status_panel.gd
│   ├── enemy_display.gd
│   ├── combo_display.gd
│   └── combat_ui.gd
└── main.gd             ## 游戏入口

design/gdd/             ## 12个GDD文件
docs/architecture/      ## 1个ADR文件
prototypes/             ## 1个原型验证
```

---

## 如何运行

### 使用 Godot 4.6.2

1. 打开 Godot 引擎
2. 导入 `project.godot`
3. 按 F5 运行

### 测试场景

- `main.tscn` - 主菜单
- `src/combat/combat_scene.tscn` - 完整战斗
- `src/cards/test_card_system.tscn` - 卡牌测试

---

## 核心玩法

1. **资源管理**: 每回合3点气血，卡牌消耗1-2点
2. **五行连携**: 金→水→木→火→土相生连携
3. **连携加成**: 每连携+50%伤害
4. **战斗目标**: 在2-3分钟内击败敌人

---

## 下一步开发

- [ ] 扩展至20张卡牌（MVP目标）
- [ ] 多样化敌人AI
- [ ] 动画和特效系统
- [ ] 存档系统
- [ ] 音效和音乐
- [ ] 地图生成系统
- [ ] 事件系统

---

## 原型验证

**原型**: `prototypes/element-combo-combat/`  
**结论**: ✅ 验证通过  
**核心发现**:
- 连携机制直观易懂
- 资源限制创造策略深度
- 战斗时长符合2-3分钟目标

---

## 技术规格

- **引擎**: Godot 4.6.2
- **语言**: GDScript
- **性能目标**: 60fps, <16ms
- **测试**: GUT框架

## 设计文档

完整GDD见 `design/gdd/` 目录
- 所有GDD已通过设计评审
- 12个MVP系统已设计完成
- 3个系统已Approved

---

*This game uses Claude Code Game Studios template*
