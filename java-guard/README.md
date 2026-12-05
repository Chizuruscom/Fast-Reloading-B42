# Optional Java timing guard

Windows / Project Zomboid Build 42.22.2 / single-player. Install the Lua mod first. The guard enables acceleration for direct loading, unloading, chambering, and racking.

1. Close the game. Download the **Java Guard** ZIP from [Releases](https://github.com/Chizuruscom/Fast-Reloading-B42/releases/tag/v0.5.0).
2. Open `%USERPROFILE%\Zomboid\LocalTools\` in File Explorer, creating `LocalTools` if needed. Extract the `FastReloading050` folder there and keep both files in it.
3. In your Steam Library, right-click Project Zomboid → **Manage → Browse Local Files**. Back up `ProjectZomboid64.json`. Add the string below to the end of the existing `vmArgs` array, with a comma after the previous entry. Keep the other entries. Replace `YOUR_NAME` with your Windows user-folder name. If you use a custom save directory, use its absolute path on both sides of the `=`.

```json
"-javaagent:C:/Users/YOUR_NAME/Zomboid/LocalTools/FastReloading050/WeaponTimingAgent.jar=C:/Users/YOUR_NAME/Zomboid"
```

4. Launch normally from Steam and use **F9** to change the speed for the next action.

**If you also use [Alt+Tab Fix](https://steamcommunity.com/sharedfiles/filedetails/?id=3808982224), keep its existing Steam launch options, including `%command%`.** Add the Java entry only in `ProjectZomboid64.json`, not in Steam launch options. Alt+Tab Fix starts the game with that config; no separate launcher is needed.

**Uninstall:** close the game and remove the added `-javaagent` entry before deleting the guard folder. You can keep the Lua mod installed.

## 中文安装说明

适用于 Windows、Build 42.22.2、单人模式。先安装 Lua 模组；Java 保护器用于加速枪内装退弹、上膛和拉栓。

1. 退出游戏，从 [Releases](https://github.com/Chizuruscom/Fast-Reloading-B42/releases/tag/v0.5.0) 下载 **Java Guard** 压缩包。
2. 在资源管理器打开 `%USERPROFILE%\Zomboid\LocalTools\`（没有 `LocalTools` 就新建），把 `FastReloading050` 文件夹解压进去，保留里面的两个文件。
3. Steam 库右键 Project Zomboid → **管理 → 浏览本地文件**。备份 `ProjectZomboid64.json`，在原有的 `vmArgs` 数组末尾追加上面的 `-javaagent` 字符串，并在前一项末尾补逗号。把 `YOUR_NAME` 换成自己的 Windows 用户文件夹名；如果改过存档目录，等号两侧都用实际的绝对路径。不要删掉其他启动参数。
4. 照常从 Steam 启动。F9 切换档位，下一次动作生效。

**如果你同时使用了 [Alt+Tab Fix](https://steamcommunity.com/sharedfiles/filedetails/?id=3808982224)，保留它原来的 Steam 启动项和 `%command%`。** Java 参数只加在 `ProjectZomboid64.json` 里，不要再填进 Steam 启动项，也不需要另一个启动器。

**卸载：**先退出游戏，在 `vmArgs` 中移除这条 `-javaagent`，再删除保护器文件夹。Lua 模组可以继续使用。
