# Systems Index: 百邪录 (The Chronicles of Hundred Evils)

> **Status**: Draft
> **Created**: 2025-04-03
> **Last Updated**: 2025-04-03
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

百邪录是一款快节奏Roguelike卡牌游戏，核心体验建立在气血资源管理 + 五行连携的战斗循环上。玩家通过卡组构筑、策略性的卡牌打出、以及发现最优Combo来获得智力成就感。

游戏需要以下核心系统类别：
- **卡牌系统**：数据定义、效果执行、连携计算
- **战斗系统**：回合流程、敌人AI、状态管理
- **进度系统**：Roguelike地图、元进度解锁、存档
- **表现系统**：UI、动画、音效，提供反馈和氛围

系统设计必须服务于四大支柱：策略深度、体系平等、连携爽感、文化韵味。

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | **卡牌数据系统** | Core | MVP | Approved | [card-data-system.md](card-data-system.md) | — |
| 2 | **气血资源系统** | Core | MVP | Designed | [qi-resource-system.md](qi-resource-system.md) | — |
| 3 | **存档系统** | Persistence | MVP | Designed | [save-system.md](save-system.md) | — |
| 4 | **卡组构筑系统** | Core | MVP | Designed | [deck-building-system.md](deck-building-system.md) | 卡牌数据系统 |
| 5 | **状态效果系统** | Core | MVP | Designed | [status-effect-system.md](status-effect-system.md) | 卡牌数据系统 |
| 6 | **敌人数据系统** | Core | MVP | Approved | [enemy-data-system.md](enemy-data-system.md) | 卡牌数据系统、状态效果系统 |
| 7 | **输入系统** | Core | Vertical Slice | Not Started | — | — |
| 8 | **五行连携机制** | Gameplay | MVP | Designed | [element-combo-system.md](element-combo-system.md) | 卡牌数据系统、状态效果系统 |
| 9 | **双治疗体系** | Gameplay | MVP | Designed | [dual-healing-system.md](dual-healing-system.md) | 卡牌数据系统 |
| 10 | **战斗回合系统** | Gameplay | MVP | Designed | [combat-turn-system.md](combat-turn-system.md) | 卡组构筑、气血资源、状态效果、敌人数据 |
| 11 | **敌人意图系统** | Gameplay | MVP | Designed | [enemy-intent-system.md](enemy-intent-system.md) | 敌人数据系统、战斗回合系统 |
| 12 | **地图生成系统** | Progression | Vertical Slice | Not Started | — | 存档系统 |
| 13 | **事件系统** | Progression | Vertical Slice | Not Started | — | 地图生成系统 |
| 14 | **商店系统** | Economy | Vertical Slice | Not Started | — | 事件系统、卡组构筑系统 |
| 15 | **元进度系统** | Progression | MVP | Designed | [meta-progression-system.md](meta-progression-system.md) | 存档系统、卡牌数据系统 |
| 16 | **战斗UI系统** | UI | MVP | Approved | [combat-ui-system.md](combat-ui-system.md) | 战斗回合系统、卡组构筑系统 |
| 17 | **地图UI系统** | UI | Vertical Slice | Not Started | — | 地图生成系统 |
| 18 | **卡组UI系统** | UI | Vertical Slice | Not Started | — | 卡组构筑系统 |
| 19 | **动画系统** | Audio/Visual | Alpha | Not Started | — | 战斗回合系统 |
| 20 | **音效系统** | Audio/Visual | Alpha | Not Started | — | 战斗回合系统、事件系统 |

---

## Categories

| Category | Description | Systems in This Game |
|----------|-------------|----------------------|
| **Core** | Foundation systems everything depends on | 卡牌数据、气血资源、卡组构筑、状态效果、敌人数据、输入 |
| **Gameplay** | The systems that make the game fun | 五行连携、双治疗体系、战斗回合、敌人意图 |
| **Progression** | How the player grows over time | 地图生成、事件、元进度 |
| **Economy** | Resource creation and consumption | 商店系统 |
| **Persistence** | Save state and continuity | 存档系统 |
| **UI** | Player-facing information displays | 战斗UI、地图UI、卡组UI |
| **Audio/Visual** | Sound, music, and animation | 动画系统、音效系统 |

---

## Priority Tiers

| Tier | Systems Count | Target Milestone | Design Urgency |
|------|---------------|------------------|----------------|
| **MVP** | 12 systems | Core loop playable, validate fun factor | Design FIRST |
| **Vertical Slice** | 4 systems | Complete chapter experience | Design SECOND |
| **Alpha** | 4 systems | All features present, rough OK | Design THIRD |

### MVP系统清单（必须优先完成）

1. **卡牌数据系统** - 所有卡牌的数据结构和效果定义
2. **气血资源系统** - 核心资源管理
3. **存档系统** - 元进度保存
4. **卡组构筑系统** - 抽牌、弃牌、手牌管理
5. **状态效果系统** - buff/debuff管理
6. **敌人数据系统** - 敌人配置和技能
7. **五行连携机制** - 核心爽点机制
8. **双治疗体系** - 卡牌标签和体系平衡
9. **战斗回合系统** - 回合流程管理
10. **敌人意图系统** - 敌人行动预览
11. **元进度系统** - 解锁进度追踪
12. **战斗UI系统** - 战斗界面

---

## Dependency Map

### Foundation Layer (no dependencies)

1. **卡牌数据系统** — 所有游戏数据的根基，卡牌、敌人、效果都依赖它
2. **气血资源系统** — 独立的核心机制
3. **存档系统** — 独立的基础服务

### Core Layer (depends on foundation)

