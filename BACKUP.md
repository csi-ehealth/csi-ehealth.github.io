# Backup do CSI eHealth (site e CMS)

Comando (nesta pasta): `make backup`. Gera `backups/backup-AAAA-MM-DD_HHMM.zip`.

## Entra no zip

| Arquivo | O que é |
|---|---|
| `cms/pb_data/data.db` | o conteúdo do CMS: notícias, membros, trabalhos, links e mensagens de contato |
| `cms/pb_data/auxiliary.db` | logs e dados auxiliares do PocketBase |
| `cms/pb_data/storage/` | arquivos enviados pelo CMS, como fotos (só existe se alguém enviou algum) |
| `cms/pb_data/backups/` | backups internos do PocketBase (hoje vazia) |
| `cms/pb_migrations/` | estrutura das coleções |
| `cms/pb_hooks/` | regras do CMS (ex.: mensagens de contato) |
| `cms/configs/` | nginx e systemd do servidor |

Para um backup consistente, pare o PocketBase antes (o comando avisa se achar um arquivo `-wal`, sinal de que ele está rodando).

## Fica de fora, de propósito

- **Chaves privadas** (`cms/ehealth-server.pem`, `cms/ehealth_ssh.pem`): um zip circula fácil. Guarde num cofre de senhas. Elas **não estão no git**, então o backup é a única cópia.
- **O binário `cms/pocketbase`** (32 MB): baixa-se de novo, na mesma versão.
- **`cms/pb_data/types.d.ts`**: é gerado pelo PocketBase.
- **O código do site** (os `.html`, `js/` e `style/`): está no git.

## Dados que só existem no servidor

O `make backup` copia a máquina onde roda. O CMS publicado (`http://200.156.91.194:4040/`) tem o conteúdo de verdade, e as mensagens de contato chegam só lá. O README descreve o servidor da UFF: o `pb_data/` fica em `~/ehealth/cms/` e você entra com `ssh uff`. Para trazer uma cópia para cá:

```bash
mkdir -p backups && ssh uff "cd ~/ehealth/cms && tar czf - pb_data" > backups/pb_data-uff-$(date +%Y-%m-%d).tgz
```

## Restaurar

1. Pare o PocketBase.
2. `unzip -o backups/backup-<data>.zip` (nesta pasta).
3. Suba de novo (`make local`).
