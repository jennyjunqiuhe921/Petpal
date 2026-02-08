-- ========================================
-- Migration: 添加 AI 性格字段到 pets 表
-- 创建时间: 2026-02-03
-- 说明: 为两步式 AI 性格系统添加必要字段
-- ========================================

-- Step 1: 添加字段
ALTER TABLE pets
ADD COLUMN IF NOT EXISTS ai_personality_summary TEXT,
ADD COLUMN IF NOT EXISTS ai_speaking_style TEXT,
ADD COLUMN IF NOT EXISTS ai_catchphrase TEXT;

-- Step 2: 添加注释
COMMENT ON COLUMN pets.ai_personality_summary IS 'MBTI 性格类型，如 ENFP, ISTJ';
COMMENT ON COLUMN pets.ai_speaking_style IS '说话风格描述，如：热情活泼、高冷傲娇';
COMMENT ON COLUMN pets.ai_catchphrase IS '口头禅，如：喵呜~、汪汪！';

-- Step 3: 验证
SELECT
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_name = 'pets'
  AND column_name IN ('ai_personality_summary', 'ai_speaking_style', 'ai_catchphrase')
ORDER BY ordinal_position;
