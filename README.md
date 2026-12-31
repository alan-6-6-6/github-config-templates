# github-config-templates

**这是配置模板仓库，不是业务项目。** 它的作用是：每新建一个项目时，用一条命令把统一的 GitHub 工程规范（CI、密钥扫描、审批人名单、主分支保护）一次性装好，省得每次手工点配置、还容易漏。

已用它创建的项目见文末「已用本模板创建的项目」。

---

## 这个仓库里有什么

| 文件 | 作用 | 什么时候会用到 |
| --- | --- | --- |
| `new-project.sh` | **核心脚本**：建新仓库 → 克隆 → 复制配置 → 首次提交 → 上主分支保护 | 每次新建项目都跑它 |
| `.github/workflows/test-build.yml` | CI 骨架，检查名为 `test-build`，会被写进合并门槛 | 模板文件；新仓库第 1 张任务接入真实测试/构建命令时改写 |
| `.github/workflows/secret-scan.yml` | 用 gitleaks 扫描代码里有没有误提交的密钥/token，检查名为 `secret-scan` | 模板文件，已真实生效 |
| `CODEOWNERS` | 规定 `/.github/` 下的改动必须由仓库主人审批 | 模板文件；脚本会把 `@你的用户名` 自动替换成当前 `gh` 登录名 |
| `ruleset-main.json` | 主分支保护规则集，脚本最后通过 GitHub API 应用到新仓库 | 模板文件；改保护策略时改这里 |
| `install.sh` | 一次性把本文件夹初始化并发布成 `github-config-templates` 仓库 | 仅用于最初建这个模板仓库，平时**不用跑** |

---

## 怎么用：新建项目

### 前置条件（只做一次）

