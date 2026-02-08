import { createClient } from 'jsr:@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // 1. 获取并验证 JWT Token
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) {
      console.error('❌ 缺少 Authorization header')
      return new Response(
        JSON.stringify({ error: '缺少认证信息' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 2. 使用 anon key 创建客户端来验证 JWT
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      {
        global: {
          headers: { Authorization: authHeader }
        },
        auth: {
          autoRefreshToken: false,
          persistSession: false
        }
      }
    )

    // 3. 验证用户身份
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser()

    if (authError || !user) {
      console.error('❌ JWT 验证失败:', authError)
      return new Response(
        JSON.stringify({ error: '身份验证失败，请重新登录' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    console.log(`✅ 用户身份验证成功: ${user.id}`)

    // 4. 直接使用从 JWT 解析出的 user.id（更安全，避免客户端篡改）
    const user_id = user.id

    console.log(`🗑️ 开始删除账户: ${user_id}`)

    // 6. 创建 Supabase Admin 客户端（使用 SERVICE_ROLE_KEY）
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false
        }
      }
    )

    // 7. 删除用户的所有数据（按照依赖关系顺序删除）

    // 7.1 先获取用户的所有宠物 ID（用于删除宠物相关数据）
    const { data: userPets } = await supabaseAdmin
      .from('pets')
      .select('id')
      .eq('owner_id', user_id)

    const petIds = userPets?.map(pet => pet.id) || []

    if (petIds.length > 0) {
      console.log(`📋 找到 ${petIds.length} 个宠物，开始删除相关数据`)

      // 7.2 删除聊天记录（使用 pet_id）
      const { error: chatLogsError } = await supabaseAdmin
        .from('chat_logs')
        .delete()
        .in('pet_id', petIds)

      if (chatLogsError) {
        console.error('删除 chat_logs 失败:', chatLogsError)
      } else {
        console.log('✅ 已删除 chat_logs')
      }

      // 7.3 删除活动记录
      const { error: activitiesError } = await supabaseAdmin
        .from('activities')
        .delete()
        .in('pet_id', petIds)

      if (activitiesError) {
        console.error('删除 activities 失败:', activitiesError)
      } else {
        console.log('✅ 已删除 activities')
      }

      // 7.4 删除体重记录
      const { error: weightLogsError } = await supabaseAdmin
        .from('weight_logs')
        .delete()
        .in('pet_id', petIds)

      if (weightLogsError) {
        console.error('删除 weight_logs 失败:', weightLogsError)
      } else {
        console.log('✅ 已删除 weight_logs')
      }

      // 7.5 删除疫苗记录
      const { error: vaccinationsError } = await supabaseAdmin
        .from('vaccinations')
        .delete()
        .in('pet_id', petIds)

      if (vaccinationsError) {
        console.error('删除 vaccinations 失败:', vaccinationsError)
      } else {
        console.log('✅ 已删除 vaccinations')
      }

      // 7.6 删除医疗记录
      const { error: medicalRecordsError } = await supabaseAdmin
        .from('medical_records')
        .delete()
        .in('pet_id', petIds)

      if (medicalRecordsError) {
        console.error('删除 medical_records 失败:', medicalRecordsError)
      } else {
        console.log('✅ 已删除 medical_records')
      }
    }

    // 7.7 删除聊天消息（使用 user_id）
    const { error: chatMessagesError } = await supabaseAdmin
      .from('chat_messages')
      .delete()
      .eq('user_id', user_id)

    if (chatMessagesError) {
      console.error('删除 chat_messages 失败:', chatMessagesError)
    } else {
      console.log('✅ 已删除 chat_messages')
    }

    // 7.8 删除记忆摘要
    const { error: memorySummariesError } = await supabaseAdmin
      .from('memory_summaries')
      .delete()
      .eq('user_id', user_id)

    if (memorySummariesError) {
      console.error('删除 memory_summaries 失败:', memorySummariesError)
    } else {
      console.log('✅ 已删除 memory_summaries')
    }

    // 7.9 删除记忆
    const { error: memoriesError } = await supabaseAdmin
      .from('memories')
      .delete()
      .eq('user_id', user_id)

    if (memoriesError) {
      console.error('删除 memories 失败:', memoriesError)
    } else {
      console.log('✅ 已删除 memories')
    }

    // 7.10 删除提醒事项
    const { error: remindersError } = await supabaseAdmin
      .from('reminders')
      .delete()
      .eq('user_id', user_id)

    if (remindersError) {
      console.error('删除 reminders 失败:', remindersError)
    } else {
      console.log('✅ 已删除 reminders')
    }

    // 7.11 删除订单（如果 orders 表有 user_id 列）
    const { error: ordersError } = await supabaseAdmin
      .from('orders')
      .delete()
      .eq('user_id', user_id)

    if (ordersError) {
      console.error('删除 orders 失败:', ordersError)
    } else {
      console.log('✅ 已删除 orders')
    }

    // 7.12 最后删除宠物
    const { error: petsError } = await supabaseAdmin
      .from('pets')
      .delete()
      .eq('owner_id', user_id)

    if (petsError) {
      console.error('删除 pets 失败:', petsError)
    } else {
      console.log('✅ 已删除 pets')
    }

    // 7.13 删除用户 Profile
    const { error: profileError } = await supabaseAdmin
      .from('profiles')
      .delete()
      .eq('id', user_id)

    if (profileError) {
      console.error('删除 profiles 失败:', profileError)
    } else {
      console.log('✅ 已删除 profiles')
    }

    // 8. 删除用户账户（Auth）
    // 先尝试使用 Admin API
    let deleteSuccess = false
    const { error: deleteUserError } = await supabaseAdmin.auth.admin.deleteUser(
      user_id
    )

    if (deleteUserError) {
      console.error('⚠️ Admin API 删除失败，尝试使用 SQL:', deleteUserError.message)

      // 如果 Admin API 失败，尝试直接使用 SQL 删除
      try {
        const { error: sqlError } = await supabaseAdmin.rpc('delete_user_completely', {
          user_id_to_delete: user_id
        })

        if (sqlError) {
          console.error('❌ SQL 删除也失败:', sqlError)
          return new Response(
            JSON.stringify({
              error: `删除用户账户失败: ${deleteUserError.message}`,
              details: sqlError.message
            }),
            { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
          )
        }
        deleteSuccess = true
        console.log('✅ 使用 SQL 成功删除用户账户')
      } catch (sqlErr) {
        console.error('❌ SQL 执行异常:', sqlErr)
        return new Response(
          JSON.stringify({ error: `删除用户账户失败: ${deleteUserError.message}` }),
          { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }
    } else {
      deleteSuccess = true
      console.log('✅ 用户账户已删除')
    }

    if (!deleteSuccess) {
      return new Response(
        JSON.stringify({ error: '删除用户账户失败' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // 9. 返回成功
    return new Response(
      JSON.stringify({
        success: true,
        message: '账户及所有数据已成功删除'
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('❌ 删除账户失败:', error)
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
