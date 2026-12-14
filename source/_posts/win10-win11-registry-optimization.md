---
title: Win10/Win11 系统全能优化注册表合集：13 个模块挨个拆一遍
date: 2026-12-09 21:40:00
updated: 2026-12-09 21:40:00
index_img: /文章配图/win10-win11-registry-optimization/01-module-risk.webp
tags:
  - Windows
  - 注册表
  - 系统优化
  - Windows11
categories:
  - ["win系统"]
keywords: 注册表优化,Win11美化,右键菜单,系统精简,隐私设置
description: 一份可以分模块导入的 Windows 注册表优化合集，覆盖任务栏美化、右键增强、菜单精简、资源管理器、隐私与安全开关，附风险分级、原文修正项和回滚办法。
---

## 前言

网上流传的这类"系统优化 .reg"通常有两个问题：一是写成一大坨，出问题不知道是哪一段；二是从 Word 或网页复制时反斜杠被吞掉、引号没转义，导入后要么报错，要么悄悄生成一堆无用的键。

这篇把同一套内容按功能拆成 13 个模块，每一块都独立成段，可以只导其中一段。顺手修掉了原文里 5 处会导致导入失败或失效的写法，也标出了哪些是 Win7/Win8 时代的遗产、在 Win11 上已经没有作用。

我的态度先摆在前面：**美化、右键增强、菜单精简这几块随便用；性能、隐私、服务这几块挑着用；安全类（Defender、防火墙、UAC、驱动签名）建议一条都不要导。** 后面每一节都会说明原因。

## 模块总览

| 模块 | 主要改动 | 收益 | 风险 |
| --- | --- | --- | --- |
| 一 任务栏美化 | 透明、秒表、主题色 | 立刻可见 | 无 |
| 二 护眼配色 | 窗口背景改豆沙绿 | 护眼 | 部分应用不跟随 |
| 三 右键增强 | 复制路径、记事本打开、取权限 | 效率 | 无 |
| 四 精简右键 | 删掉几十条菜单项 | 界面干净 | 只能靠备份回滚 |
| 五 新建菜单精简 | 删 ShellNew | 清单变短 | 有硬编码路径 |
| 六 资源管理器 | 快速访问、路径、预览、自动播放 | 顺手 | 无 |
| 七 开始菜单与通知 | 关推荐、隐藏图标 | 清爽 | 通知会全静音 |
| 八 UAC | 关闭用户账户控制 | 少弹窗 | 高，商店应用全挂 |
| 九 系统还原 | 关闭还原点 | 省空间 | 高，出问题没后悔药 |
| 十 遥测与错误报告 | 关数据上报 | 隐私 | 家庭版部分无效 |
| 十一 OneDrive / 小娜 / 录制 | 关同步、关 GameDVR | 省资源 | OneDrive 用户慎用 |
| 十二 Defender / SmartScreen | 关闭防护与信誉检查 | 没有 | 极高，别导 |
| 十三 自动运行与共享 | 禁 U 盘自动播放 | 安全 | 无 |

分界线大概是这样：**左边的闸刀随便推，右边那几个贴着红封条的不动。**

![十几个模块里，前半段随便推，最后三个碰不得](./文章配图/win10-win11-registry-optimization/01-module-risk.webp)

## 使用方法

**第一步：一个模块一个文件。** 不要全选存成一个 .reg。按模块分开存（`01-美化.reg`、`02-护眼.reg`……），哪天右键菜单被删多了，只回滚那一个文件就行。

**第二步：编码选 ANSI。** 记事本"另存为"时把编码从 UTF-8 改成 ANSI（也就是 GBK）。存成 UTF-8 且带 BOM 的话，中文菜单项会变成乱码；存成不带 `Windows Registry Editor Version 5.00` 首行的纯文本，双击会提示"并非有效的注册表脚本"。

**第三步：先备份。** 导入前在 regedit 里"文件 → 导出"，或者用命令行更省事：

```
reg export HKCU "%USERPROFILE%\Desktop\backup_hkcu.reg" /y
reg export HKLM "%USERPROFILE%\Desktop\backup_hklm.reg" /y
```

`[-HKEY_...]` 这类"删除"动作是不可逆的，删掉的键在原处不会留下任何痕迹，回滚时唯一能依靠的就是这两份备份。模块九会关掉系统还原，所以别指望"出问题还原一下"。

备份这件事，说到底就是把整棵注册表拓到一张纸上收进抽屉——改坏了，你能做的只有把那张纸盖回去。

![先拓一份，收进抽屉，出事才有一张纸能盖回去](./文章配图/win10-win11-registry-optimization/02-backup-rubbing.webp)

**第四步：让它生效。** 大部分改完要重启资源管理器（任务管理器 → Windows 资源管理器 → 重新启动），配色和 UAC 那几项要注销或重启。

## 一、任务栏与界面美化

