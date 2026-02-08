#!/bin/bash

# Edge Functions 部署脚本
# 用途：自动部署读心术和性格分析 Edge Functions

set -e  # 遇到错误立即退出

PROJECT_REF="rdimpabyudcqemefldgv"
DASHSCOPE_KEY="sk-2148461d8ce04aae857eda573c371aab"

echo "======================================"
echo "Edge Functions 部署脚本"
echo "======================================"
echo ""

# 检查 Supabase CLI
if ! command -v supabase &> /dev/null; then
    echo "❌ 错误：未安装 Supabase CLI"
    echo "安装方法：brew install supabase/tap/supabase"
    exit 1
fi

echo "✅ Supabase CLI 已安装: $(supabase --version | head -1)"
echo ""

# 检查登录状态
echo "📝 步骤 1/3: 检查登录状态..."
if ! supabase projects list &> /dev/null; then
    echo "⚠️  未登录到 Supabase"
    echo "正在启动登录流程..."
    echo ""
    supabase login
    echo ""
fi

echo "✅ 已登录到 Supabase"
echo ""

# 配置环境变量
echo "📝 步骤 2/3: 配置环境变量..."
echo "正在设置 DASHSCOPE_API_KEY..."

if supabase secrets set DASHSCOPE_API_KEY="$DASHSCOPE_KEY" --project-ref "$PROJECT_REF"; then
    echo "✅ 环境变量设置成功"
else
    echo "⚠️  环境变量设置失败（可能已存在）"
    echo "继续部署..."
fi
echo ""

# 验证环境变量
echo "验证环境变量..."
supabase secrets list --project-ref "$PROJECT_REF" | grep -q "DASHSCOPE_API_KEY" && echo "✅ DASHSCOPE_API_KEY 已配置" || echo "⚠️  DASHSCOPE_API_KEY 未找到"
echo ""

# 部署 Edge Functions
echo "📝 步骤 3/3: 部署 Edge Functions..."
echo ""

echo "🚀 部署读心术 Edge Function..."
if supabase functions deploy analyze-pet-mind --project-ref "$PROJECT_REF" --no-verify-jwt; then
    echo "✅ analyze-pet-mind 部署成功"
else
    echo "❌ analyze-pet-mind 部署失败"
    exit 1
fi
echo ""

echo "🚀 部署性格分析 Edge Function..."
if supabase functions deploy analyze-pet-personality --project-ref "$PROJECT_REF" --no-verify-jwt; then
    echo "✅ analyze-pet-personality 部署成功"
else
    echo "❌ analyze-pet-personality 部署失败"
    exit 1
fi
echo ""

echo "======================================"
echo "✅ 部署完成！"
echo "======================================"
echo ""
echo "📋 部署摘要:"
echo "  - analyze-pet-mind (读心术)"
echo "  - analyze-pet-personality (性格分析)"
echo ""
echo "🔗 API 端点:"
echo "  https://rdimpabyudcqemefldgv.supabase.co/functions/v1/analyze-pet-mind"
echo "  https://rdimpabyudcqemefldgv.supabase.co/functions/v1/analyze-pet-personality"
echo ""
echo "📚 后续步骤:"
echo "  1. 在 Flutter App 中集成功能"
echo "  2. 测试读心术和性格分析"
echo "  3. 查看文档: Edge_Functions_部署指南.md"
echo ""
