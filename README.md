# 生活费是真的不够花

在梧桐湾大学的南园 307 宿舍，带着一笔生活费过完 28 天。早餐要不要预付一周？室友约饭、社团招新和限时联动撞在同一天，今天的钱该花在哪儿？

**[下载 Windows x86（32 位）安装包](https://github.com/chencyyy24/game_monly/releases/latest/download/game_monly-win-x86-setup.exe)**　·　[全部版本和 SHA-256 校验文件](https://github.com/chencyyy24/game_monly/releases)　·　[操作与玩法](godot-v1/README.md)

![月度试玩版主菜单](godot-v1/docs/实机截图/主菜单.png)

## 在另一台电脑上玩

1. 打开上面的下载链接，保存 `game_monly-win-x86-setup.exe`。公开下载无需登录 GitHub。
2. 双击安装程序，按中文向导安装。默认安装到当前用户的 `%LOCALAPPDATA%\Programs\game_monly`。安装包尚未做代码签名，可对照发布页的 `SHA256SUMS.txt` 核对文件。
3. 安装后可从 Windows 开始菜单打开《生活费是真的不够花》。进入「新游戏」→「月度模式」，选择空存档、角色和预算。建议第一局试试 1500 元。

游戏使用简体中文，支持离线单人游玩，无需安装 Godot 或登录 Steam。画面为 16:9，默认窗口 1280×720，可在设置中切换全屏。当前版本提供月度模式，学期模式暂未开放。

建议使用 Windows 10 或更新版本、支持 SSE2 的处理器和支持 OpenGL 3.3 的显卡驱动，参考 [Godot 导出游戏的系统要求](https://docs.godotengine.org/en/stable/about/system_requirements.html#exported-godot-project)。本版安装包和游戏均为 32 位，已在 64 位 Windows 上验证，未在原生 32 位 Windows 上实测。

## 换电脑时带走进度

存档只保存在本机，卸载保留存档。两台电脑都先关闭游戏，在资源管理器地址栏输入 `%APPDATA%\WutongBay\Allowance\records`。先备份目标电脑已有的记录，再复制需要的 `slot0.sav`、`slot1.sav` 或 `slot2.sav` 到相同目录。请勿公开分享含联系方式的 `feedback.sav`。

## 开发与复现

- 用 [Godot 4.7.2 标准版](https://godotengine.org/download/archive/4.7.2-stable/) 打开 [godot-v1/project.godot](godot-v1/project.godot)，导入资源后按 F5 运行。工程使用 GDScript。
- [工程说明](godot-v1/README.md#工程和验收) 包含 Windows x86 打包和自动验收命令。[实施与验收](godot-v1/docs/实施与验收.md) 记录测试范围和限制。
- [游戏设计文档](生活费是真的不够花.md) · [月度模式开发规划](月度模式开发规划.md) · [月度剧情创意池](月度剧情创意池.md) · [美术记录](godot-v1/docs/美术提示词.md)
- [Godot 与字体许可](godot-v1/type/) 随工程和游戏提供。安装包在 [Releases](https://github.com/chencyyy24/game_monly/releases) 单独分发。