这一组几乎全是开关，改了立刻能看见，试错成本最低。

- `UseOLEDTaskbarTransparency`：只对 OLED 屏或开了 HDR 的设备有实际观感，普通屏看不出差别。
- `ShowSecondsInSystemClock`：任务栏时钟显示秒。这是我用得最久的一条，微软至今没给图形开关。
- `EnableMtcUvc`：还原旧版音量弹窗。Win11 的音量面板已经重写，这条无效。
- 语言栏、超级按钮（Charms）、EdgeUI 那几条是 Win8/10 时代的遗产，Win11 上无害但也无效果。

```
Windows Registry Editor Version 5.00

; 任务栏透明度（OLED 设备观感更明显）
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced]
"UseOLEDTaskbarTransparency"=dword:00000001

; 任务栏时间显示秒
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced]
"ShowSecondsInSystemClock"=dword:00000001

; 还原旧版音量弹窗（Win11 无效）
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\MTCUVC]
"EnableMtcUvc"=dword:00000000

; 解决任务栏被屏幕键盘遮挡
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\StigRegKey\Typing\TaskbarAvoidanceEnabled]
"Enable"=dword:00000001

; 语言栏收进任务栏，去掉帮助按钮
[HKEY_CURRENT_USER\Software\Microsoft\CTF\MSUTB]
"ShowDeskBand"=dword:00000001
[HKEY_CURRENT_USER\Software\Microsoft\CTF\LangBar]
"ShowStatus"=dword:00000004
"ExtraIconsOnMinimized"=dword:00000000
[HKEY_CURRENT_USER\Software\Microsoft\CTF\LangBar\ItemState\{ED9D5450-EBE6-4255-8289-F8A31E687228}]
"DemoteLevel"=dword:00000003

; 开始菜单、任务栏、操作中心、标题栏都用主题色
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize]
"ColorPrevalence"=dword:00000001
[HKEY_CURRENT_USER\Software\Microsoft\Windows\DWM]
"ColorPrevalence"=dword:00000001

; 快捷方式不显示“快捷方式”后缀文字
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer]
"link"=hex:00,00,00,00

; 鼠标指到右上角不弹超级按钮（Win8 遗产）
[HKEY_CURRENT_USER\Software\Policies\Microsoft\Windows\EdgeUI]
"DisableCharms"=dword:00000001
```

最后那条 `link` 是二进制值，手抄容易错，建议直接用备份里导出的形式。改完注销才会刷新快捷方式名字。

## 二、护眼配色与窗口显示

`202 234 206` 就是流传很久的"豆沙绿"，对应 `#CAEACE`。它改的是经典窗口背景色，只对仍然使用系统画刷的老界面生效——记事本、部分系统对话框、一些老软件会变绿，浏览器、VS Code 这类自己画背景的应用不会跟。

```
Windows Registry Editor Version 5.00

; 豆沙绿护眼配色
[HKEY_CURRENT_USER\Control Panel\Colors]
"Window"="202 234 206"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\DefaultColors\Standard]
"Window"=dword:00caeace

; 显示受保护的系统文件时不再弹警告
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Folder\SuperHidden]
"WarningIfNotDefault"=-
```

第二段 `DefaultColors\Standard` 是 XP 时代的键，现在主要是兼容性作用，主效果来自 `HKCU\Control Panel\Colors`。`=-` 表示删除该值，所以第二块要重新导入备份才能还原。

## 三、右键菜单增强

四条实用项：复制路径、用记事本打开、右键取管理员权限、右键重启资源管理器。

有两处必须提醒。**一是命令里的引号要写成 `\"`。** 原文写的是 `@="mshta vbscript:clipboarddata.setdata("text","%1")(close)"`，内层引号没转义，regedit 会认为字符串在中途就结束了，导入直接报"格式错误"。**二是 `tskill` 已经是被微软标记弃用的命令**，Win11 部分版本里调不动 explorer，如果右键"重启资源管理器"没反应，把命令换成 `taskkill /f /im explorer.exe & start explorer` 即可。

