-- ===========================================================
-- 墨叙 V2 云同步 · Supabase 建库脚本（免费版即可）
-- 用法：Supabase 控制台 → SQL Editor → 粘贴本文件 → Run
-- 可重复执行（幂等）。
-- 安全模型：所有表开启 RLS，用户只能读写 auth.uid() 自己的行。
-- 注意：永远不要把 service_role key 放进前端。
-- ===========================================================

-- ---------- 公共：更新时间触发器 ----------
create or replace function public.mx_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ---------- 作品（一本书一行，含 outline + chapters） ----------
create table if not exists public.books (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id         text not null,
  data       jsonb not null,
  rev        integer not null default 1,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);
create index if not exists books_user_updated_idx on public.books (user_id, updated_at);

-- ---------- 知识库（仅文本，不上传原文件） ----------
create table if not exists public.kb_docs (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id         text not null,
  name       text not null,
  size       text,
  content    text,
  parse_ok   boolean not null default true,
  rev        integer not null default 1,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);
create index if not exists kb_user_updated_idx on public.kb_docs (user_id, updated_at);

-- ---------- 技能 ----------
create table if not exists public.skills (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id         text not null,
  key        text,
  name       text not null,
  "desc"     text,
  builtin    boolean not null default false,
  config     jsonb,
  rev        integer not null default 1,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);
create index if not exists skills_user_updated_idx on public.skills (user_id, updated_at);

-- ---------- 对话 ----------
create table if not exists public.chat_messages (
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id          text not null,
  role        text not null,
  text        text,
  ref         jsonb,
  attachments jsonb,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  primary key (user_id, id)
);
create index if not exists chat_user_created_idx on public.chat_messages (user_id, created_at);

-- ---------- 设置（每用户一行：主题 / 风格 / 透明度 / 当前视图） ----------
create table if not exists public.settings (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- ---------- 更新时间触发器（服务端时间，便于增量拉取） ----------
drop trigger if exists trg_books_touch on public.books;
create trigger trg_books_touch before insert or update on public.books
  for each row execute function public.mx_touch_updated_at();

drop trigger if exists trg_kb_touch on public.kb_docs;
create trigger trg_kb_touch before insert or update on public.kb_docs
  for each row execute function public.mx_touch_updated_at();

drop trigger if exists trg_skills_touch on public.skills;
create trigger trg_skills_touch before insert or update on public.skills
  for each row execute function public.mx_touch_updated_at();

drop trigger if exists trg_chat_touch on public.chat_messages;
create trigger trg_chat_touch before insert or update on public.chat_messages
  for each row execute function public.mx_touch_updated_at();

drop trigger if exists trg_settings_touch on public.settings;
create trigger trg_settings_touch before insert or update on public.settings
  for each row execute function public.mx_touch_updated_at();

-- ---------- 行级安全（RLS） ----------
alter table public.books          enable row level security;
alter table public.kb_docs        enable row level security;
alter table public.skills         enable row level security;
alter table public.chat_messages  enable row level security;
alter table public.settings       enable row level security;

drop policy if exists "own_books"   on public.books;
create policy "own_books"   on public.books
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "own_kb"      on public.kb_docs;
create policy "own_kb"      on public.kb_docs
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "own_skills"  on public.skills;
create policy "own_skills"  on public.skills
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "own_chat"    on public.chat_messages;
create policy "own_chat"    on public.chat_messages
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "own_settings" on public.settings;
create policy "own_settings" on public.settings
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------- 授权：仅登录用户（匿名 anon 不给表权限） ----------
grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.books, public.kb_docs, public.skills, public.chat_messages, public.settings
  to authenticated;
