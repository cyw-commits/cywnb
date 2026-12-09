# 雾岸灯塔

《移动应用开发基础》期末项目，选择主题一「交互式剧情探索与多分支决策系统」。你是雾夜值班员。灯塔主灯熄灭后，你需要在仓库、栈桥和灯室之间作出选择，决定测绘船怎样度过这一夜。

## 功能

- 在「剧情」中选择路线。行动会消耗体力，备用透镜会解锁修复主灯的选项。
- 探索「破雾长明」「岸边的微光」「潮声未歇」三个结局，在「航志」查看本轮选择和已解锁结局。
- 应用在每次选择后保存进度。重开应用可以续玩。开始新一轮会重置本轮剧情，同时保留结局收集。

## 运行方式

开发使用 DevEco Studio 5.0.13.240、ArkTS、ArkUI Stage 模型和 ArkData Preferences。目标 SDK 为 HarmonyOS 5.0.5（API 17），兼容 SDK 为 API 12。已在 API 17 手机模拟器实测。应用可离线运行。

1. 解压项目后，在 DevEco Studio 选择 **Open**，打开包含 `build-profile.json5` 的 `FogshoreLighthouse` 目录。
2. 等待工程同步，启动 HarmonyOS 手机模拟器。
3. 选择 `entry` 模块和模拟器，点击 **Run** 安装。使用真机时，在 DevEco 的 **Signing Configs** 配置调试签名。
4. 进入「剧情」后选择路线。希望核对存档时，先走到灯塔机房，关闭应用进程并重新打开，再查看体力和道具。

| 想看什么 | 操作路线 |
| --- | --- |
| 破雾长明 | 去仓库寻找备用透镜 → 带上备用透镜 → 装上透镜，修复主灯 |
| 岸边的微光 | 穿过栈桥直达灯塔 → 点亮便携信号灯 |
| 潮声未歇 | 穿过栈桥直达灯塔 → 留在灯室等待雾散 |

## 运行实测

| 剧情首页 | 进程重启后续玩 | 选项锁定 | 结局收集 |
| --- | --- | --- | --- |
| [旧码头](docs/screenshots/opening.jpeg) | [灯塔机房](docs/screenshots/restored.jpeg) | [缺少透镜时的提示](docs/screenshots/locked-choice.jpeg) | [航志中的三个结局](docs/screenshots/journal.jpeg) |

[模拟器操作录屏 GIF](docs/screenshots/emulator-demo.gif)。画面由实际模拟器的连续截屏生成，包含选择仓库路线、进程重启恢复、解锁结局和查看航志。

## 复现测试

使用 Node.js 24，在项目根目录运行下列命令。脚本加载应用中的 ArkTS 剧情和存储源码，对 ArkData Preferences 做 Mock，无需额外安装项目依赖。

```powershell
node --test tests/story.test.mjs
```

[软件需求说明书](docs/软件需求说明书.md) · [测试与实测记录](docs/验证记录.md)