```
Windows Registry Editor Version 5.00

; 右键：复制文件夹 / 文件路径
[HKEY_CLASSES_ROOT\Directory\shell\copypath]
@="复制文件夹路径"
[HKEY_CLASSES_ROOT\Directory\shell\copypath\command]
@="mshta vbscript:clipboarddata.setdata(\"text\",\"%1\")(close)"
[HKEY_CLASSES_ROOT\*\shell\copypath]
@="复制文件路径"
[HKEY_CLASSES_ROOT\*\shell\copypath\command]
@="mshta vbscript:clipboarddata.setdata(\"text\",\"%1\")(close)"

; 右键：用记事本打开
[HKEY_CLASSES_ROOT\*\shell\Notepad]
@="用记事本打开"
[HKEY_CLASSES_ROOT\*\shell\Notepad\Command]
@="notepad %1"

; 文件夹空白处右键：重启资源管理器
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\background\shell\RestartExplorer]
@="重启资源管理器"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\background\shell\RestartExplorer\Command]
@="tskill explorer"

; 右键：取得所有权（原版叫“获取最牛逼的权限”，这里改了名）
[HKEY_CLASSES_ROOT\*\shell\runas]
@="取得管理员权限"
[HKEY_CLASSES_ROOT\*\shell\runas\command]
@="cmd.exe /c takeown /f \"%1\" && icacls \"%1\" /grant administrators:F"
"IsolatedCommand"="cmd.exe /c takeown /f \"%1\" && icacls \"%1\" /grant administrators:F"
[HKEY_CLASSES_ROOT\Directory\shell\runas]
@="取得管理员权限"
"NoWorkingDirectory"=""
[HKEY_CLASSES_ROOT\Directory\shell\runas\command]
@="cmd.exe /c takeown /f \"%1\" /r /d y && icacls \"%1\" /grant administrators:F /t"
"IsolatedCommand"="cmd.exe /c takeown /f \"%1\" /r /d y && icacls \"%1\" /grant administrators:F /t"
```

"取得管理员权限"用的是 `takeown` + `icacls`，会真的把对象所有者改成 Administrators 并给你完全控制。这是**破坏性最大的一个右键项**：对系统目录误点一次，权限就回不去了。日常够用的话，建议只保留复制路径和记事本两条。

## 四、精简右键菜单

这一节全是删除（`[-HKEY_...]`）。删掉之后原生界面里没有任何"恢复默认"按钮，只能靠导入备份。所以导之前一定先导出 `HKCU` 和 `HKCR`。

```
Windows Registry Editor Version 5.00

; 去掉右键“打印”
[-HKEY_CLASSES_ROOT\batfile\shell\print]
[-HKEY_CLASSES_ROOT\cmdfile\shell\print]
[-HKEY_CLASSES_ROOT\fonfile\shell\print]
[-HKEY_CLASSES_ROOT\htmlfile\shell\print]
[-HKEY_CLASSES_ROOT\inffile\shell\print]
[-HKEY_CLASSES_ROOT\inifile\shell\print]
[-HKEY_CLASSES_ROOT\InternetShortcut\shell\print]
[-HKEY_CLASSES_ROOT\E.Document\shell\print]
[-HKEY_CLASSES_ROOT\JSEFile\Shell\Print]
[-HKEY_CLASSES_ROOT\JSFile\Shell\Print]
[-HKEY_CLASSES_ROOT\otffile\shell\print]
[-HKEY_CLASSES_ROOT\pfmfile\shell\print]
[-HKEY_CLASSES_ROOT\regfile\shell\print]
[-HKEY_CLASSES_ROOT\ttcfile\shell\print]
[-HKEY_CLASSES_ROOT\ttffile\shell\print]
[-HKEY_CLASSES_ROOT\txtfile\shell\print]
[-HKEY_CLASSES_ROOT\VBEFile\Shell\Print]
[-HKEY_CLASSES_ROOT\VBSFile\Shell\Print]
[-HKEY_CLASSES_ROOT\WSFFile\Shell\Print]
[-HKEY_CLASSES_ROOT\zapfile\shell\print]

; 去掉“包含到库中”“还原以前的版本”“共享”“授予访问权限”
[-HKEY_CLASSES_ROOT\Folder\shellex\ContextMenuHandlers\Library Location]
[-HKEY_CLASSES_ROOT\Directory\shellex\ContextMenuHandlers\{596AB062-B4D2-4215-9F74-E9109B0A8153}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\{596AB062-B4D2-4215-9F74-E9109B0A8153}]
[-HKEY_CLASSES_ROOT\AllFilesystemObjects\shellex\ContextMenuHandlers\{596AB062-B4D2-4215-9F74-E9109B0A8153}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\*\shellex\ContextMenuHandlers\ModernSharing]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\*\shellex\ContextMenuHandlers\Sharing]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\shellex\ContextMenuHandlers\Sharing]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\background\shellex\ContextMenuHandlers\Sharing]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\Sharing]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\LibraryFolder\background\shellex\ContextMenuHandlers\Sharing]

; 去掉磁盘右键的“启用 BitLocker”
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shell\encrypt-bde-elev]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shell\encrypt-bde]

; 去掉“兼容性疑难解答”
[-HKEY_CLASSES_ROOT\batfile\ShellEx\ContextMenuHandlers\Compatibility]
[-HKEY_CLASSES_ROOT\cmdfile\ShellEx\ContextMenuHandlers\Compatibility]
[-HKEY_CLASSES_ROOT\exefile\shellex\ContextMenuHandlers\Compatibility]
[-HKEY_CLASSES_ROOT\lnkfile\shellex\ContextMenuHandlers\Compatibility]
[-HKEY_CLASSES_ROOT\Msi.Package\shellex\ContextMenuHandlers\Compatibility]

; 去掉英特尔显卡右键
[-HKEY_CLASSES_ROOT\Directory\background\shellex\ContextMenuHandlers\igfxDTCM]
[-HKEY_CLASSES_ROOT\.library-ms]

; 去掉杀软右键、加密、便携设备、刻录、发送到磁盘驱动器
[-HKEY_CLASSES_ROOT\*\shellex\ContextMenuHandlers\EPP]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\shellex\ContextMenuHandlers\EPP]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\MenuMgr\ShellEx\ContextMenuHandlers\EPP]
[-HKEY_CLASSES_ROOT\*\shellex\ContextMenuHandlers\Open With EncryptionMenu]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\shellex\ContextMenuHandlers\EncryptionMenu]
[-HKEY_CLASSES_ROOT\*\MenuMgr\ShellEx\ContextMenuHandlers\Open With EncryptionMenu]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\MenuMgr\ShellEx\ContextMenuHandlers\{D6791A63-E7E2-4fee-BF52-5DED8E86E9B8}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\MenuMgr\ShellEx\ContextMenuHandlers\{fbeb8a05-beee-4442-804e-409d6c4515e9}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\MenuMgr\ShellEx\ContextMenuHandlers\EnhancedStorageShell]
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer]
"NoDrivesInSendToMenu"=dword:00000001
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\AllFilesystemObjects\shellex\ContextMenuHandlers\{474C98EE-CF3D-41f5-80E3-4AAB0AB04301}]

; 去掉“还原以前的版本”“共享”等另一批入口
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\shellex\ContextMenuHandlers\Offline Files]
@="{474C98EE-CF3D-41f5-80E3-4AAB0AB04301}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Folder\shellex\ContextMenuHandlers\Offline Files]
@="{474C98EE-CF3D-41f5-80E3-4AAB0AB04301}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\*\shellex\ContextMenuHandlers\Sharing]
@="{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\shellex\ContextMenuHandlers\Sharing]
@="{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Directory\background\shellex\ContextMenuHandlers\Sharing]
@="{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\Sharing]
@="{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\LibraryFolder\background\shellex\ContextMenuHandlers\Sharing]
@="{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}"

; 磁盘右键：去掉便携设备菜单
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\{fbeb8a05-beee-4442-804e-409d6c4515e9}]
@=""
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\{D6791A63-E7E2-4fee-BF52-5DED8E86E9B8}]
"{D6791A63-E7E2-4fee-BF52-5DED8E86E9B8}"="Portable Devices Menu"

; 去掉回收站的“固定到开始屏幕”
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Folder\shellex\ContextMenuHandlers\PintoStartScreen]
[-HKEY_CLASSES_ROOT\Folder\shellex\ContextMenuHandlers\{a2a9545d-a0c2-42b4-9708-a0b2badd77c8}]
```

