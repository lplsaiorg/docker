# Git 远程仓库配置说明

## 当前状态

- **主仓库**（`C:\Users\sunxike\Documents\docker`）：没有配置远程仓库
- **split_hid 子目录**：已配置远程仓库 `https://github.com/lplsaiorg/split4_all.git`
- **未提交更改**：`opt/split_hid/trace.log` 文件被修改

## 解决方案

### 方案 1: 为主仓库添加远程仓库并推送

如果主仓库需要推送到 GitHub，执行以下命令：

```powershell
cd C:\Users\sunxike\Documents\docker

# 1. 添加远程仓库（请替换为实际的仓库 URL）
# 例如：git remote add origin https://github.com/lplsaiorg/docker.git
# 或者：git remote add origin git@github.com:lplsaiorg/docker.git
git remote add origin <你的仓库URL>

# 2. 验证远程仓库配置
git remote -v

# 3. 推送代码（首次推送需要指定分支和 -u 参数）
git push -u origin master

# 后续推送可以直接使用
git push
```

**注意**：如果远程仓库已存在内容，可能需要先拉取：
```powershell
git pull origin master --allow-unrelated-histories
```

### 方案 2: 只推送 split_hid 子模块的更改

如果只想推送 `split_hid` 子目录的更改：

```powershell
# 进入 split_hid 目录
cd C:\Users\sunxike\Documents\docker\split_hid

# 检查状态
git status

# 如果有未提交的更改，先提交
git add .
git commit -m "your commit message"

# 推送到远程仓库
git push
```

### 方案 3: 忽略 trace.log 文件（推荐）

`trace.log` 是日志文件，通常不应该提交到 Git。建议：

```powershell
cd C:\Users\sunxike\Documents\docker

# 1. 将 trace.log 添加到 .gitignore
echo "opt/*/trace.log" >> .gitignore
echo "*.log" >> .gitignore

# 2. 恢复 trace.log 的更改
git restore opt/split_hid/trace.log

# 3. 提交 .gitignore 的更改
git add .gitignore
git commit -m "Add trace.log to .gitignore"

# 4. 添加远程仓库并推送
git remote add origin <你的仓库URL>
git push -u origin master
```

## 常见远程仓库 URL 格式

### HTTPS 格式
```
https://github.com/用户名/仓库名.git
```

### SSH 格式（需要配置 SSH 密钥）
```
git@github.com:用户名/仓库名.git
```

## 检查现有远程仓库

```powershell
# 查看所有远程仓库
git remote -v

# 查看远程仓库详细信息
git remote show origin
```

## 修改远程仓库 URL

如果远程仓库 URL 配置错误，可以修改：

```powershell
# 修改现有远程仓库 URL
git remote set-url origin <新的URL>

# 或删除后重新添加
git remote remove origin
git remote add origin <新的URL>
```

---

**提示**：如果不确定主仓库应该推送到哪里，可以先只推送 `split_hid` 子模块的更改。
