/* ===========================================================
 * 墨叙 V2 云同步配置
 * -----------------------------------------------------------
 * 1) 打开 https://supabase.com ，用邮箱注册并创建一个免费项目
 * 2) 进入 Project Settings → API，复制：
 *      - Project URL
 *      - anon public key
 * 3) 填到下面两个引号里，保存后刷新页面
 *
 * 安全说明：anon key 是公开信息，可以安全地放在前端；
 *          绝对不要填 service_role key（那是管理员密钥）。
 * =========================================================== */
window.MOXU_SUPABASE = {
  url: '',      // 例：https://abcdefghijk.supabase.co
  anonKey: ''   // 例：eyJhbGciOiJIUzI1NiIsInR5cCI6...
};
