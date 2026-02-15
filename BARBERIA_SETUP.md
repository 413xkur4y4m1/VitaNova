# Configuracion Rapida - Barberia Atlas

## 1) Supabase (Auth + tablas)
Usa la llave **publica** en la app. La llave `sb_secret_...` NO debe ir en el cliente.

En Supabase SQL Editor:

```sql
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  phone text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists appointments (
  id uuid primary key,
  user_id uuid references auth.users(id) on delete cascade,
  barber_id text,
  barber_name text,
  barber_email text,
  service_id text,
  service_name text,
  price int,
  start_time timestamptz,
  end_time timestamptz,
  notes text,
  status text,
  google_event_id text,
  created_at timestamptz default now()
);

alter table profiles enable row level security;
alter table appointments enable row level security;

create policy "Profiles select own" on profiles
  for select using (auth.uid() = id);
create policy "Profiles insert own" on profiles
  for insert with check (auth.uid() = id);
create policy "Profiles update own" on profiles
  for update using (auth.uid() = id);

create policy "Appointments select own" on appointments
  for select using (auth.uid() = user_id);
create policy "Appointments insert own" on appointments
  for insert with check (auth.uid() = user_id);
create policy "Appointments update own" on appointments
  for update using (auth.uid() = user_id);
```

En Supabase Auth:
- Activa Email/Password.
- Configura `Site URL` y agrega `barberia-demo://reset` en `Additional Redirect URLs`.

## 2) Google Calendar API
Necesitas un OAuth Client para Android con tu package name y SHA-1.
Package name actual: `com.barberia.atlas`.
Activa la API de Google Calendar en Google Cloud.

En la app el usuario conecta Google y se crea un evento con invitados:
- Cliente (email del usuario)
- Barbero: `dano.alexper@gmail.com`

## 3) Variables de entorno (opcional)
Puedes sobreescribir desde build:

```
--dart-define=SUPABASE_URL=https://TU_PROYECTO.supabase.co
--dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
--dart-define=GOOGLE_API_KEY=tu_api_key (opcional; Calendar usa OAuth)
--dart-define=SUPABASE_RESET_REDIRECT=barberia-demo://reset
```

## 4) Notificaciones
Android ya tiene permisos declarados en `AndroidManifest.xml`.
Al correr la app, se solicita permiso automaticamente.
