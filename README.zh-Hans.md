<p align="center">
  <img src="Documentation/Images/hs-reconnect-readme-icon.png" width="112" alt="HS Reconnect 图标">
</p>

<h1 align="center">HS Reconnect：Mac 版炉石传说酒馆战棋重连与玩家分数</h1>

<p align="center">
  <a href="README.md">English</a> · 简体中文 · <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  按快捷键或点一下按钮，即可重连（拔线）炉石传说酒馆战棋对局，还能在可移动的悬浮窗中查看单人对局的玩家分数。
</p>

<p align="center">
  <a href="https://ko-fi.com/kulibabka"><img src="Documentation/Images/support-kofi-button.svg" width="280" alt="在 Ko-fi 上支持作者"></a>
</p>

<h3 align="center">
  <a href="https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/releases/latest/download/HS-Reconnect-2.2.2.dmg">下载 HS Reconnect</a>
  &nbsp;·&nbsp;
  <a href="https://kulibabkaaa.github.io/Hearthstone-Reconnect-MacOS/zh/">访问网站</a>
</h3>

<p align="center">
  <img src="Documentation/Images/hs-reconnect-window-zh-Hans.png" width="455" alt="HS Reconnect 主窗口，显示重连状态、重连按钮和悬浮窗设置">
</p>

## 功能

- **重连（拔线）：** 在酒馆战棋对局中按 **Command-Shift-W**，即可重新建立连接，无需退出炉石传说。快捷键可以更改。
- **悬浮重连按钮：** 点击游戏画面右上方的按钮。它在单人和双打对局中显示，作用与快捷键相同，并且不会抢走游戏的键盘焦点。
- **玩家分数：** 显示玩家名称、公开排行榜上的排名和分数，以及单人对局的预估平均分。
- **布局模式：** 按 **Command-Shift-L** 移动对局信息和重连按钮或调整大小。按 Enter 保存，按 Esc 取消。
- **随时待命：** 可随炉石传说一起打开，并留在菜单栏或程序坞中，也可两处都显示。
- **界面语言：** 支持简体中文、英语和俄语。默认跟随 Mac 的语言，也可以在设置中的**语言**菜单里选择。

需要 **macOS 13 或更高版本**和 **Mac 原生版炉石传说**，支持 Apple 芯片和 Intel 芯片的 Mac。

暂不支持国服的分数和排名。

## 安装

1. [下载 DMG](https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/releases/latest/download/HS-Reconnect-2.2.2.dmg)，打开后运行其中的 **Install HS Reconnect.pkg**。
2. 打开 HS Reconnect，点击**设置重连**，按提示在 macOS 中允许网络扩展和代理配置。
3. 如需使用对局信息，请打开炉石传说，并按 macOS 的提示授权。如果取消了，App 会提供重试按钮。

对局信息悬浮窗可以和 HSTracker 同时使用。重连功能不依赖悬浮窗。

炉石传说重连后，HSTracker 会停止跟踪当前对局。在“重连”卡片中打开**保持 HSTracker 正常工作**，它的面板和“鲍勃之友”就会在每次重连后恢复。原理是：重连后，App 会在你 Mac 上的炉石传说加载日志中添加一行。HSTracker 在重连前保存的对手阵容无法恢复。此选项默认关闭。

在**悬浮窗**卡片中可以开关**对局信息**和**重连按钮**，还可设置布局快捷键和不透明度，或点击**重置布局**恢复默认位置。重连按钮默认开启，只在酒馆战棋对局中显示。App 通过你 Mac 上炉石传说的日志文件和已打开的连接来判断是否在对局中，不需要额外权限。关闭该按钮即可停止判断。如果无法读取炉石传说的连接，只要炉石传说在最前面，按钮就会显示。

## 更新与隐私

App 会自动检查更新。你可以在设置中更改，或点击**检查更新…**。更新后，快捷键和布局会保留。

重连和读取对局信息都在你的 Mac 上完成。App 使用 TelemetryDeck 统计启动次数和功能使用次数，不会发送玩家名称、分数、游戏流量或日志。详情请参阅 [Privacy and permissions](PRIVACY.md)（英文）。

GitHub 的 `download_count` 统计每个文件的下载次数，并非安装人数。

## 帮助与源代码

在 App 中点击**报告问题…**、[提交 issue](https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/issues)，或发送邮件至 `hsreconnect@gmail.com`。如需移除 App 及其本地设置，请在设置中点击**卸载 HS Reconnect…**。

从源代码构建需要 Xcode 16 或更高版本和 [XcodeGen](https://github.com/yonaskolb/XcodeGen)，然后运行 `swift test` 和 `Scripts/build-local.sh`。另请参阅 [Security](SECURITY.md) 和 [MIT 许可证](LICENSE)（英文）。

HS Reconnect 是独立项目，与暴雪娱乐无关。