三个副作用要先知道：删掉 `Sharing` 和 `ModernSharing` 之后，局域网里"右键共享文件夹"这个入口就没了，靠它给同事开共享的人别删；删掉 `EPP` 会连第三方杀软（火绒、360）的"扫描此项"一起消失；`NoDrivesInSendToMenu` 会让"发送到"里看不到 U 盘和本地磁盘。

顺带说明：这批 CLSID 在 Win11 的"显示更多选项"里依然生效，24H2 之后个别项被系统忽略，属正常现象。

删项和前面所有改动最大的区别是：它没有"改回默认"这个选项。撕下来那一张，装不回去。

![撕得下去，装不回来](./文章配图/win10-win11-registry-optimization/03-delete-irreversible.webp)

## 五、新建菜单精简

`ShellNew` 只控制"新建"菜单里出现什么，不碰文件关联——删掉 `.txt` 的 ShellNew，双击 txt 照样用记事本打开，只是右键"新建"里没有"文本文档"了。

```
Windows Registry Editor Version 5.00

; 删掉不常用的“新建”条目
[-HKEY_CLASSES_ROOT\.docx\WPS.Docx.6]
[-HKEY_CLASSES_ROOT\.pptx\WPP.PPTX.6]
[-HKEY_CLASSES_ROOT\.xlsx\ET.Xlsx.6]
[-HKEY_CLASSES_ROOT\.xdp\ShellNew]
[-HKEY_CLASSES_ROOT\.as\ShellNew]
[-HKEY_CLASSES_ROOT\.cpt\ShellNew]
[-HKEY_CLASSES_ROOT\.contact\ShellNew]
[-HKEY_CLASSES_ROOT\.jnt\jntfile\ShellNew]
[-HKEY_CLASSES_ROOT\.zip\ShellNew]
[-HKEY_CLASSES_ROOT\.ac6\ShellNew]
[-HKEY_CLASSES_ROOT\Briefcase\ShellNew]
[-HKEY_CLASSES_ROOT\.vnd\ShellNew]
[-HKEY_CLASSES_ROOT\.rtf\ShellNew]
[-HKEY_CLASSES_ROOT\.glr\ShellNew]
[-HKEY_CLASSES_ROOT\.bfc\ShellNew]
[-HKEY_CLASSES_ROOT\.bmp\ShellNew]
[-HKEY_CLASSES_ROOT\.wav\ShellNew]
[-HKEY_CLASSES_ROOT\.doc\ShellNew]
[-HKEY_CLASSES_ROOT\.doc\WordPad.Document.1\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.bfc\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.bmp\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.doc\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.rar\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.rtf\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.zip\ShellNew]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\FlashFXP.exe]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\moviemk.exe]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\mspaint.exe]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\shimgvw.dll]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\wordpad.exe]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Classes\Applications\zipfldr.dll]
```

