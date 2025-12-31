# GitHub 上传和使用指南

## 问题说明

在 Windows 上创建的 Shell 脚本默认使用 CRLF 换行符，而 Linux 需要 LF 换行符。上传到 GitHub 后，如果没有正确配置，问题依然存在。

## ✅ 解决方案

### 方案 1：使用 .gitattributes（推荐）

本仓库已包含 `.gitattributes` 文件，它会确保：
- 所有 `.sh` 文件在任何平台上都使用 LF
- 从 GitHub clone 下来的脚本直接可用

**你只需要正常上传即可！**

---

## 上传步骤

### 1. 初始化 Git 仓库（如果还没有）

```bash
cd D:\Temp\owjdxb_fn
git init
```

### 2. 添加所有文件

```bash
git add .
```

### 3. 提交

```bash
git commit -m "Initial commit: Owjdxb FPK installer for generic Linux"
```

### 4. 关联 GitHub 仓库

```bash
# 在 GitHub 上创建新仓库后
git remote add origin https://github.com/YOUR_USERNAME/owjdxb-installer.git
git branch -M main
git push -u origin main
```

---

## 在 Linux 上使用

### 从 GitHub 克隆

```bash
# 克隆仓库
git clone https://github.com/YOUR_USERNAME/owjdxb-installer.git
cd owjdxb-installer

# 脚本已经是 LF 格式，直接使用
chmod +x *.sh
sudo ./install_from_fpk.sh owjdxb_fnos_x64_4.0.3-447.fpk
```

**不需要 dos2unix！** `.gitattributes` 已经处理了换行符。

---

## 如果没有 .gitattributes

如果你之前已经提交了文件但没有 `.gitattributes`：

### 1. 添加 .gitattributes

```bash
# 文件已在仓库中
git add .gitattributes
```

### 2. 刷新所有文件

```bash
# 删除 Git 索引（不删除文件）
git rm --cached -r .

# 重新添加所有文件（会应用新的换行符规则）
git add .

# 提交
git commit -m "Fix line endings with .gitattributes"
git push
```

---

## 验证换行符

### 在 Windows 上检查

```bash
# PowerShell
Get-Content install_from_fpk.sh -Raw | Format-Hex | Select-String "0D 0A"

# 如果找到 "0D 0A"（CRLF），说明还是 Windows 格式
# 如果只有 "0A"（LF），说明是 Unix 格式
```

### 在 Linux 上检查

```bash
file install_from_fpk.sh

# 应该显示：
# install_from_fpk.sh: Bourne-Again shell script, ASCII text executable

# 不应该显示：
# install_from_fpk.sh: ... with CRLF line terminators
```

---

## Git 配置建议

### 全局配置（推荐）

```bash
# Windows 上
git config --global core.autocrlf true

# Linux/Mac 上
git config --global core.autocrlf input
```

这样：
- Windows：checkout 时转换为 CRLF，commit 时转换为 LF
- Linux：保持 LF 不变

---

## 文件清单

推荐上传的文件：

```
.
├── .gitattributes           # 换行符配置（必需）
├── .gitignore               # Git 忽略文件
├── README.md                # 主文档
├── ACTIVATION_GUIDE.md      # 激活指南
├── PUBLIC_ACCESS_GUIDE.md   # 公网访问指南
├── QUICK_REFERENCE.txt      # 快速参考
├── FIX_LINE_ENDINGS.txt     # 换行符修复说明（备用）
├── install_from_fpk.sh      # 安装脚本
├── uninstall.sh             # 卸载脚本
├── get_activation_url.sh    # 获取激活 URL
├── show_access_info.sh      # 显示访问信息
└── owjdxb_fnos_x64_4.0.3-447.fpk  # FPK 包（可选，太大的话用 release）
```

---

## FPK 文件处理

FPK 文件约 10MB，有两种方式：

### 方式 1：直接上传（如果不太大）

```bash
git add owjdxb_fnos_x64_4.0.3-447.fpk
git commit -m "Add fpk package"
git push
```

### 方式 2：使用 GitHub Releases（推荐）

```bash
# 不提交到仓库
echo "*.fpk" >> .gitignore
git add .gitignore
git commit -m "Ignore fpk files"

# 然后在 GitHub 网页上创建 Release，上传 fpk 文件
```

在 README 中添加下载链接：
```markdown
## Download

Download the FPK package from [Releases](https://github.com/YOUR_USERNAME/owjdxb-installer/releases)
```

---

## 测试流程

上传到 GitHub 后，在 Linux 上测试：

```bash
# 1. 克隆仓库
git clone https://github.com/YOUR_USERNAME/owjdxb-installer.git
cd owjdxb-installer

# 2. 检查文件格式
file install_from_fpk.sh

# 3. 应该看到 "ASCII text executable"，而不是 "with CRLF"

# 4. 直接运行（不需要 dos2unix）
chmod +x install_from_fpk.sh
sudo ./install_from_fpk.sh owjdxb_fnos_x64_4.0.3-447.fpk
```

---

## 常见问题

### Q: .gitattributes 一定能解决问题吗？

A: 是的！只要：
1. `.gitattributes` 在第一次提交时就存在
2. 或者提交后运行了刷新命令

### Q: 已经提交了 CRLF 文件怎么办？

A: 按照上面的"刷新所有文件"步骤操作即可。

### Q: 用户克隆后还是有问题？

A: 让用户检查 `.git/config` 中的 `core.autocrlf` 设置：
```bash
git config core.autocrlf
# 应该显示 false 或 input
```

如果是 `true`，修改为 `input`：
```bash
git config core.autocrlf input
git checkout .
```

---

## 总结

**有了 `.gitattributes` 后：**

✅ 上传到 GitHub → 自动转换为 LF
✅ 克隆到 Linux → 保持 LF
✅ 直接可执行 → 不需要 dos2unix

**只需要确保：**
- ✅ `.gitattributes` 存在
- ✅ 在第一次提交或刷新后推送
