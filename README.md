# 金铲铲之战 PlayCover 麦克风修复

解决在 Mac 上用 PlayCover 玩金铲铲之战时，系统已经允许麦克风，游戏仍提示“您拒绝了麦克风权限”的问题。

> **有封号风险，请先看完这一段。** 插件会加载进游戏进程，并在运行时替换引擎的一个函数，反作弊可能把它当成篡改。请只用小号，风险自负。本项目不提供任何隐藏或绕过检测的功能，也与腾讯、Riot Games、PlayCover 无关。

## 测试情况

只在一台机器上测过：金铲铲之战 1.15.36、PlayCover 4.0.0 预发布版、macOS 27、Apple 芯片。提示消失，系统日志显示游戏开始录音。其他版本未测试。

## 安装

1. 退出游戏。
2. 需要带 **Custom Plugins** 功能的 PlayCover（4.0.0 起）。
3. PlayCover → 金铲铲之战 → 设置 → 杂项 → **Custom Plugins** → 添加 `MicStatusFix.dylib`。
4. 建议在同一个应用的设置里打开麦克风权限同步检查（`checkMicPermissionSync`），测试时它是打开的。
5. 从 PlayCover 启动游戏，弹出麦克风请求时点允许。

**卸载：** 退出游戏，在同一位置移除插件。插件对所有账号生效，登录大号前请先移除。

## 原理

这个版本的游戏在麦克风权限上有两个问题，都出在 Unity 引擎的底层函数里：

| | 问题一：不会自己问 | 问题二：假装回答 |
|---|---|---|
| 游戏该做什么 | 向 macOS 申请麦克风权限 | 查询 macOS 有没有允许 |
| 实际做了什么 | 申请函数是空的，**从来没有问过系统** | 查询函数**没有真的去查**，直接回答“拒绝” |
| 你看到的现象 | 不弹请求，系统的麦克风列表里没有金铲铲 | 系统里已经允许，游戏仍提示“您拒绝了麦克风权限” |
| 插件怎么处理 | 还没决定过权限时，替游戏向 macOS 申请，由你选择 | 换成真的会去查的函数，返回 macOS 的真实状态 |

假装回答的是游戏原来的函数，不是插件。插件不伪造授权：系统里没有允许，游戏得到的仍是“没有权限”。

技术细节：插件通过引擎导出的 `il2cpp_add_internal_call`，重新登记 `Application.HasUserAuthorization`。它不修改硬盘上的游戏文件，不读写对局数据，不碰安全组件。

## 自己编译

需要 Xcode。运行 `./build.sh`，会编译插件并用模拟引擎测试，不需要游戏。

## 看日志

```bash
/usr/bin/log show --last 5m --info --predicate 'subsystem == "local.mic-status-fix"'
```

正常会看到 `registered=1`；点房间麦克风后会看到 `macOS status=3`（已允许）。

## 参考

- [PlayTools #193](https://github.com/PlayCover/PlayTools/pull/193)：麦克风权限同步，以及对这个问题的早期分析
- [PlayCover-JKChess-Microphone-Fix](https://github.com/yihao97/PlayCover-JKChess-Microphone-Fix)：旧版本的二进制补丁

## 许可证

[MIT](LICENSE)
