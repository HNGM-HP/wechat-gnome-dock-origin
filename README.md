# 微信 GNOME Dock 栏恢复修复

修复 Linux 版微信在 Ubuntu/GNOME 下关闭到托盘后，点击 Dock 栏图标无法重新弹出窗口的问题。

## 解决的问题

在 Ubuntu GNOME 桌面环境中，微信最小化后可以通过 Dock 栏图标正常恢复。

但如果点击微信窗口右上角的关闭按钮，微信会隐藏到系统托盘。此时再点击 Dock 栏里的微信图标，窗口不会重新弹出，只能手动点击右上角托盘图标恢复。

本项目就是为了解决这个体验问题：

> 微信关闭到托盘后，也可以通过 Dock 栏图标一键恢复窗口。

## 原因说明

微信关闭到托盘时，并不是普通的“最小化”。它会把窗口从窗口管理器中撤回，窗口状态变成 `Withdrawn`。

GNOME Dock 只能恢复普通最小化窗口，无法直接恢复这种 `Withdrawn` 状态的窗口。

| 操作 | 窗口状态 | Dock 栏能否恢复 |
| --- | --- | --- |
| 最小化 | `Iconic` / `_NET_WM_STATE_HIDDEN` | 可以 |
| 关闭到托盘 | `Withdrawn` | 不可以 |

同时，在微信已经运行时再次执行 `/usr/bin/wechat`，微信会直接退出，不会帮你恢复隐藏窗口。

## 修复思路

本项目提供一个微信启动包装脚本，用它替换 Dock 图标原本的启动命令。

当你点击 Dock 栏微信图标时：

1. 如果微信没有运行，就正常启动微信。
2. 如果微信已经运行，就查找微信的托盘 D-Bus 服务。
3. 通过 `org.kde.StatusNotifierItem.Activate` 模拟点击微信托盘图标。
4. 微信通过自己的托盘逻辑恢复窗口。

这样不是强行操作窗口，而是让微信自己把隐藏窗口恢复出来，所以比 `xdotool`、`wmctrl` 之类方案更稳定。

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `wechat-launcher.sh` | Dock 栏图标使用的微信启动脚本 |
| `wechat-toggle.sh` | 可选的快捷键唤出脚本 |
| `wechat.desktop` | 覆盖系统微信启动器的桌面入口文件 |

## 安装方法

在本项目目录下执行：

```bash
mkdir -p ~/.local/bin ~/.local/share/applications
cp wechat-launcher.sh ~/.local/bin/wechat-launcher.sh
cp wechat-toggle.sh ~/.local/bin/wechat-toggle.sh
cp wechat.desktop ~/.local/share/applications/wechat.desktop
chmod +x ~/.local/bin/wechat-launcher.sh ~/.local/bin/wechat-toggle.sh
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```

然后重新固定 Dock 栏图标：

1. 如果 Dock 栏里已经固定了微信，先取消固定。
2. 从应用列表里重新打开微信。
3. 在 Dock 栏中重新固定微信图标。

## 修改用户名路径

`wechat.desktop` 里的启动命令默认是：

```ini
Exec=/home/hp/.local/bin/wechat-launcher.sh
```

如果你的用户名不是 `hp`，需要把它改成你自己的路径，例如：

```ini
Exec=/home/你的用户名/.local/bin/wechat-launcher.sh
```

也可以改成：

```ini
Exec=/home/%u/.local/bin/wechat-launcher.sh
```

但更推荐直接写你的真实用户目录路径。

## 可选：设置快捷键唤出微信

项目里还提供了 `wechat-toggle.sh`，可以用来设置类似 Windows 微信的快捷键唤出功能。

例如设置 `Ctrl+Alt+W`：

```bash
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/name "'微信 (WeChat)'"
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/command "'$HOME/.local/bin/wechat-toggle.sh'"
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/binding "'<Ctrl><Alt>w'"
```

效果：

| 微信状态 | 快捷键效果 |
| --- | --- |
| 微信未运行 | 启动微信 |
| 微信已隐藏到托盘 | 恢复微信窗口 |
| 微信在后台 | 唤出微信窗口 |

如果 `custom0` 已经被其他快捷键占用，可以在 GNOME 设置里手动添加自定义快捷键，命令填写：

```bash
/home/你的用户名/.local/bin/wechat-toggle.sh
```

## 依赖要求

- 已安装 Linux 版微信，路径为 `/usr/bin/wechat`
- Ubuntu/GNOME 桌面环境
- 系统支持托盘图标
- `dbus-send`
- `pgrep`
- `python3-gi`

多数 Ubuntu GNOME 环境默认已经具备这些依赖。

## 为什么不用 xdotool 或 wmctrl

这些方案都试过，但不够可靠：

| 方案 | 问题 |
| --- | --- |
| `xdotool windowactivate` | 无法恢复 `Withdrawn` 状态窗口 |
| `xdotool windowmap` + `windowactivate` | 窗口可能出现透明、内容不刷新的问题 |
| `wmctrl -a` | 只能激活普通窗口，不能恢复托盘隐藏窗口 |
| 再次执行 `/usr/bin/wechat` | 微信直接退出，不恢复窗口 |

最终采用 D-Bus 激活托盘图标，是因为这条路径最接近用户手动点击托盘图标的行为。

## 排查方法

如果安装后点击 Dock 栏图标仍然不能恢复微信，可以按下面顺序检查。

### 1. 检查脚本是否有执行权限

```bash
chmod +x ~/.local/bin/wechat-launcher.sh
chmod +x ~/.local/bin/wechat-toggle.sh
```

### 2. 检查 desktop 文件路径是否正确

```bash
grep '^Exec=' ~/.local/share/applications/wechat.desktop
```

确认输出的路径指向你的真实用户目录。

### 3. 重新固定 Dock 图标

取消固定微信图标，然后从应用列表重新打开微信，再重新固定。

### 4. 重启 GNOME Shell 或重新登录

如果 desktop 文件没有立即生效，可以注销后重新登录。

### 5. 检查微信托盘服务是否存在

微信运行时执行：

```bash
dbus-send --session --type=method_call --print-reply \
  --dest=org.freedesktop.DBus /org/freedesktop/DBus \
  org.freedesktop.DBus.ListNames | grep StatusNotifierItem
```

如果没有任何输出，说明当前桌面环境可能没有暴露微信托盘的 `StatusNotifierItem` 服务。

## 注意事项

- 微信更新后可能会重新安装系统级 `/usr/share/applications/wechat.desktop`，但用户级 `~/.local/share/applications/wechat.desktop` 通常优先级更高。
- 如果 Dock 栏出现两个微信图标，检查 `wechat.desktop` 中是否保留了 `StartupWMClass=wechat`。
- 脚本会动态查找微信进程 PID，不需要手动修改 PID。
- 本项目只针对 Ubuntu/GNOME 下微信关闭到托盘后 Dock 无法恢复的问题。

## 许可证

MIT
