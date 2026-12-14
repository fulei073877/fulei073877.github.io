---
title: "Windows 通过 WebDAV 挂载注意事项"
date: 2026-12-09 10:00:00
index_img: /文章配图/webdav配图/01-http被封.webp
categories:
    - ["win系统"]
tags:
- "WebDAV"
- "Windows"
- "注册表"
excerpt: "Windows 挂载 WebDAV 默认被两道闸门拦住：HTTP 被禁用、单文件上限 50M。两处都在同一个注册表位置，改完记得重启 WebClient 服务。"
---

# Windows 通过 WebDAV 挂载注意事项

> WebDAV 在 Windows 上不是不能用，而是默认被两道闸门拦着：HTTP 协议被关掉、单文件被卡在 50M。两处都在同一个注册表位置，改完都别忘了重启 `WebClient` 服务。

## 一、两种挂载方式

在 Windows 上挂 WebDAV，常见两条路：

1. **系统自带**：在「文件资源管理器」里添加网络位置，填 HTTP 或 HTTPS 地址。HTTPS 直接可用；HTTP 需要先改注册表把服务打开。
2. **第三方客户端**：装一个支持 WebDAV 的文件管理工具，比如 RaiDrive、WinSCP、FileZilla。

区别在于：走系统自带的映射，挂上之后在资源管理器里就是一个盘符或网络位置，任何程序都能直接读写；走客户端，则多一层软件界面，但对协议和证书的兼容通常更宽松。

不管选哪条，只要用的是 HTTP，第一节的注册表都得改。

![HTTPS 的门开着，HTTP 的门被钉死，要自己撬开](./文章配图/webdav配图/01-http被封.webp)

## 二、开启 HTTP

Windows 默认不允许通过 HTTP 协议连接 WebDAV 服务，得手动放行。

1. 按 `Win + R` 打开运行窗口，输入 `regedit`，回车打开注册表编辑器。
2. 把下面这行路径粘贴到地址栏，回车：

   ```
   计算机\HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\WebClient\Parameters
   ```

3. 在右侧找到 `BasicAuthLevel`，双击，把「数值数据」改成 `2`，确定。
4. 再按 `Win + R`，输入 `services.msc`，回车打开服务窗口。
5. 找到 `WebClient`，右键选择**重新启动**。

第 5 步是最容易被跳过的一步。注册表改完只是把参数写进了磁盘，正在跑的服务仍然拿着旧配置——不重启，前面的操作等于没做。

![改完不等于生效，机器得重新转起来](./文章配图/webdav配图/02-重启服务.webp)

> 如果 `WebClient` 是「已停止」状态，右键「启动」即可；「启动类型」建议保持默认的「手动」，它会随第一次访问 WebDAV 自动拉起。

## 三、解决「文件大小超出限制」

挂载成功后，往里面拖一个稍大的文件，可能会弹出：

```
错误 0x800700DF: 文件大小超出允许的限制，无法保存。
```

这是 WebDAV 客户端的单文件上限在起作用，默认只有 **50M**。改法还是同一个注册表位置：

1. `Win + R` → `regedit`。
2. 依旧定位到：

   ```
   计算机\HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\WebClient\Parameters
   ```

3. 找到 `FileSizeLimitInBytes`，双击，把默认值 `2faf080` 改成 `ffffffff`，确定保存。
4. 同样要 `Win + R` → `services.msc` → 找到 `WebClient` → **重新启动**。

注意这里填的是**十六进制**，换算关系如下：

| 项 | 十六进制 | 十进制 | 实际含义 |
| --- | --- | --- | --- |
| 默认值 | `2faf080` | `50000000` | 约 50M |
| 修改后 | `ffffffff` | `4294967295` | 约 4G |

也就是说，这一个值把单文件上限从 50M 抬到了 4G——它是 32 位无符号整数的天花板，再往上就没有空间了。

![箱子比门框宽，抽掉 50M 那根短杆才过得去](./文章配图/webdav配图/03-上限放开.webp)

## 四、小结

- 两个坑，**一个位置**：`HKLM\SYSTEM\CurrentControlSet\Services\WebClient\Parameters`
- 两个键值：`BasicAuthLevel = 2`（开 HTTP）、`FileSizeLimitInBytes = ffffffff`（放开到 4G）
- 一条铁律：**改完注册表就重启 `WebClient`**，否则不生效
- 改注册表前建议先导出备份，出问题能回滚
- 生产环境优先用 HTTPS；HTTP 会让账号密码明文过网

