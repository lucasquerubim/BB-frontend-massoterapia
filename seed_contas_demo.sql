-- seed_contas_demo.sql — cria as contas de acesso do aplicativo.
--
-- NÃO é migration: não altera estrutura nem código, só insere dados. Rode no SQL Editor do Supabase
-- do PROJETO QUE A API USA (o do serviço no Render é o `SUPABASE_URL` configurado lá — pode não ser
-- o mesmo do `.env` local).
--
-- Por que isto existe: todo endpoint de dados da API publicada exige token Bearer (só `/`,
-- `/auth/login`, `/health`, `/health/db` e `/ready` ficam abertos). Sem uma conta válida no banco
-- daquela API, o aplicativo abre e não passa da tela de login.
--
-- A senha das duas contas é `EcoFit123456`. O hash abaixo é argon2id, gerado com a mesma biblioteca
-- que a API usa para verificar (`pwdlib`), então o login funciona sem tocar no back-end.
-- Para usar OUTRA senha, gere o hash assim e substitua nas duas linhas:
--   python -c "from pwdlib import PasswordHash; print(PasswordHash.recommended().hash('SUA_SENHA'))"

begin;

-- 1. Colaborador: a conta de perfil `colaborador` exige vínculo com um colaborador existente
--    (constraint usuarios_colaborador_vinculo_obrigatorio).
insert into public.colaboradores (nome, matricula, email, setor, ativo)
values ('Lucas Querubim', '00000001', 'lucas@ecofit.com', 'TI', true)
on conflict (email) do update set ativo = true
returning id;

-- 2. Conta do colaborador, ligada ao cadastro acima pelo e-mail.
insert into public.usuarios (colaborador_id, email, senha_hash, role, ativo)
select
    c.id,
    'lucas@ecofit.com',
    '$argon2id$v=19$m=65536,t=3,p=4$jAkscU55ZmNQrIpYFhVH0g$VOJyu4ILAxOYrS4Dyan1r8+IpDo9a3J3tgxxctqAFzo',
    'colaborador',
    true
from public.colaboradores c
where c.email = 'lucas@ecofit.com'
on conflict (email) do update set
    senha_hash = excluded.senha_hash,
    ativo = true;

-- 3. Conta de administração: `role = 'admin'` não precisa de vínculo com colaborador.
insert into public.usuarios (email, senha_hash, role, ativo)
values (
    'admin@ecofit.com',
    '$argon2id$v=19$m=65536,t=3,p=4$jAkscU55ZmNQrIpYFhVH0g$VOJyu4ILAxOYrS4Dyan1r8+IpDo9a3J3tgxxctqAFzo',
    'admin',
    true
)
on conflict (email) do update set
    senha_hash = excluded.senha_hash,
    ativo = true;

commit;

-- Conferência, depois de rodar:
--   curl -X POST https://bb-massoterapia-ai.onrender.com/auth/login \
--     -H 'content-type: application/json' \
--     -d '{"email":"admin@ecofit.com","senha":"EcoFit123456"}'
-- Deve devolver `access_token`. Se continuar 401, o banco que você editou não é o que a API usa:
-- confira o `SUPABASE_URL` do serviço no painel do Render.