后面那几条 `\Classes\.rar\ShellNew`、`.zip\ShellNew` 是把压缩包"新建"重新指向 WinRAR 的模板文件，**路径写死了 `C:\Program Files\WinRAR`**。没装 WinRAR、或者装在 D 盘，右键"新建压缩文件"会直接报错。这两段我建议直接删掉，需要的话在 WinRAR 设置里勾"外壳集成"更稳。

同理，用 WPS 或 Office 的人不要把 `.docx\WPS.Docx.6` / `.pptx` / `.xlsx` 那三行也删了，否则"新建 Word 文档"这个入口就没了。

## 六、资源管理器个性化

```
Windows Registry Editor Version 5.00

; 快速访问不显示常用文件夹和最近文件
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer]
"ShowFrequent"=dword:00000000
"ShowRecent"=dword:00000000

; 把“固定到快速访问”收进 Shift + 右键
[HKEY_CLASSES_ROOT\Folder\shell\pintohome]
"Extended"=""

; 此电脑不重复显示可移动磁盘
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\DelegateFolders\{F5FB2C77-0E2F-4A16-A381-3E560C68BC83}]
[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\DelegateFolders\{-F5FB2C77-0E2F-4A16-A381-3E560C68BC83}]
@="Removable Drives"

; 隐藏此电脑里的 3D 对象、下载、文档、图片、音乐、视频、桌面六个文件夹
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{0ddd015d-b06c-45d5-8c4c-f59713854639}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{35286a68-3c57-41a1-bbb1-0eae73d76c95}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{a0c69a99-21c8-4671-8703-7934162fcf1d}\PropertyBag]
"ThisPCPolicy"="Hide"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{31C0DD25-9439-4F12-BF41-7FF4EDA38722}\PropertyBag]
"ThisPCPolicy"="Hide"

; 资源管理器标题栏显示完整路径
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState]
"FullPath"=dword:00000001

; 关掉视频/音频缩略图预览（先放常用格式，其余按同样结构补）
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mp4\ShellEx\{e357fccd-a995-4576-b01f-234630154e96}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mp4\ShellEx\{BB2E617C-0920-11D1-9A0B-00C04FC2D6C1}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mkv\ShellEx\{e357fccd-a995-4576-b01f-234630154e96}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mkv\ShellEx\{BB2E617C-0920-11D1-9A0B-00C04FC2D6C1}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mp3\ShellEx\{e357fccd-a995-4576-b01f-234630154e96}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"
[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\.mp3\ShellEx\{BB2E617C-0920-11D1-9A0B-00C04FC2D6C1}]
@="{9DBD2C50-62AD-11D0-B806-00C04FD706EC}"

; 禁用自动播放
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers]
"DisableAutoplay"=dword:00000001
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer]
"NoDriveTypeAutoRun"=dword:000000dd

; 命令行补全用 Tab
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Command Processor]
"CompletionChar"=dword:00000040
```

视频预览那块原版把 `.3gp/.m4v/.mkv/.m4a/.mod/.avi/.wmv/.mpg/.mpeg/.mov/.mp3/.flac` 每个写两到三遍，一共六十多行，结构完全一样——把 `.mp4` 换成对应扩展名照抄即可，其中 `.avi/.wmv/.mpg/.mpeg` 还要多加一条 `\{3D1975AF-0FC3-463d-8965-4DC6B5A840F4}` 且值为空。

`ThisPCPolicy=Hide` 那七个 GUID 对应 3D 对象、下载、文档、图片、音乐、视频、桌面，只影响"此电脑"里的显示，文件还在原处。还原时把 `Hide` 改成 `Show`。

最后两条 `AlwaysUnloadDll` / `ReportAndContinue` 是 XP 时代的"内存优化"，在现代 Windows 上基本无感，可以跳过。

## 七、开始菜单、通知与托盘图标

