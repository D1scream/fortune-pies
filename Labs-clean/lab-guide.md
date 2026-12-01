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

`pg_dump` выгружает SQL, `zstd` сжимает его, GPG шифрует сжатый поток. В
`scripts/db-backup.sh` включи `pipefail`, чтобы сбой любой команды считался ошибкой
всего конвейера. Записывай зашифрованный результат во временный файл и переноси в
итоговый путь после успеха. С помощью `umask 077` ограничь доступ к создаваемым файлам.

Пример для обычного локального режима. Для создания архива укажи отпечаток учебного
ключа в `GPG_RECIPIENT`. Восстановление выполняй в отдельной пустой БД через локальный
сокет.

```bash
PGHOST=127.0.0.1 PGUSER=pies_local bash scripts/db-backup.sh backups/pies.sql.zst.gpg
RESTORE_DB=prediction_pies_restore
socket="$DEVENV_RUNTIME/postgres"
createdb -h "$socket" -U "$(id -un)" "$RESTORE_DB"
set -o pipefail
gpg --decrypt backups/pies.sql.zst.gpg \
  | zstd -d \
  | psql -X -h "$socket" -U "$(id -un)" --set ON_ERROR_STOP=on --dbname "$RESTORE_DB"
psql -X -h "$socket" -U "$(id -un)" --dbname "$RESTORE_DB" -c 'SELECT count(*) FROM pies;'
```

`pass` хранит значения в файлах, зашифрованных GPG. В профиле devenv `secrets`
PostgreSQL требует пароль для TCP-подключений. Скрипт `with-db-password.sh` выбирает
роль и передаёт пароль процессу через SecretSpec. Строка `DATABASE_URL` содержит адрес,
порт, имя базы и роль.

**Шпаргалка.**

- `secretspec set PGPASSWORD --profile development` сохраняет пароль для разработки.
  Повтори с профилем `staging` и соответствующим паролем.
- `secretspec check --profile development` проверяет доступность пароля.
  `bash scripts/with-db-password.sh cargo run --locked` запускает API с паролем
  выбранного профиля.
- Расширение `pass fzf` ищет имена записей. При выборе оно вызывает, например,
  `pass show --clip demo/example`, чтобы скопировать значение в буфер обмена.
- В Git хранится декларация `secretspec.toml`. Архивы, пароли и закрытые ключи хранятся
  локально. [План №8](08_plan.md)

## №9. Результат проверки CI

На защите покажи успешный прогон GitHub Actions для итогового коммита и три прогона в
демонстрационной ветке. В красном прогоне лог должен указывать на падение unit-теста.
Тест проверяет, что предсказание из одних пробелов отклоняется, а непустое принимается.

Объясни, откуда runner берёт версии зависимостей (`Cargo.lock` и `devenv.lock`) и как
`.sqlx/` позволяет собрать запрос `query!` без PostgreSQL. У итогового коммита в
основной ветке должен быть успешный CI и опубликованный аннотированный тег `v0.1.0`.
[Сценарий №9](09_detailed_slide_notes.md)
