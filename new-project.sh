#!/usr/bin/env bash
# 用法：./new-project.sh 项目名 [private 或 public]
# 作用：新建业务仓库 + 装上 CI/密钥扫描 + 装上主分支保护
set -e

NAME="$1"
VIS="${2:-private}"
if [ -z "$NAME" ]; then
  echo "用法：./new-project.sh 项目名 [private|public]"
  exit 1
fi

DIR="$(cd "$(dirname "$0")" && pwd)"
OWNER="$(gh api user --jq .login)"

echo "→ 创建仓库 $OWNER/$NAME（$VIS）并克隆到当前目录"
gh repo create "$NAME" --"$VIS" --clone
cd "$NAME"

echo "→ 放入 CI、密钥扫描和审批人名单"
mkdir -p .github/workflows
cp "$DIR"/.github/workflows/*.yml .github/workflows/
sed "s/@你的用户名/@$OWNER/g" "$DIR/CODEOWNERS" > .github/CODEOWNERS

echo "→ 首次提交（此时还没装保护，配置文件可以直接进 main）"
git add .
git commit -m "chore: 添加 CI、密钥扫描和审批人名单"
git branch -M main
git push -u origin main

echo "→ 装上主分支保护（后门焊死）"
gh api --method POST "repos/$OWNER/$NAME/rulesets" --input "$DIR/ruleset-main.json" > /dev/null

echo ""
echo "✅ 完成！$OWNER/$NAME 已就绪："
echo "   - CI + 密钥扫描已配置"
echo "   - 主分支已上锁：必须走 PR，谁都不能绕过（后门焊死）"
echo "   - 改 CI/构建脚本会自动等你审批（标准上锁）"