```
Windows Registry Editor Version 5.00

; Win+X 菜单恢复“命令提示符”
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced]
"DontUsePowerShellOnWinX"=dword:00000001
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Xaml]
"AllowFailFastOnAnyFailureF"=dword:00000000

; 开始菜单不显示应用建议
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager]
"SystemPaneSuggestionsEnabled"=dword:00000000
"SubscribedContent-338388Enabled"=dword:00000000
"SubscribedContent-338389Enabled"=dword:00000001

; 不再“突出显示新安装的程序”
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced]
"Start_NotifyNewApps"=dword:00000000

; 隐藏任务视图按钮
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced]
"ShowTaskViewButton"=dword:00000000

; 关闭通知中心
[HKEY_CURRENT_USER\Software\Policies\Microsoft\Windows\Explorer]
"DisableNotificationCenter"=dword:00000001
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer]
"HideSCAHealth"=dword:00000001
"HideSCANetwork"=dword:00000001

; 任务栏去掉“人脉”
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People]
"PeopleBand"=dword:00000000
[-HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People\ContactPanel]

; 关闭 Win10 消息通知
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell]
"UseActionCenterExperience"=dword:00000000
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell\Launcher]
"DisableLightDismiss"=dword:00000001

; 不自动推送安装消费级应用
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\CloudContent]
"DisableWindowsConsumerFeatures"=dword:00000001
```

`DisableNotificationCenter=1` 之后点右下角时钟不会有任何反应，微信、邮件、日历提醒也一起消失——这大概是这一节里最容易后悔的一条。`HideSCAHealth` 会把盾牌图标藏起来，但安全中心本身照常工作。

## 八、UAC 与管理员令牌

先说结论：**这一节最大的坑是 `EnableLUA=0`。** 它不止是"不弹窗"，在 Win10/11 上会导致 Microsoft Store 应用全部无法启动、Edge 与"设置"闪退、部分安装包装到一半失败。网上大量"优化后商店打不开"的求助都出在这里。

想少弹几次，正确做法是把 UAC 滑块往下调一格（"设置 → 账户 → 更改用户账户控制设置"），而不是改注册表。

```
Windows Registry Editor Version 5.00

; 让内置 Administrator 也走 UAC 令牌
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System]
"ConsentPromptBehaviorAdmin"=dword:00000005
"PromptOnSecureDesktop"=dword:00000001
"FilterAdministratorToken"=dword:00000001

; 【不建议】关闭 UAC，会导致商店应用无法运行
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System]
"ConsentPromptBehaviorAdmin"=dword:00000000
"EnableLUA"=dword:00000000

; 【不建议】打开 exe/bat/reg 时不再给安全提示
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Policies\Associations]
"ModRiskFileTypes"=".bat;.exe;.reg;.vbs;.chm;.msi;.js;.cmd"
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Associations]
"ModRiskFileTypes"=".bat;.exe;.reg;.vbs;.chm;.msi;.js;.cmd"
```

注意这两组写在同一个键下，后导入的会覆盖前面的 `ConsentPromptBehaviorAdmin`，别把两段一起塞进一个文件。

最后那条 `ModRiskFileTypes` 是把 `.exe/.bat/.reg` 从"高风险类型"名单里拿掉，这样一来随便从哪儿双击一个 exe 都不会再提示。这是木马最希望看到的设置，我把它列在这里只是为了说明它存在，不建议导入。

"少弹一次窗"和"把门拆掉"之间差着一整扇门板——门板后面那排应用，是跟着门一起倒的。

![弹窗没了，门后那排应用跟着一起倒](./文章配图/win10-win11-registry-optimization/04-uac-door.webp)

## 九、关闭系统还原与自动维护

```
Windows Registry Editor Version 5.00

; 关闭系统还原
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore]
"RPSessionInterval"=dword:00000000
"DisableSR"=dword:00000001
"CreateFirstRunRp"=dword:00000000
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SPP\Clients]
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore]
"DisableSR"=dword:00000001
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Installer]
"LimitSystemRestoreCheckpointing"=dword:00000001

; 关闭应用自动备份
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\SettingSync]
"EnableBackupForWin8Apps"=dword:00000000

; 禁止自动维护计划
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\ScheduledDiagnostics]
"EnabledExecution"=dword:00000000
```

省下的空间大概几 GB，代价是系统更新或装驱动翻车后没有"时光机"，最后只能进恢复环境重置。我的做法相反：把还原点上限压到 3%，而不是关掉它。真正想省空间，删 `C:\Windows\SoftwareDistribution\Download` 和休眠文件更划算（`powercfg -h off`）。

## 十、遥测、错误报告与兼容性助手

```
Windows Registry Editor Version 5.00

; 关闭遥测（仅企业版/教育版生效，家庭版最低为 1）
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DataCollection]
"AllowTelemetry"=dword:00000000

; 关闭程序兼容性助手
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppCompat]
"DisablePCA"=dword:00000001

; 关闭错误报告
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting]
"Disabled"=dword:00000001
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\PCHealth\ErrorReporting]
"DoReport"=dword:00000000
"ShowUI"=dword:00000000
[HKEY_CURRENT_USER\Software\Policies\Microsoft\Windows\Windows Error Reporting]
"LoggingDisabled"=dword:00000001

; 关闭客户体验改善计划
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\SQMClient\Windows]
"CEIPEnable"=dword:00000000
```

