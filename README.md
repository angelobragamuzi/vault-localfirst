# Vault

Vault é um app Flutter onde arquivos pertencem ao lugar físico onde foram guardados. Nesta versão, o app usa a coordenada atual do aparelho e libera o conteúdo apenas dentro de um raio curto do local original.

O raio padrão fica em `LocationService.accessRadiusMeters`, hoje definido como `10` metros em `lib/core/location_service.dart`.

## Rodando o app

```bash
flutter pub get
flutter run
```

Antes de rodar, configure o arquivo `.env` na raiz:

```env
SUPABASE_URL=https://seu-projeto.supabase.co
SUPABASE_ANON_KEY=sua_anon_key
```

Sem essas variáveis, o app abre uma tela de configuração em vez de inicializar o Supabase.

## Estrutura

```text
lib/
  main.dart
  core/
    supabase_config.dart
    app_theme.dart
    location_service.dart
  features/
    vault/
      data/
        vault_repository.dart
        models/
          vault_container.dart
          vault_item.dart
      presentation/
        pages/
          splash_page.dart
          vault_home_page.dart
          upload_item_page.dart
          item_detail_page.dart
        widgets/
          vault_header.dart
          vault_item_card.dart
          empty_vault_state.dart
          loading_vault_state.dart
```

`LocationService` é o ponto único da regra de localização. Ele pede a posição atual do aparelho e define o raio de acesso. O repository usa essa posição para criar ou reutilizar um container próximo.

## Supabase

Crie um bucket privado chamado `vault-items`.

SQL sugerido para um banco novo, também disponível em `supabase/setup.sql`.
Ele cria autenticação simples com `app_users`, senha hasheada com `pgcrypto`,
Vaults por usuário e arquivos vinculados ao usuário autenticado:

```sql
create extension if not exists pgcrypto;

drop table if exists public.items;
drop table if exists public.containers;

create table public.containers (
  id uuid primary key default gen_random_uuid(),
  latitude double precision not null,
  longitude double precision not null,
  radius_meters double precision not null default 10,
  created_at timestamptz not null default now()
);

create table public.items (
  id uuid primary key default gen_random_uuid(),
  container_id uuid not null references public.containers(id) on delete cascade,
  title text not null default '',
  file_path text not null,
  file_name text not null,
  file_type text not null,
  mime_type text not null,
  file_size bigint not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz
);

create index containers_latitude_longitude_idx
  on public.containers (latitude, longitude);

create index items_container_id_created_at_idx
  on public.items (container_id, created_at desc);
```

Se você já criou o banco antes, rode `supabase/mvp_policies.sql` para adicionar
a tabela de usuários, as funções `vault_sign_up`/`vault_sign_in`, as colunas
`user_id` e as políticas compatíveis com a `anon key`.

## Conceito e limites

O app não usa mais IP nem rede Wi-Fi. Toda listagem parte da localização atual, encontra um container dentro do raio configurado e lista apenas os arquivos daquele local. Todo upload reconfirma a localização atual antes de guardar. O detalhe bloqueia o acesso se a pessoa estiver fora do raio do local original.

Localização por GPS/rede não é segurança perfeita. A precisão pode variar em ambientes fechados, aparelhos diferentes podem medir alguns metros de diferença e permissões do sistema podem impedir a leitura da localização. Para o MVP, essa é a regra central do produto.
