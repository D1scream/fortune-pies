# Пирожки с предсказаниями

[Гид по лабораторным](Labs-clean/lab-guide.md)
[Требования](Labs-clean/lab-implementation.md)

## Запуск через devenv

Для работы в Linux установи Nix и devenv 2.4 или новее. В WSL держи клон в файловой
системе Ubuntu, например в `~/projects`, чтобы PostgreSQL мог выставить права на каталог
данных.

```bash
devenv up
```

PostgreSQL стартует первым, SQLx применяет миграции, затем запускается API. Из второго
терминала в том же клоне:

```bash
devenv shell
curl --resolve "${API_URL#http://}:80:127.0.0.1" "$API_URL/pie"
psql "$DATABASE_URL" -Atc 'SELECT current_database(), inet_server_port();'
```

Portless на Linux может запросить `sudo` для порта 80. Для проверки двух клонов запусти
их одновременно и сравни порты и значение `API_URL` в каждом.

## Лаба №6

Для демонстрации Unix-сокета, ручной миграции и запроса `query_as` используй коммит
`0be8ed4` в отдельном каталоге. Команды приведены в [гиде](Labs-clean/lab-guide.md).

## Лаба №7

В `migrations/` лежат начальная миграция и пара `*.up.sql` / `*.down.sql` для колонки
`category`. В отдельной учебной базе проверь откат командой
`sqlx migrate revert --target-version 1` и верни колонку командой `sqlx migrate run`.

При настроенном хуке direnv выполни `direnv allow`. В окружении проекта доступны `fmt`,
`chk` и `prek install`. Остановить запущенные в фоне процессы можно через `devenv down`
с теми же флагами профилей, что и при запуске.

Чтобы проверить SQL при компиляции по живой схеме, запусти PostgreSQL с применёнными
миграциями и выполни `SQLX_OFFLINE=false cargo check`.

## Лаба №8

Войди через `devenv shell`, инициализируй учебное хранилище `pass` с ключом GPG и
заполни профили. При уже настроенном хранилище используй его без повторного `pass init`.

```bash
secretspec set PGPASSWORD --profile development
secretspec set PGPASSWORD --profile staging
secretspec check --profile development
devenv --profile secrets up
```

Останови обычный `devenv up` перед запуском профиля `secrets` в том же клоне. Обычный
режим доверяет подключениям к учебной БД с loopback. Режим `secrets` требует SCRAM для
TCP-подключений и создаёт роль выбранного профиля через локальный сокет. Для staging
выставь `PIES_SECRETS_PROFILE=staging` в терминале, из которого запускаешь devenv и
команды для staging.

Чтобы создать архив защищённой БД, в другом терминале в том же клоне выполни:

```bash
devenv --profile secrets shell
export GPG_RECIPIENT='<отпечаток учебного ключа GPG>'
bash scripts/with-db-password.sh bash scripts/db-backup.sh backups/pies.sql.zst.gpg
```

Команды для восстановления в отдельную тестовую БД приведены в
[гиде](Labs-clean/lab-guide.md#8-%D0%B1%D1%8D%D0%BA%D0%B0%D0%BF%D1%8B-%D0%B8-%D1%81%D0%B5%D0%BA%D1%80%D0%B5%D1%82%D1%8B).
Для расширения `pass fzf` установи файл в каталог расширений хранилища:

```bash
extensions="${PASSWORD_STORE_EXTENSIONS_DIR:-${PASSWORD_STORE_DIR:-$HOME/.password-store}/.extensions}"
mkdir -p "$extensions"
install -m 700 scripts/pass-extensions/fzf.bash "$extensions/fzf.bash"
export PASSWORD_STORE_ENABLE_EXTENSIONS=true
pass fzf
```

## Лаба №9

В CI используются SQLx Offline и профиль SecretSpec без обязательных секретов. После
изменения SQL-запроса или схемы обнови `.sqlx/` на запущенной учебной БД с миграциями
командой `cargo sqlx prepare -- --all-targets`. Для SCRAM-режима запусти её через
`bash scripts/with-db-password.sh cargo sqlx prepare -- --all-targets`.

```bash
devenv shell -- chk
devenv shell -- cargo test --locked
```

Результат сдачи — успешный прогон GitHub Actions для итогового коммита, три прогона
демонстрации «успех → падение unit-теста → успех» и аннотированный тег `v0.1.0` на
проверенном коммите основной ветки.
[Критерии лабы №9](Labs-clean/lab-implementation.md).
