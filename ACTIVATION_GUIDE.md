# Owjdxb 激活指南

## 快速激活（推荐方式）

### 步骤 1：安装服务

```bash
chmod +x install_from_fpk.sh
sudo ./install_from_fpk.sh owjdxb_fnos_x64_4.0.3-447.fpk
```

安装完成后选择启动服务（y），脚本会自动显示激活链接。

### 步骤 2：获取激活 URL

安装脚本会自动显示激活 URL，形如：
```
https://yc.iepose.com/jdxb_server_pc_v3/?client=onewu&hostname=aliyun99&pid=...&t=...&s=...
```

### 步骤 3：在浏览器中激活

1. **复制**激活 URL
2. 在 **Windows/Mac 电脑**的浏览器（Chrome/Firefox/Edge）中打开
3. 按照控制台提示完成设备激活和绑定

---

## 后续获取激活 URL

如果需要再次获取激活 URL：

### 方法 1：使用专用工具（推荐）

```bash
chmod +x get_activation_url.sh
./get_activation_url.sh
```

输出示例：
```
========================================
Owjdxb Activation URL Retriever
========================================

Service is running

Retrieving activation URL...

Success!

==========================================
Activation URL:

https://yc.iepose.com/jdxb_server_pc_v3/?client=onewu&hostname=aliyun99&pid=779C4665023A9364OW&t=526454071&s=1405498208

==========================================

Instructions:
1. Copy the URL above
2. Open it in your browser (Chrome/Firefox/etc.)
3. Follow the activation steps on the console

URL saved to: /opt/apps/owjdxb/etc/activation_url.txt

URL Components:
  Console: https://yc.iepose.com/
  Hostname: aliyun99
  Device ID: 779C4665023A9364OW
```

### 方法 2：使用信息查看工具

```bash
./show_access_info.sh
```

会在输出中包含激活 URL。

### 方法 3：手动获取

```bash
curl -I http://localhost:9118 | grep Location
```

或者：
```bash
curl -I http://127.0.0.66:9118 2>/dev/null | grep -i "^Location:" | awk '{print $2}'
```

### 方法 4：查看保存的文件

激活 URL 会保存在：
```bash
cat /opt/apps/owjdxb/etc/activation_url.txt
```

---

## 激活 URL 说明

### URL 格式

```
https://yc.iepose.com/jdxb_server_pc_v3/?client=onewu&hostname=HOSTNAME&pid=DEVICE_ID&t=TIMESTAMP&s=SIGNATURE
```

### 参数说明

- **client**: 客户端类型（onewu = 节点小宝）
- **hostname**: 服务器主机名
- **pid**: 设备唯一ID（每台设备不同）
- **t**: 时间戳
- **s**: 签名（用于验证）

### 重要说明

1. **每台设备的 URL 不同**
   - 由设备的 machine-id 生成
   - 不能用其他设备的 URL

2. **URL 有效期**
   - URL 长期有效
   - 除非重装系统或更改 machine-id

3. **URL 是动态的**
   - 每次服务重启时间戳（t）和签名（s）会变化
   - 但激活状态不受影响

---

## 常见问题

### Q1: 激活 URL 获取失败

**检查服务状态：**
```bash
systemctl status owjdxb
```

**如果未运行，启动服务：**
```bash
systemctl start owjdxb
# 或
/opt/apps/owjdxb/manage.sh start
```

**等待几秒后重试：**
```bash
sleep 3
./get_activation_url.sh
```

### Q2: 激活后需要再次获取 URL 吗？

不需要。激活只需要做一次。之后：
- 设备信息已绑定到控制台
- 可以直接登录 https://yc.iepose.com/ 查看设备
- 除非需要重新绑定或解绑

### Q3: URL 可以分享给其他人吗？

**不建议！** URL 包含设备的唯一标识：
- 其他人用这个 URL 可以绑定你的设备到他们的账号
- 仅在自己的浏览器中使用

### Q4: 激活后服务器重启会丢失吗？

不会。激活信息保存在：
- 控制台服务器（yc.iepose.com）
- 本地数据目录（/opt/apps/owjdxb/var/store/）

设置开机自启后，重启服务器会自动恢复连接。

### Q5: 如何查看激活状态？

**方法 1：访问控制台**
打开 https://yc.iepose.com/ 登录查看设备列表

**方法 2：查看服务日志**
```bash
journalctl -u owjdxb -n 50
```

查找是否有连接成功的日志。

---

## 激活流程图

```
[安装 FPK]
    ↓
[启动服务]
    ↓
[获取激活 URL] ← 服务返回 302 重定向
    ↓
[复制 URL]
    ↓
[在浏览器打开] ← Windows/Mac 浏览器
    ↓
[iepose.com 控制台]
    ↓
[登录/注册账号]
    ↓
[绑定设备]
    ↓
[激活完成] → 可以远程管理设备
```

---

## 使用场景

激活后，你可以通过 iepose.com 控制台：

1. **远程桌面** - 从任何地方访问服务器桌面
2. **内网穿透** - 将内网服务暴露到公网
3. **文件传输** - 远程上传下载文件
4. **远程唤醒** - 唤醒关机的设备
5. **设备监控** - 查看设备在线状态和资源使用

---

## 文件位置

所有相关文件：

```
/opt/apps/owjdxb/
├── etc/
│   └── activation_url.txt          # 保存的激活 URL
├── var/
│   └── store/                       # 激活后的数据存储
└── manage.sh                        # 管理脚本

/root/fn/                            # 或你的安装目录
├── get_activation_url.sh            # 获取激活 URL 工具
└── show_access_info.sh              # 查看访问信息工具
```

---

## 总结

获取激活 URL 的最简单方法：

```bash
# 一键获取
./get_activation_url.sh

# 复制输出的 URL，在浏览器打开即可
```

就是这么简单！