1. 安装 [GitHub CLI](https://cli.github.com/)（`gh`）和 `git`；
2. 登录并确保凭证有**创建仓库 + 配置 rulesets** 的权限：
   ```bash
   gh auth login
   gh auth setup-git
   ```
   > 注意：GitHub App 安装令牌（如 `ghu_...`）通常没有 `POST /user/repos` 权限，会报 `403 Resource not accessible by integration`。需要个人访问令牌（经典 PAT 勾 `repo`，或 Fine-grained PAT 给账号 `Administration: RW` + `Contents: RW`）。
3. 配置 git 提交身份，否则脚本的首次提交会中断：
   ```bash
   git config --global user.name "你的用户名"
   git config --global user.email "你的邮箱"
   ```

### 执行

```bash
# 1) 克隆本模板到你的项目目录（已有就跳过）
mkdir -p ~/projects
git clone https://github.com/alan-6-6-6/github-config-templates.git ~/projects/github-config-templates

# 2) 切到项目目录，再调用脚本
cd ~/projects
./github-config-templates/new-project.sh 项目名 public

# 想建私有仓库就省略第二个参数（默认是 private）
./github-config-templates/new-project.sh 项目名
```

**用法**：`./new-project.sh 项目名 [private|public]`，第二个参数不写时默认 `private`。

> ⚠️ **别在模板仓库目录里直接执行**，否则新仓库会被克隆成模板仓库的子目录（嵌套 git 仓库）。先 `cd` 到别的工作目录再跑。

### 脚本实际做了什么

按顺序执行 5 步（对应 `new-project.sh` 的行号）：

1. `gh repo create "$NAME" --"$VIS" --clone`：在 `gh` 当前登录账号下创建仓库并克隆到当前目录；
2. 把模板的 `.github/workflows/*.yml` 复制进新仓库；
3. 把 `CODEOWNERS` 里的 `@你的用户名` 替换成实际登录名，写入 `.github/CODEOWNERS`；
4. **趁保护还没生效**，提交这些配置文件并推送 `main`（首次提交 `chore: 添加 CI、密钥扫描和审批人名单`）；
5. `POST /repos/{owner}/{repo}/rulesets` 应用 `ruleset-main.json`，把 `main` 锁上。

### 跑完怎么确认成功

```bash
# 查看仓库可见性
gh api repos/alan-6-6-6/项目名 --jq '{full_name,visibility,default_branch}'

# 查看保护规则（应看到 main-branch-protection，enforcement: active）
gh api repos/alan-6-6-6/项目名/rulesets --jq '.[] | {name,enforcement,bypass_actors}'

# 查看两条 CI 是否跑通
gh api repos/alan-6-6-6/项目名/actions/runs --jq '.workflow_runs[] | "\(.name): \(.conclusion)"'
```

---

## 新仓库会得到哪些约束（大白话）

| 机制 | 实际效果 |
| --- | --- |
| **CI 骨架** `test-build` | 每次 push / PR 都会触发，**目前是占位**，只打印一句话「等待第 1 张任务卡接入真实的测试与构建命令」。第 1 张任务里按项目技术栈改成真正的 `npm test` / `pytest` 等 |
| **密钥扫描** `secret-scan` | 用 gitleaks 真扫全仓库历史，发现密钥就失败，拦住误提交 |
| **合并门槛** | 两条检查（`test-build`、`secret-scan`）必须通过，才能合并进 `main`；禁止删除分支、禁止强推 |
| **审批人** `CODEOWNERS` | 改动 `.github/` 下的文件（CI 脚本、密钥扫描、CODEOWNERS 本身）必须由仓库主人审批后才能合并 |
| **主分支保护** `ruleset-main.json` | `enforcement: active`，`bypass_actors: []`；默认分支必须走 PR，即使管理员也不能直接推 |

`ruleset-main.json` 的 `required_approving_review_count` 为 `0`：普通代码改动不强制人工审批，只需两项检查通过；只有改 `.github/` 才触发 CODEOWNERS 审批。2026-12-28 已从模板中移除 `require_code_owner_review` 这一项。

---

## 需要注意的坑

1. **`bypass_actors: []` = 后门焊死**：包括管理员在内无人可绕过保护。遇到紧急情况要直接动 `main`，得先去 GitHub 仓库 Settings → Rules → Rulesets 临时加 bypass actor 或调低规则，用完恢复。
2. **模板改动不会自动同步到已有仓库**：改了本仓库的文件，只影响之后用 `new-project.sh` 新建的项目。已存在的项目要同步，需手动复制文件；若要同步 ruleset，同名 ruleset 不能直接 POST（会报冲突），得先更新或删除旧的。
3. **改 CI 文件本身要过审批**：因为 `CODEOWNERS` 锁了 `/.github/`，所以给新仓库接入真实测试/构建命令时，必须提 PR 并等主人审批，无法直接推 `main`——这是刻意的闸门，别当成故障。
4. **ruleset 强制执行受账号套餐限制**：免费个人账号下通常只有公开仓库能强制 ruleset，私有仓库可能需要付费套餐；`new-project.sh` 默认建私有仓库，不确定就先确认套餐支持，或直接传 `public`。
5. **脚本不是完全幂等**：仓库名已存在、`git` 身份没配置、凭证无建仓权限，都会导致中途失败。失败后先看报错属于哪一步，再决定是清理半成品仓库重跑，还是从中断处补完（参考 `new-project.sh` 的步骤）。
6. **别把 `install.sh` 当日常脚本**：它只用于第一次发布本模板仓库，重复运行会尝试再次 `git init` 和建同名仓库。

---

## 维护模板

- 改 CI / 密钥扫描 / CODEOWNERS / 保护规则 → 直接改本仓库对应文件，提交到 `main`（本仓库自身没有 ruleset，可直接推送）；
- 改完用 `new-project.sh` 新建一个临时测试仓库验证无误，再删掉测试仓库；
- 修改保护策略时留意 `ruleset-main.json` 的 `~DEFAULT_BRANCH` 写法：它匹配的是新仓库的默认分支，不写死 `main` 名字。

---

## 已用本模板创建的项目

| 项目 | 创建日期 | 可见性 | 备注 |
| --- | --- | --- | --- |
| [enterprise-knowledge-copilot](https://github.com/alan-6-6-6/enterprise-knowledge-copilot) | 2026-12-28 | public | Chrome Manifest V3 扩展；首次跑脚本时因未配 git 身份中断，补齐后完成首次提交与 ruleset 应用 |