`AllowTelemetry` 在家庭版和专业版会被系统强行提到 1（基本），只有企业版、教育版能压到 0，别指望它真的"完全不上报"。

原文里还有三条删 `Speech`、`Speech Virtual`、`Speech_OneCore` 的条目，我没有放进来：那是用户级语音配置，删掉之后讲述人、语音识别要重新初始化，收益却几乎为零。

## 十一、OneDrive、小娜与游戏录制

```
Windows Registry Editor Version 5.00

; 降低 TimeBroker 的空闲唤醒（会影响部分后台任务，谨慎）
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\TimeBroker]
"Start"=dword:00000004

; 关闭游戏录制 GameDVR
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\GameDVR]
"AppCaptureEnabled"=dword:00000000
[HKEY_CURRENT_USER\System\GameConfigStore]
"GameDVR_Enabled"=dword:00000000

; 关闭 OneDrive 文件同步
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\OneDrive]
"DisableFileSyncNGSC"=dword:00000001

; 关闭小娜
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Windows Search]
"AllowCortana"=dword:00000000
```

`DisableFileSyncNGSC=1` 之后 OneDrive 客户端会弹"你的组织不允许使用 OneDrive 同步"，已经同步的文件夹停在原地不再更新。局域网里被 IT 策略管着的电脑判断不了是策略还是你自己改的，一样会报这个错，所以域环境别碰这条。

## 十二、Defender 与 SmartScreen

这一节我单独拎出来，因为它和前面十二节的性质不一样：前面是"让界面更好用"，这一节是"拆掉防护"。

```
Windows Registry Editor Version 5.00

; 【不建议导入】关闭 Defender 实时防护
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows Defender]
"DisableAntiSpyware"=dword:00000001
"DisableRoutinelyTakingAction"=dword:00000001

; 【不建议导入】关闭 SmartScreen 与钓鱼筛选
[HKEY_CURRENT_USER\SOFTWARE\Microsoft\Internet Explorer\PhishingFilter]
"EnabledV9"=dword:00000000
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer]
"SmartScreenEnabled"="off"
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\MicrosoftEdge\PhishingFilter]
"EnabledV9"=dword:00000000
```

三点实话。第一，**`DisableAntiSpyware` 从 Windows 10 20H2 起就被"防篡改保护"挡住了**，导入后大概率什么都不发生，只在很老的版本上有效。第二，如果它真生效了，你现在就是裸奔状态，而 SmartScreen 那条的影响更大：它是下载 exe、打开压缩包时唯一会拦一下的东西，钓鱼站点投递的木马基本都靠这一步进去。第三，Defender 本身占用并不高，真要减负，用"排除项"把编译目录、虚拟机镜像、游戏盘排除掉，效果比关掉它好得多，也安全得多。

要关的话系统设置里就有开关，不需要改注册表——这条路径我写在这里，但依旧不建议走。

## 十三、自动运行、U 盘、默认共享与网络探测

```
Windows Registry Editor Version 5.00

; 禁止所有驱动器自动运行（只保留光盘）
[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer]
"NoDriveTypeAutoRun"=dword:000000ff
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer]
"NoDriveTypeAutoRun"=dword:000000ff

; 禁用 USB 存储设备（键鼠不受影响）
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\USBSTOR]
"Start"=dword:00000004

; 关闭 C$ / ADMIN$ 等默认共享
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters]
"AutoShareWks"=dword:00000000
"AutoShareServer"=dword:00000000

; 禁止匿名枚举账户与共享
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa]
"restrictanonymous"=dword:00000001
"NoLMHash"=dword:00000001

; 关闭 ICMP 重定向与源路由
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters]
"EnableICMPRedirect"=dword:00000000
"DisableIPSourceRouting"=dword:00000002
```

这里有个隐藏冲突：**模块六把 `NoDriveTypeAutoRun` 设成 `dd`（只对未知类型生效），模块十三设成 `ff`（对所有驱动器生效）**，两个文件一起导，后导入的赢。我的建议是只保留 `ff` 这一份，别让两份配置互相打架。

`USBSTOR` 的 `Start=4` 会让所有 U 盘和 USB 移动硬盘不再识别，键鼠、打印机、网卡这些 HID 和 USB 复合设备不受影响。需要拷文件的机器别导这段，或者临时把 `Start` 改回 `3` 再重启。

`AutoShareWks=0` 只是关掉隐藏共享，重启后 `net share` 里就看不到 `C$`，但已经被挂载的连接不受影响。域环境里如果有部署脚本依赖 `ADMIN$` 复制文件，会因此失败。

## 附录一：服务禁用清单

