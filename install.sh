#!/usr/bin/env bash
# 一次性运行：把当前文件夹发布成 GitHub 配置仓库 github-config-templates
set -e
OWNER="$(gh api user --jq .login)"

git init -q -b main
git add .
git commit -m "初始化：主分支保护规则 + CI + 密钥扫描"
gh repo create github-config-templates --private --source . --push

echo ""
echo "✅ 配置仓库已创建：https://github.com/$OWNER/github-config-templates"
echo "以后新建项目，进入本文件夹运行：./new-project.sh 项目名"
