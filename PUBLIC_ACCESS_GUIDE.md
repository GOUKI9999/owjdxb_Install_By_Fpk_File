# 公网访问配置指南

你的服务现在可能只能在内网访问。要实现公网访问，需要检查以下几点：

## 快速诊断

运行诊断脚本（上传到服务器后）：
```bash
chmod +x show_access_info.sh
./show_access_info.sh
```

这会显示：
- 所有可用的访问地址（内网和公网）
- 服务监听状态
- 防火墙状态
- 需要的配置步骤

## 常见问题和解决方案

### 1. 检查服务监听地址

```bash
# 查看服务监听在哪个地址
netstat -tlnp | grep 9118
# 或
ss -tlnp | grep 9118
```

**可能的结果：**

#### 情况 A：只监听 127.0.0.1
```
tcp  0  0  127.0.0.1:9118  0.0.0.0:*  LISTEN
```
**问题**：只允许本机访问
**解决**：需要修改服务配置使其监听 0.0.0.0

#### 情况 B：监听 0.0.0.0（正确）
```
tcp  0  0  0.0.0.0:9118    0.0.0.0:*  LISTEN
```
**说明**：服务可以接受来自任何IP的连接
**下一步**：检查防火墙

---

### 2. 配置防火墙允许端口 9118

#### Ubuntu/Debian (UFW)
```bash
# 检查防火墙状态
sudo ufw status

# 允许 9118 端口
sudo ufw allow 9118

# 确认规则
sudo ufw status numbered
```

#### CentOS/RHEL (firewalld)
```bash
# 检查防火墙状态
sudo firewall-cmd --state

# 永久开放 9118 端口
sudo firewall-cmd --permanent --add-port=9118/tcp
sudo firewall-cmd --reload

# 确认规则
sudo firewall-cmd --list-ports
```

#### 通用方法 (iptables)
```bash
# 检查现有规则
sudo iptables -L -n

# 允许 9118 端口
sudo iptables -I INPUT -p tcp --dport 9118 -j ACCEPT

# 保存规则（命令因系统而异）
sudo iptables-save > /etc/iptables/rules.v4  # Debian/Ubuntu
sudo service iptables save                     # CentOS/RHEL
```

---

### 3. 云服务器安全组配置

如果你的服务器在云平台（阿里云、腾讯云、AWS 等），还需要配置安全组：

#### 阿里云
1. 登录阿里云控制台
2. 进入 ECS 实例
3. 点击"安全组"
4. 点击"配置规则"
5. 添加入方向规则：
   - 协议类型：TCP
   - 端口范围：9118/9118
   - 授权对象：0.0.0.0/0（允许所有IP）
   - 优先级：1

#### 腾讯云
1. 登录腾讯云控制台
2. 进入云服务器
3. 点击"安全组"
4. 点击"修改规则"
5. 添加入站规则：
   - 类型：自定义
   - 协议端口：TCP:9118
   - 来源：0.0.0.0/0

#### AWS
1. 登录 AWS 控制台
2. 进入 EC2
3. 选择实例，点击"安全组"
4. 编辑入站规则
5. 添加规则：
   - 类型：自定义 TCP
   - 端口范围：9118
   - 源：0.0.0.0/0

---

### 4. 测试连接

#### 从服务器本地测试
```bash
curl http://localhost:9118
```

#### 从外网测试
```bash
# 获取公网IP
curl ifconfig.me

# 从其他机器测试（替换 YOUR_PUBLIC_IP）
curl http://YOUR_PUBLIC_IP:9118
```

#### 使用浏览器测试
在浏览器打开：
```
http://YOUR_PUBLIC_IP:9118
```

---

### 5. 如果服务只监听 127.0.0.1，需要修改配置

#### 方法 1：检查启动脚本
```bash
cat /opt/apps/owjdxb/target/start.sh
```

查找是否有 `--bind` 或 `--host` 参数限制了监听地址。

#### 方法 2：查看应用配置文件
```bash
find /opt/apps/owjdxb -name "*.conf" -o -name "*.ini" -o -name "*.yaml" -o -name "*.json"
```

查找配置文件中是否有 `bind`、`host`、`listen` 等配置项。

#### 方法 3：如果程序硬编码了 127.0.0.1
可以使用反向代理（nginx 或 socat）：

**使用 socat 转发：**
```bash
# 安装 socat
sudo apt-get install socat  # Ubuntu/Debian
sudo yum install socat      # CentOS/RHEL

# 转发 0.0.0.0:9118 到 127.0.0.1:9118
socat TCP-LISTEN:9119,fork,reuseaddr TCP:127.0.0.1:9118 &

# 然后访问 9119 端口
```

**使用 nginx 反向代理：**
```bash
# 安装 nginx
sudo apt-get install nginx

# 创建配置文件
sudo nano /etc/nginx/sites-available/owjdxb

# 添加以下内容：
server {
    listen 80;
    server_name YOUR_PUBLIC_IP;

    location / {
        proxy_pass http://127.0.0.1:9118;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}

# 启用配置
sudo ln -s /etc/nginx/sites-available/owjdxb /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

# 然后访问 http://YOUR_PUBLIC_IP (80端口)
```

---

## 完整检查清单

- [ ] 服务正在运行（`systemctl status owjdxb`）
- [ ] 服务监听 0.0.0.0 或公网IP（`netstat -tlnp | grep 9118`）
- [ ] 服务器防火墙允许 9118 端口
- [ ] 云服务商安全组允许 9118 端口
- [ ] 可以从本地访问（`curl localhost:9118`）
- [ ] 可以从外网访问（`curl PUBLIC_IP:9118`）

---

## 当前状态快速查看

运行以下命令获取完整诊断信息：
```bash
./show_access_info.sh
```

---

## 需要帮助？

如果按照以上步骤仍然无法访问，请收集以下信息：

```bash
# 收集诊断信息
echo "=== Service Status ===" > diagnostic.txt
systemctl status owjdxb >> diagnostic.txt
echo "" >> diagnostic.txt

echo "=== Listening Ports ===" >> diagnostic.txt
netstat -tlnp | grep 9118 >> diagnostic.txt
echo "" >> diagnostic.txt

echo "=== Firewall Status ===" >> diagnostic.txt
sudo ufw status >> diagnostic.txt 2>&1 || sudo firewall-cmd --list-all >> diagnostic.txt 2>&1
echo "" >> diagnostic.txt

echo "=== Public IP ===" >> diagnostic.txt
curl ifconfig.me >> diagnostic.txt 2>&1
echo "" >> diagnostic.txt

echo "=== All IPs ===" >> diagnostic.txt
hostname -I >> diagnostic.txt
echo "" >> diagnostic.txt

cat diagnostic.txt
```
