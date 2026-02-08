-- 创建删除用户的数据库函数
-- 此函数会强制删除 auth.users 中的用户，即使有外键约束

CREATE OR REPLACE FUNCTION delete_user_completely(user_id_to_delete UUID)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- 删除 auth.users 表中的用户
  -- 由于我们已经在 Edge Function 中删除了所有相关数据
  -- 这里只需要删除 auth.users 记录
  DELETE FROM auth.users WHERE id = user_id_to_delete;

  RAISE NOTICE 'User % deleted successfully', user_id_to_delete;
END;
$$;

-- 授予权限（允许 authenticated 用户和 service_role 调用）
GRANT EXECUTE ON FUNCTION delete_user_completely(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION delete_user_completely(UUID) TO service_role;