1. **卡组构筑系统** — depends on: 卡牌数据系统
2. **状态效果系统** — depends on: 卡牌数据系统
3. **敌人数据系统** — depends on: 卡牌数据系统, 状态效果系统
4. **输入系统** — 无依赖（Godot内置）

### Feature Layer (depends on core)

1. **五行连携机制** — depends on: 卡牌数据系统, 状态效果系统
2. **双治疗体系** — depends on: 卡牌数据系统（标签系统）
3. **战斗回合系统** — depends on: 卡组构筑, 气血资源, 状态效果, 敌人数据
4. **敌人意图系统** — depends on: 敌人数据系统, 战斗回合系统
5. **地图生成系统** — depends on: 存档系统（种子）
6. **事件系统** — depends on: 地图生成系统
7. **商店系统** — depends on: 事件系统, 卡组构筑系统
8. **元进度系统** — depends on: 存档系统, 卡牌数据系统

### Presentation Layer (depends on features)

1. **战斗UI系统** — depends on: 战斗回合系统, 卡组构筑系统
2. **地图UI系统** — depends on: 地图生成系统
3. **卡组UI系统** — depends on: 卡组构筑系统
4. **动画系统** — depends on: 战斗回合系统, 状态效果系统
5. **音效系统** — depends on: 战斗回合系统, 事件系统

---

## Recommended Design Order

| Order | System | Priority | Layer | Est. Effort | Rationale |
|-------|--------|----------|-------|-------------|-----------|
| 1 | 卡牌数据系统 | MVP | Foundation | M | 所有系统的基础，必须先定义数据结构 |
| 2 | 气血资源系统 | MVP | Foundation | S | 核心机制，相对独立 |
| 3 | 存档系统 | MVP | Foundation | S | 基础服务，可并行设计 |
| 4 | 状态效果系统 | MVP | Core | M | 被多个系统依赖 |
| 5 | 卡组构筑系统 | MVP | Core | M | 战斗系统的前提 |
| 6 | 敌人数据系统 | MVP | Core | M | 需要状态效果系统 |
| 7 | 五行连携机制 | MVP | Feature | M | 核心爽点，但依赖基础系统 |
| 8 | 双治疗体系 | MVP | Feature | S | 相对简单的标签系统 |
| 9 | 战斗回合系统 | MVP | Feature | L | 最复杂的协调系统 |
| 10 | 敌人意图系统 | MVP | Feature | S | 依赖战斗系统 |
| 11 | 元进度系统 | MVP | Feature | M | 需要存档和卡牌系统 |
| 12 | 战斗UI系统 | MVP | Presentation | M | 需要战斗系统完成 |
| 13 | 地图生成系统 | Vertical Slice | Feature | M | MVP后扩展 |
| 14 | 事件系统 | Vertical Slice | Feature | M | 需要地图系统 |
| 15 | 商店系统 | Vertical Slice | Economy | S | 需要事件和卡组系统 |
| 16 | 地图UI系统 | Vertical Slice | Presentation | S | 需要地图系统 |
| 17 | 卡组UI系统 | Vertical Slice | Presentation | S | 需要卡组系统 |
| 18 | 输入系统 | Vertical Slice | Core | S | Godot内置，低风险 |
| 19 | 动画系统 | Alpha | Presentation | M | 可用简单动画替代 |
| 20 | 音效系统 | Alpha | Audio/Visual | S | 可用免费素材替代 |

Effort estimates: S = 1 session, M = 2-3 sessions, L = 4+ sessions

---

## Circular Dependencies

**None found.**

All dependencies form a clean DAG (Directed Acyclic Graph). The architecture is well-layered.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| **五行连携机制** | Design | 连携触发条件可能太简单或太复杂，影响策略深度 | 早期原型测试，MVP先用简化版（只保留相生链） |
| **战斗回合系统** | Technical | 时序管理复杂，多个子系统需要协调 | 使用Godot信号机制，早期建立清晰的时序规则 |
| **双治疗体系** | Design | 中医和巫术可能不平衡，导致玩家只选一种 | 设计互补机制（敌人抗性差异化） |
| **状态效果系统** | Technical | buff/debuff的叠加、持续、移除逻辑复杂 | 设计清晰的状态机，充分测试边界情况 |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 20 |
| Design docs started | 12 |
| Design docs reviewed | 2 |
| Design docs approved | 3 |
| MVP systems designed | 12/12 |
| Vertical Slice systems designed | 0/4 |

---

## Next Steps

- [ ] Review and approve this systems index
- [ ] Start designing MVP systems (use `/design-system [system-name]`)
- [ ] Begin with **卡牌数据系统** (first in design order)
- [ ] Prototype **五行连携机制** early (highest design risk)
- [ ] Run `/design-review` on each completed GDD
- [ ] Run `/gate-check pre-production` when MVP systems are designed

---

## Design Priority Summary

### Immediate (设计前3个系统)
1. **卡牌数据系统** - 基础数据结构，阻塞所有其他设计
2. **气血资源系统** - 核心机制，相对独立
3. **存档系统** - 基础服务

### This Week (设计MVP核心)
4. **状态效果系统**
5. **卡组构筑系统**
6. **敌人数据系统**

### Next Week (设计MVP功能)
7. **五行连携机制** - 尽早原型验证
8. **双治疗体系**
9. **战斗回合系统** - 最复杂，预留足够时间
10. **敌人意图系统**
11. **元进度系统**
12. **战斗UI系统**

### Post-MVP
13-20. Vertical Slice 和 Alpha 系统

---

*Document created by /map-systems. Last updated: 2025-04-03*
