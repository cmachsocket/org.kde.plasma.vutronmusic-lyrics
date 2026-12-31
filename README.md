# Notice
Forked from [repo](https://github.com/LiYulin-s/org.kde.plasma.ypm-lyrics)

由于VutronMusic一直没有KDE插件于是怒学一天qml来fork一个项目适配kde奈何kde寥寥无几的开发资料使我寸步难行最终拼尽全力还是战胜了配置窗口

配置窗口的代码参考了[这里](https://github.com/zsiothsu/org.kde.plasma.yesplaymusic-lyrics)


## Installation:

手动安装：

```bash
git clone https://github.com/cmachsocket/org.kde.plasma.vutronmusic-lyrics.git
cd qtodo
make install # use 'make clean' to uninstall
```
or you can copy the folder to `~/.local/share/plasma/plasmoids/` manually.

通过AUR安装：

```bash
yay -S plasma6-applets-vutronmusic-lyrics
```

## update:

2025-12-16 : 添加了最大窗口大小和固定窗口大小的选项，并修复了歌词在前奏的时候仍然显示上一句歌词的问题。没有第二行的时候第一行居中。现在可以通过make命令来管理插件的安装和卸载。

2025-12-17 : 现已加入AUR

2025-12-21 : 修复了新版本下从有歌词切换到无歌词时歌词不消失的问题

2026-8-19 : 修复了vutronmusic退出后歌词仍然显示的问题

2026-9-20 : 添加了端口设置选项，添加了罗马音选项

2026-10-08 : 使用正则表达式匹配歌词
2026-12-27 : 修复 vutronmusic 未运行时每 100ms 请求并大量输出 `Error: 0` 日志的问题：请求超时保护、不可达时降为每 2s 重试且只记录一次日志、JSON 解析与歌词解析容错；修复 flush time 配置项绑定名不匹配导致设置不生效；端口设置从 1 开始并标注默认 41830。

2026-12-31 : 重构歌词解析，直接使用全局正则匹配 LRC 行，不再切分成数组；兼容 `[mm:ss:xx]` 冒号时间戳。

2026-12-31.1 : 修复部分歌词使用 `[mm:ss:xx]` 冒号时间戳时无法显示的问题。
