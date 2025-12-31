# 飞牛 FPK 安装包结构分析

## 一、包结构概览

```
owjdxb_fn/
├── manifest              # 包元数据（应用名、版本、描述等）
├── ICON.PNG             # 应用图标
├── ICON_256.PNG         # 应用图标（256x256）
├── app.tgz              # 应用主体压缩包
├── cmd/                 # 安装脚本目录
│   ├── common           # 通用函数库（核心安装逻辑）
│   ├── installer        # 安装入口脚本
│   ├── main             # 服务启动/停止/状态管理
│   ├── service-setup    # 服务配置（可为空）
│   ├── install_init     # 安装前钩子
│   ├── install_callback # 安装后钩子
│   ├── uninstall_init   # 卸载前钩子
│   ├── uninstall_callback # 卸载后钩子
│   ├── upgrade_init     # 升级前钩子
│   └── upgrade_callback # 升级后钩子
├── config/              # 配置目录
│   ├── privilege        # 权限配置（用户/组/运行身份）
│   └── resource         # 资源配置
└── wizard/              # 安装向导相关
    └── uninstall        # 卸载界面配置
```

解压后的 `app/` 目录：
```
app/
├── bin/
│   └── owjdxb           # 主程序二进制文件（ELF 64-bit）
├── config/              # 应用配置
├── owjdgj/              # 应用模块目录
├── ownbsv/              # 应用模块目录
├── ui/                  # Web UI 目录
├── start.sh             # 启动脚本
├── status.sh            # 状态检查脚本
└── stop.sh              # 停止脚本
```

---

## 二、飞牛系统的安装流程

### 2.1 环境变量（由飞牛系统提供）

安装时飞牛系统会设置以下环境变量：

```bash
TRIM_APPNAME          # 应用名称（如 owjdxb）
TRIM_APPDEST          # 应用安装目录（如 /var/apps/owjdxb/target）
TRIM_PKGVAR           # 应用数据目录（如 /var/apps/owjdxb/var）
TRIM_PKGHOME          # 应用 home 目录
TRIM_PKGTMP           # 临时目录
TRIM_APP_STATUS       # 安装状态（INSTALL/UPGRADE/UNINSTALL）
```

### 2.2 安装步骤

**步骤 1：解包**
- 飞牛系统将 fpk 文件解压到临时目录
- 将 `app.tgz` 解压到 `${TRIM_APPDEST}`

**步骤 2：执行 install_init**
```bash
cd cmd
./install_init
```
- 调用 `validate_preinst` 函数（验证安装前条件）
- 调用 `service_preinst` 函数（安装前准备）

**步骤 3：执行 installer**
```bash
cd cmd
./installer
```
- 加载配置变量
- 调用 `initialize_variables` 初始化变量

**步骤 4：执行 install_callback**
```bash
cd cmd
./install_callback
```
- 保存安装配置到 `/var/apps/owjdxb/etc/installer-variables`
- 同步 `var` 目录数据到 `${TRIM_PKGVAR}`
- 调用 `service_postinst` 函数（安装后处理）

**步骤 5：注册服务**
- 飞牛系统将 `cmd/main` 注册为系统服务
- 可通过飞牛界面启动/停止服务

---

## 三、服务运行机制

### 3.1 启动流程

当用户在飞牛界面点击"启动"时：

```bash
cd /var/apps/owjdxb/target
./cmd/main start
```

`main` 脚本会：
1. 检查服务状态（调用 `status.sh`）
2. 如果未运行，读取机器 ID：`cat /etc/machine-id`
3. 创建数据存储目录：`${TRIM_PKGVAR}/store`
4. 执行启动脚本：
   ```bash
   ${TRIM_APPDEST}/start.sh --sn=${sn} --store=${store}
   ```

### 3.2 start.sh 执行内容

