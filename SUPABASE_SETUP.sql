-- AlphaQuantAI USDT wallet + bot activation request starter migration.
-- Review existing schema and take a backup before running in Supabase SQL Editor.
-- This adds a distinct USDT balance column; it does NOT convert existing USD balances.
alter table public.wallet_balances
  add column if not exists balance_usdt numeric(20,8) not null default 0;

create table if not exists public.bot_activation_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  amount_usdt numeric(20,8) not null check (amount_usdt > 0),
  strategy text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  created_at timestamptz not null default now()
);

alter table public.bot_activation_requests enable row level security;

drop policy if exists "Users can read own bot activation requests" on public.bot_activation_requests;
create policy "Users can read own bot activation requests"
on public.bot_activation_requests for select
to authenticated using (auth.uid() = user_id);

drop policy if exists "Users can submit own bot activation requests" on public.bot_activation_requests;
create policy "Users can submit own bot activation requests"
on public.bot_activation_requests for insert
to authenticated with check (auth.uid() = user_id and status = 'pending');

-- Do not add client-side UPDATE/DELETE policies. Admin approval must be performed
-- by a trusted server/Edge Function with authorization checks and audit logging.
-- The frontend uses only the Supabase publishable/anon key.
