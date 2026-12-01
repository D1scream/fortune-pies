# Лабораторные работы №6–9

В четырёх работах ты соберёшь API «Пирожки с предсказаниями», научишься запускать его в
двух клонах, восстанавливать данные из резервной копии и проверять изменения через
GitHub Actions. Команды ниже рассчитаны на Bash или Zsh в Linux. Список требований
приведён в [задании на реализацию](lab-implementation.md).

В примерах база называется `prediction_pies`, а таблица — `pies`, как в лабораторной №6.
Эти имена используются и в следующих работах.

## №6. API и локальная база

`devenv.nix` описывает инструменты и сервисы проекта. `devenv shell` делает доступными
Rust, SQLx CLI и переменные окружения. `devenv up` запускает PostgreSQL. У каждого клона
свой каталог данных и свой Unix-сокет, через который приложение подключается к базе.

Когда приходит `GET /pie`, Axum передаёт запрос обработчику. Обработчик берёт соединение
из пула SQLx, выбирает случайную строку из `pies` и возвращает JSON. В этой работе
`query_as` с `FromRow` преобразует строку результата в Rust-структуру, а запрос
проверяется при выполнении. Для демонстрации создай отдельный рабочий каталог из
коммита, которым завершилась лаба №6. В WSL используй путь в файловой системе Ubuntu.

```bash
git worktree add --detach ~/fortune-pies-lab6 0be8ed4
cd ~/fortune-pies-lab6
devenv up -d
devenv shell
export PGUSER="$(id -un)"
sqlx migrate run
psql "$DATABASE_URL" -c 'SELECT count(*) FROM pies;'
cargo run --locked --features sqlx/derive
```

Флаг `--features sqlx/derive` включает поддержку `FromRow` для этого коммита. Во втором
терминале открой тот же каталог и выполни
`devenv shell -- xh GET http://127.0.0.1:3000/pie`. После демонстрации останови API и
выполни `devenv down` в каталоге лабы №6. Пример ответа:

```json
{
  "id": "7bcf1ad0-4d12-4fd3-b754-415e74234f10",
  "prediction": "Сегодня повезёт",
  "created_at": "2026-11-24T08:00:00Z"
}
```

**Шпаргалка.** `DATABASE_URL` указывает на PostgreSQL, `APP_ADDR` задаёт адрес
HTTP-сервера, `sqlx migrate info` показывает состояние миграций. Если приложение
сообщает, что таблицы нет, проверь, что миграции применены к той же базе, к которой
подключается API. Повтори запуск в свежем клоне, чтобы проверить, что схема и начальные
данные восстанавливаются из файлов проекта. [Сценарий №6](06_script.md)

## №7. Миграции, два клона и качество кода

Миграция `migrations/002_add_prediction_category.up.sql` добавляет колонку
`category TEXT NOT NULL DEFAULT 'general'`. Значение `general` получают и существующие
строки. В отдельной учебной базе выполни `sqlx migrate revert --target-version 1`, чтобы
проверить обратную миграцию из `002_add_prediction_category.down.sql`. Она удаляет
колонку вместе со значениями. Затем выполни `sqlx migrate run`.

При `devenv up` миграции запускаются после готовности PostgreSQL, затем стартует API.
Запрос в `sqlx::query!` читает категорию, а API возвращает три поля из №6.

```sql
SELECT id, prediction, created_at, category
FROM pies
ORDER BY random()
LIMIT 1;
```

В учебном клоне с запущенной БД и применённой миграцией замени в макросе `category` на
`categories`. Команда `SQLX_OFFLINE=false cargo check` покажет ошибку столбца.
Восстанови имя колонки и повтори проверку.

Два клона могут работать одновременно, если каждому выделены собственные порты
PostgreSQL и API. `PGPORT` входит в строку подключения к БД, а из `PORT` приложение
берёт порт HTTP-сервера. Portless направляет запросы по `API_URL` на порт нужного клона.
Имя вычисляется из пути каталога, поэтому после перезапуска в том же каталоге URL
сохраняется.

**Шпаргалка.**

- `direnv allow` разрешает загрузку проверенного `.envrc` при входе в каталог.
- `psql "$DATABASE_URL" -Atc 'SELECT current_database(), inet_server_port();'`
  показывает базу и фактический TCP-порт. Сравни вывод в двух клонах и вызови `GET /pie`
  по обоим значениям `API_URL`.
- `fmt` исправляет форматирование. `chk` проверяет форматирование и запускает ShellCheck
  и Clippy.
- `prek install` устанавливает хуки. `pre-commit` запускает `chk`, а `commit-msg`
  проверяет сообщение через `convco`. Пример Conventional Commit —
  `feat(db): add prediction category`. [Сценарий №7](07-scenario.md)

## №8. Бэкапы и секреты

### Запуск с паролем