```bash
#!/bin/sh
cd /var/apps/owjdxb/target
binpath="$(pwd)/bin/owjdxb"
chmod +x "${binpath}"

# 复制二进制文件到 CGI 目录
cp -fv "${binpath}" owjdgj/index.cgi
cp -fv "${binpath}" ui/index.cgi

# 启动主程序（守护进程模式）
${binpath} -d -s --port=9118 --sn=${sn} --store=${store}
```

主程序以守护进程（-d）和服务模式（-s）运行，监听 9118 端口。

### 3.3 停止流程

```bash
cd /var/apps/owjdxb/target
./cmd/main stop
```

调用 `stop.sh`：
```bash
${binpath} --kill=yes
```

### 3.4 状态检查

```bash
${TRIM_APPDEST}/status.sh
```

检查：
1. `pidof owjdxb` - 主进程是否运行
2. `pidof owjdgjman` - 管理进程是否运行
3. 验证 PID 文件：`/tmp/.owjdxb/owjdxb.pid`
4. 验证进程路径是否匹配

---

## 四、关键目录和文件

### 4.1 安装后的目录结构（在飞牛系统中）

```
/var/apps/owjdxb/
├── target/              # 应用程序文件（= TRIM_APPDEST）
│   ├── bin/owjdxb
│   ├── start.sh
│   ├── status.sh
│   ├── stop.sh
│   ├── owjdgj/
│   ├── ownbsv/
│   ├── ui/
│   └── cmd/
│       └── main
├── var/                 # 应用数据目录（= TRIM_PKGVAR）
│   ├── store/           # 数据存储
│   ├── owjdxb.log       # 运行日志
│   └── owjdxb.pid       # PID 文件
└── etc/                 # 配置目录
    └── installer-variables  # 安装变量

/var/log/apps/
└── owjdxb.log           # 安装日志

/tmp/.owjdxb/            # 临时数据
└── owjdxb.pid           # 主 PID 文件
```

### 4.2 权限要求

从 `config/privilege` 可知：
- 运行用户：`root`
- 应用用户：`owjdxb`
- 应用组：`owjdxb`

---

## 五、应用功能分析

### 5.1 应用信息

- **应用名称**：节点小宝远程助手
- **版本**：4.0.3
- **功能**：远程连接平台
  - P2P 直连
  - 智能组网
  - 内网穿透
  - 远程桌面
  - 远程唤醒
  - 专属域名

### 5.2 网络服务

- **主服务端口**：9118
- **Web UI**：通过 CGI 提供（`ui/index.cgi`）
- **管理接口**：通过 CGI 提供（`owjdgj/index.cgi`）

### 5.3 数据持久化

- **配置数据**：`${TRIM_PKGVAR}/store/`
- **设备标识**：使用 `/etc/machine-id` 作为设备序列号
- **日志文件**：
  - `/tmp/.owjdxb/onewu.log`
  - `${TRIM_PKGVAR}/owjdxb.log`

---

## 六、与飞牛系统的集成点

### 6.1 系统依赖

1. **环境变量**：依赖飞牛提供的 `TRIM_*` 变量
2. **目录结构**：使用 `/var/apps/{appname}/` 标准目录
3. **日志系统**：写入 `/var/log/apps/`
4. **服务管理**：通过 `cmd/main` 脚本

### 6.2 安装钩子

- `install_init` / `install_callback`
- `upgrade_init` / `upgrade_callback`
- `uninstall_init` / `uninstall_callback`

### 6.3 配置文件

- `manifest`：应用元数据
- `config/privilege`：权限配置
- `wizard/uninstall`：卸载界面

---

## 七、总结

飞牛 FPK 包是一个完整的应用打包格式，包含：

1. **应用主体**：`app.tgz` 中的二进制程序和资源
2. **安装框架**：`cmd/` 目录下的标准化安装脚本
3. **配置系统**：`manifest` 和 `config/` 中的元数据
4. **生命周期管理**：通过钩子函数实现安装/升级/卸载逻辑

飞牛系统通过提供标准化的环境变量和目录结构，使得应用包可以独立于具体的系统实现。