流传的"优化脚本"里另一大块是关服务。注册表里改服务就是往 `HKLM\SYSTEM\CurrentControlSet\Services\<服务名>` 写 `"Start"`：`2` 自动、`3` 手动、`4` 禁用。直接改注册表不如 `sc config <服务名> start= disabled` 来得稳，改完必须重启。

| 服务名 | 显示名 | 默认 | 建议 |
| --- | --- | --- | --- |
| DiagTrack | 连接用户体验和遥测 | 自动 | 可禁用 |
| dmwappushservice | WAP 推送消息路由 | 手动 | 可禁用 |
| SysMain | SysMain（原 Superfetch） | 自动 | SSD 可禁用，机械盘别动 |
| WSearch | Windows Search | 自动 | 禁用后开始菜单搜不到文件 |
| WerSvc | Windows 错误报告 | 手动 | 可禁用 |
| Fax | 传真 | 手动 | 可禁用 |
| MapsBroker | 下载地图管理器 | 自动 | 可禁用 |
| RetailDemo | 零售演示服务 | 手动 | 可禁用 |
| WMPNetworkSvc | WMP 网络共享 | 手动 | 可禁用 |
| TrkWks | 分布式链接跟踪客户端 | 自动 | 可禁用 |
| Spooler | Print Spooler | 自动 | 有打印机就留着 |
| WpnService | Windows 推送通知 | 自动 | 禁用后所有通知失效 |
| XblAuthManager / XblGameSave / XboxNetApiSvc / XboxGipSvc | Xbox 相关 | 手动 | 不玩游戏可禁用 |
| RemoteRegistry | 远程注册表 | 禁用 | 保持禁用 |
| W32Time | Windows 时间 | 手动 | 域环境必须保留 |

宁可少关。SysMain 和 WSearch 两个服务是论坛里争议最大的：前者在 8GB 内存的机器上确实能缓解卡顿，后者决定了你按 Win 键能不能搜到文件。机器不算老的话，关掉 DiagTrack、WerSvc、Fax、MapsBroker 这几个就够了。

## 附录二：网络与 IE 的老参数

这一组是最典型的"看起来专业、实际收益接近于零"。放在这里是因为很多人搜得到，我给个判断依据：千兆内网、光纤入户的环境下，下面这些值改与不改，测速结果差不出 3%。

```
Windows Registry Editor Version 5.00

; IE / 系统 HTTP 并发连接数
[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Internet Settings]
"MaxConnectionsPerServer"=dword:00000010
"MaxConnectionsPer1_0Server"=dword:00000010

; TCP 端口与 TIME_WAIT（老式调参，现代系统上收益极小）
[HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters]
"MaxUserPort"=dword:0000fffe
"TcpTimedWaitDelay"=dword:0000001e

; IE 关掉脚本调试器和页面动画
[HKEY_CURRENT_USER\Software\Microsoft\Internet Explorer\Main]
"Disable Script Debugger"="yes"
"Play_Animations"="no"
```

## 常见问题

**双击提示"并非有效的注册表脚本"。** 三种原因：文件头缺 `Windows Registry Editor Version 5.00`；存成了 UTF-8 且带 BOM；里面混了全角标点。尤其是注释——**`.reg` 只认半角分号 `;`**，从网页复制时"；"这种全角分号会让整行变成非法语句，导入直接中断。

**导进去了但没变化。** 先重启资源管理器，配色和 UAC 类要注销。如果还没变化，多半是这个键在新版本已经失效：`EnableMtcUvc`、`DisableCharms`、`PeopleBand`、`UseOLEDTaskbarTransparency` 在 Win11 上都属于这一类。

**Win11 右键里看不到新增项。** Win11 默认是新版精简菜单，新增的 `shell` 项被折叠到"显示更多选项"里。想直接回到经典菜单，加这一段（24H2 起微软在部分版本上做了限制）：

```
Windows Registry Editor Version 5.00

[HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32]
@=""
```

**怎么撤销。** 有备份就双击备份文件覆盖回去。没有备份的话：键值类（`dword`）改回原值即可，删项类（`[-HKEY_...]`）只能重建——这也是我一直强调"一个模块一个文件、导入前先导出"的原因。

**要不要上"一键优化"工具。** 不要。这类工具的问题不在于它改错了什么，而在于它一次改两百项、不给清单、不留备份，出问题你连从哪儿查都不知道。上面这十三个模块，挑三四个真正用得上的，比全导一遍安全得多。

## 最后

如果只让我留五条，我会留：任务栏显示秒、右键复制路径、关闭自动播放、开始菜单关推荐、精简"新建"菜单。剩下的要么收益看运气，要么代价是一个下午的重装。

![只挑五条装进口袋，其余留在原地](./文章配图/win10-win11-registry-optimization/05-five-kept.webp)

改注册表这件事，成本从来不在"改"，而在"改错了怎么回去"。