`pass` хранит значения в файлах, зашифрованных GPG. В обычном режиме PostgreSQL доверяет
локальным TCP-подключениям к учебной БД. Профиль `secrets` использует SCRAM для
TCP-подключений и создаёт роль выбранного профиля через локальный сокет. Скрипт
`with-db-password.sh` выбирает роль и передаёт пароль процессу через SecretSpec.

Останови обычный `devenv up` перед запуском `secrets` в том же клоне. Если он запущен в
фоне, используй `devenv down`. Войди в `devenv shell` и настрой `pass` с ключом GPG,
если хранилища ещё нет. Команды для GPG и `pass init` приведены в
[плане №8](08_plan.md).

```bash
secretspec set PGPASSWORD --profile development
secretspec set PGPASSWORD --profile staging
secretspec check --profile development
secretspec check --profile staging
```

По умолчанию используется `development`. Для staging выполни
`export PIES_SECRETS_PROFILE=staging` в терминале запуска и в других терминалах, где
запускаются команды этого профиля, включая бэкап.

```bash
devenv --profile secrets up
```

Для остановки фонового запуска с профилем `secrets` используется
`devenv --profile secrets down`.

Для ручного запуска API с паролем выбранного профиля используется
`bash scripts/with-db-password.sh cargo run --locked`.

### Бэкап и восстановление

`pg_dump` выгружает SQL, `zstd` сжимает его, GPG шифрует сжатый поток. В
`scripts/db-backup.sh` включи `pipefail`, чтобы сбой любой команды считался ошибкой
всего конвейера. Записывай зашифрованный результат во временный файл и переноси в
итоговый путь после успеха. С помощью `umask 077` ограничь доступ к создаваемым файлам.

Бэкап в обычном режиме из `devenv shell`.

```bash
export GPG_RECIPIENT='<отпечаток учебного ключа GPG>'
PGHOST=127.0.0.1 PGUSER=pies_local bash scripts/db-backup.sh backups/pies.sql.zst.gpg
```

Бэкап с паролем в другом терминале из того же клона.

```bash
devenv --profile secrets shell
export GPG_RECIPIENT='<отпечаток учебного ключа GPG>'
PGHOST=127.0.0.1 bash scripts/with-db-password.sh \
  bash scripts/db-backup.sh backups/pies.sql.zst.gpg
```

Оба примера используют один путь. Для нового бэкапа укажи свободное имя, если архив уже
существует. Восстановление выполняется в отдельной пустой БД через локальный сокет.

```bash
RESTORE_DB=prediction_pies_restore
socket="$DEVENV_RUNTIME/postgres"
createdb -h "$socket" -U "$(id -un)" "$RESTORE_DB"
set -o pipefail
gpg --decrypt backups/pies.sql.zst.gpg \
  | zstd -d \
  | psql -X -h "$socket" -U "$(id -un)" --set ON_ERROR_STOP=on --dbname "$RESTORE_DB"
psql -X -h "$socket" -U "$(id -un)" --dbname "$RESTORE_DB" -c 'SELECT count(*) FROM pies;'
```

### Расширение `pass fzf`

Установка готового расширения из корня проекта.

```bash
extensions="${PASSWORD_STORE_EXTENSIONS_DIR:-${PASSWORD_STORE_DIR:-$HOME/.password-store}/.extensions}"
mkdir -p "$extensions"
install -m 700 scripts/pass-extensions/fzf.bash "$extensions/fzf.bash"
export PASSWORD_STORE_ENABLE_EXTENSIONS=true
pass fzf
```

Расширение ищет имена записей. При выборе оно вызывает, например,
`pass show --clip demo/example`, чтобы скопировать значение в буфер обмена. В Git
хранится декларация `secretspec.toml`. Архивы, пароли и закрытые ключи хранятся
локально. [План №8](08_plan.md)

## №9. Результат проверки CI

На защите покажи успешный прогон GitHub Actions для итогового коммита и три прогона в
демонстрационной ветке. В красном прогоне лог должен указывать на падение unit-теста.
Тест проверяет, что предсказание из одних пробелов отклоняется, а непустое принимается.

Объясни, откуда runner берёт версии зависимостей (`Cargo.lock` и `devenv.lock`) и как
`.sqlx/` позволяет собрать запрос `query!` без PostgreSQL. У итогового коммита в
основной ветке должен быть успешный CI и опубликованный аннотированный тег `v0.1.0`.

После изменения SQL-запроса или схемы обнови `.sqlx/` из `devenv shell`. Для этого нужна
запущенная учебная БД с применёнными миграциями.

```bash
cargo sqlx prepare -- --all-targets
```

Для БД с паролем используется вариант из `devenv --profile secrets shell`.

```bash
bash scripts/with-db-password.sh cargo sqlx prepare -- --all-targets
```

[Сценарий №9](09_detailed_slide_notes.md)
