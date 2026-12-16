# 星隼突击 STARFALCON · 起步工程（Godot 4.8 / 像素风 360×640）

PRD v0.4 的落地工程。三关可玩、有 Boss、有成长与结算，**零外部素材**：美术是程序生成的星空贴图 + Polygon2D 色块，音效与 BGM 是程序合成的 wav。

## 怎么跑

Godot 4.8 stable → 导入本目录 `project.godot` → F5。
主场景是主菜单（`scenes/ui/main_menu.tscn`），流程：主菜单 → 选关 → 战斗 → 结算 → 选关。

操作：WASD/方向键移动，**Ctrl** 精准（减速 45%，判定点亮起），**空格/Shift** 闪避，**J / 鼠标右键** 副武器，**Q** 必杀（能量满），**Z / 鼠标左键** 手动开火（默认自动开火，关掉才需要按）。

## 三批交付的内容

| 批次 | 内容 | 主要文件 |
| --- | --- | --- |
| 一 | 火力 5 级成长、擦弹粒子、修复包/晶体/能量块掉落、四层星空 | `player.gd`、`pickup.gd`、`graze_fx.gd`、`starfield.gd` |
| 二 | Boss（三阶段弹幕 + 三段血）、副武器、必杀清屏 | `enemy_boss.gd`、`player.gd`、`hud.gd` |
| 三 | 结算评级、选关与解锁、主菜单、音效与 BGM、三关数据 | `result.gd`、`level_select.gd`、`main_menu.gd`、`audio_manager.gd`、`data/levels/*.json` |
| 四 | 三种新敌机、`all_dead` 清场判定、暂停与设置、镜头震动 | `enemy_wanderer/turret/elite.gd`、`wave_spawner.gd`、`pause_menu.gd` |

## 数值与规则

- 主炮：LV1 单列 → LV2 双列 → LV3 双列+中心 → LV4 三列 ±6° → LV5 五列 ±22°；间隔 0.125s（LV3 起 0.111s），单发 8 伤。
- 副武器：三向 ±26°、单发 12 伤、冷却 3s、不耗弹药。
- 必杀：能量 100 触发，清空全屏敌弹 + 对全体敌机 120 伤 + 0.6s 无敌；擦弹 +0.4、击杀 +2、能量块 +25。
- 受击掉 1 格血 + 1.2s 无敌；血 3 格，修复包 +1。
- Boss：血量 900 / 1200 / 1500，三阶段（扇形点射 + 环形弹，P3 加螺旋），跨段清屏 + 0.8s 无敌。
- 评级：总分 = 分数 + 剩余血 ×500 + 用时奖励；按关卡目标分（3200 / 4200 / 5200）换算 S≥90%、A≥75%、B≥55%，其余 C。
- 存档：`user://save.cfg`，只在结算写盘，记录解锁进度与最高分/评级。

## 目录

```
assets/bg/*.png            程序生成的 128×128 星空/碎屑平铺贴图
assets/audio/*.wav         程序合成的 8 个音效 + 8 秒 BGM 循环
data/levels/L01~L03.json   波次 + 掉落 + Boss 配置
scenes/main.tscn           关卡场景：星空 / 双对象池 / 玩家 / 两个 Root / HUD
scenes/ui/*.tscn           主菜单 / 选关 / 结算（UI 全部代码搭，tscn 只有一个 Control 根）
scenes/enemies/enemy_boss.tscn
scenes/items/pickup.tscn
scenes/fx/graze_fx.tscn
scripts/core/              事件总线 / 输入 / 存档 / 音频
scripts/level/wave_spawner.gd  波次调度 + 掉落 + 拉 Boss
scripts/ui/ui_kit.gd       代码建 UI 的小工具（居中标签 / 按钮）
```

## 与 PRD 的两处实现取舍

1. **视差没用 `Parallax2D`**：相机是固定的，`Parallax2D` 只跟随相机移动，静止时不会滚动。改成 4 个 `Sprite2D` + `region_rect` 平移（0.15 / 0.3 / 0.62 / 1.6 倍速），效果一致且可控。
2. **HUD 用等宽字符拼血条/能量条**（`#` 与 `-`）：像素风里比堆一堆 `ColorRect` 做布局更稳，也不会在整数缩放下出现半像素缝。要换成图形化血条，改 `hud.gd` 一处即可。

## 已知问题（务必先看）

- **仍未在真机 Godot 上运行过**。这一版代码量和 API 面都变大了（Tween、await、信号连接、AudioStreamPlayer、region 平铺），静态检查只能保证路径、节点名、信号签名对齐，运行时仍可能有 1～2 处小报错。首次打开按报错行改即可，最可能出问题的是 `starfield.gd` 的 region 平铺和 `result.gd` 的 UI 尺寸。
- BGM 是程序合成的 8 秒循环，听感偏电子实验，正式版建议换 CC0 曲库。
- 敌机四种：`scout`（俯冲点射）、`wanderer`（横摆三向扇形）、`turret`（定点环形炮台）、`elite`（扇形 + 三连瞄准）；波次可用 `clear_condition: "all_dead"` 推进，否则按 `duration`。
- 设置菜单（ESC）：音量三档、镜头震动开关、闪光强度三档，写进同一个存档。
- 自定义字体未换（HUD 仍是默认矢量字体）；无手柄映射实测、无 Web 导出验证。

## 许可

MIT，见 `LICENSE`。视觉与音效素材由脚本程序生成，不含第三方素材，可随工程一并分发。
