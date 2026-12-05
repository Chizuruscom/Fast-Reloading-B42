### Optional Java timing guard

The Lua mod works by itself. The guard is only needed to speed up directly loaded firearms, chambering, racking, and clearing the chamber. This is an experimental **Windows / Build 42.22.2 / single-player** feature tested at 8×. Project Zomboid does not officially support Java mods; see [The Indie Stone's Java modding note](https://projectzomboid.com/blog/news/2026/10/a-note-on-java-mods-and-modding/).

1. Close the game and back up your save and the game's `ProjectZomboid64.json`.
2. Download the Java Guard ZIP from [v0.5.0 Releases](https://github.com/Chizuruscom/Fast-Reloading-B42/releases/tag/v0.5.0). Extract the `FastReloading050` folder into `%USERPROFILE%/Zomboid/LocalTools/`. It contains `WeaponTimingAgent.jar` and the opt-in marker `original-save-approved`.
3. In the game's `ProjectZomboid64.json`, add **one** new string to the existing `vmArgs` array. Replace `YOUR_NAME` and adjust both paths if you use a different save directory. Leave existing entries intact.

```json
"-javaagent:C:/Users/YOUR_NAME/Zomboid/LocalTools/FastReloading050/WeaponTimingAgent.jar=C:/Users/YOUR_NAME/Zomboid"
```

4. Launch normally from Steam and choose a tier with F9. Start with the verified 8× tier. Without a working guard, the mod keeps direct loading, unloading, and cycling at normal speed.

**Uninstall:** close the game, remove that JVM argument (or restore your launcher-config backup), then delete the optional Java guard files. Deleting only the JAR while leaving the argument can prevent the game from launching. After a game update, disable the guard until compatibility has been checked. The Lua mod does not need to be removed.

### Build from source

From this directory, use JDK 25 and the installed game's `projectzomboid.jar`. The resulting guard JAR contains only the mod's classes, not the game.

```powershell
$gameJar = 'C:/Program Files (x86)/Steam/steamapps/common/ProjectZomboid/projectzomboid.jar'
New-Item -ItemType Directory -Path classes
javac -classpath $gameJar -d classes WeaponTimingAgent.java WeaponTiming.java
jar --create --file WeaponTimingAgent.jar --manifest agent-manifest.mf -C classes .
```
