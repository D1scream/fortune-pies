# Пирожки с предсказаниями

Учебный API на Rust, который возвращает случайное предсказание из PostgreSQL по
`GET /pie`.

## Запуск через devenv

Для запуска в Linux нужны Nix и devenv 2.4 или новее.

```bash
devenv up
```

`devenv up` запускает PostgreSQL, применяет миграции и поднимает API. Portless может
запросить `sudo` для порта 80.

Проверка API в другом терминале из того же каталога.

```bash
devenv shell
curl --resolve "${API_URL#http://}:80:127.0.0.1" "$API_URL/pie"
```

Для фонового запуска используется `devenv up -d`, для остановки — `devenv down`.

## Проверки

Для проверок PostgreSQL не требуется. SQLx использует метаданные из `.sqlx/`.

```bash
devenv shell -- chk
devenv shell -- cargo test --locked
```

После изменения SQL-запросов или схемы обновляются метаданные SQLx. Команды приведены в
[гиде к лабе №9](Labs-clean/lab-guide.md#9-%D1%80%D0%B5%D0%B7%D1%83%D0%BB%D1%8C%D1%82%D0%B0%D1%82-%D0%BF%D1%80%D0%BE%D0%B2%D0%B5%D1%80%D0%BA%D0%B8-ci).

- [CI основной ветки](https://github.com/D1scream/fortune-pies/actions/workflows/ci.yml?query=branch%3Amaster)
- [Демонстрационные прогоны](https://github.com/D1scream/fortune-pies/actions/workflows/ci.yml?query=branch%3Alab09%2Fdemo)
- [Итоговая версия v0.1.0](https://github.com/D1scream/fortune-pies/tree/v0.1.0)

## Лабораторные работы

- [№6. API и локальная база](Labs-clean/lab-guide.md#6-api-%D0%B8-%D0%BB%D0%BE%D0%BA%D0%B0%D0%BB%D1%8C%D0%BD%D0%B0%D1%8F-%D0%B1%D0%B0%D0%B7%D0%B0)
  — отдельный worktree с версией проекта для этой работы.
- [№7. Миграции, два клона и качество кода](Labs-clean/lab-guide.md#7-%D0%BC%D0%B8%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8-%D0%B4%D0%B2%D0%B0-%D0%BA%D0%BB%D0%BE%D0%BD%D0%B0-%D0%B8-%D0%BA%D0%B0%D1%87%D0%B5%D1%81%D1%82%D0%B2%D0%BE-%D0%BA%D0%BE%D0%B4%D0%B0)
- [№8. Бэкапы и секреты](Labs-clean/lab-guide.md#8-%D0%B1%D1%8D%D0%BA%D0%B0%D0%BF%D1%8B-%D0%B8-%D1%81%D0%B5%D0%BA%D1%80%D0%B5%D1%82%D1%8B)
- [№9. Результат проверки CI](Labs-clean/lab-guide.md#9-%D1%80%D0%B5%D0%B7%D1%83%D0%BB%D1%8C%D1%82%D0%B0%D1%82-%D0%BF%D1%80%D0%BE%D0%B2%D0%B5%D1%80%D0%BA%D0%B8-ci)
- [Требования к работам №6–9](Labs-clean/lab-implementation.md)
