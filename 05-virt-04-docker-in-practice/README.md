# Практическое применение Docker

[Задание Нетологии](https://github.com/netology-code/virtd-homeworks/blob/shvirtd-1/05-virt-04-docker-in-practice/README.md) · [Мой форк приложения](https://github.com/lobasov77777-debug/shvirtd-example-python)

Выполнила практику 20 декабря 2026 года. На снимках терминала показан сохранённый вывод SSH-сеансов. В облачной выборке скрыла адрес своего VPN.

## Задача 0. Проверка Docker Compose

Команда `docker-compose --version` вернула `command not found`. Установлен плагин `docker compose` версии v2.35.1. Предупреждение относится к устаревшему полю `version` в исходном `proxy.yaml`. Compose прочитал все четыре сервиса.

![Проверка команд и состава проекта](evidence/00-compose.jpg)

[Вывод терминала](evidence/00-compose.txt)

## Задача 1. Сборка приложения

В [форк](https://github.com/lobasov77777-debug/shvirtd-example-python) добавила пять файлов. Исходные файлы оставила без изменений.

- [Dockerfile.python](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/Dockerfile.python) устанавливает зависимости на первой стадии и переносит их вместе с приложением в финальный образ на базе `python:3.12-slim`. Uvicorn запускается от непривилегированного пользователя на порту 5000.
- [.dockerignore](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/.dockerignore) ограничивает контекст сборки кодом и списком зависимостей. [.gitignore](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/.gitignore) исключает локальные настройки и дампы.
- [compose.yaml](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/compose.yaml) объединяет приложение с базой и прокси. [deploy.sh](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/deploy.sh) разворачивает проект на сервере.

### Дополнительные пункты

Запустила исходное приложение через Uvicorn в `venv` с Python 3.12.16. Для подключения использовала MySQL из Compose. В тестовом запросе передала заголовок `X-Real-IP` со значением `127.0.0.1`.

Для управления таблицей добавила `DB_TABLE` в копию приложения при сборке. По умолчанию используется `requests`. До подстановки имени в SQL проверяются допустимые символы и длина. В контейнере с `DB_TABLE=practice_events` проверила создание таблицы, запись и чтение одной строки.

![Запуск в venv и проверка таблицы practice_events](evidence/01-python.jpg)

[Вывод терминала](evidence/01-python.txt)

## Задача 2*. Сканирование в Yandex Container Registry

Создала реестр командой `yc container registry create --name test`. Авторизовала локальный Docker через `--password-stdin`, присвоила собранному образу тег `cr.yandex/crp37b2bc7eokbt94e54/web:1.0` и отправила его командой `docker push`. Запустила `yc container image scan crpqf29hjreu7qmf3qc5`.

| Степень опасности | Число находок |
|---|---:|
| Высокая | 51 |
| Средняя | 72 |
| Низкая | 68 |
| Не определена | 11 |
| **Всего** | **202** |

[Итог сканирования READY](scan.json) · [Полный отчёт по пакетам и CVE](vulnerabilities.json)

## Задача 3. Локальный запуск и SQL

Подключила `proxy.yaml` через `include`. В сети `backend` у сервиса `web` адрес `172.20.0.5`, у `db` — `172.20.0.10`. Приложение обращается к MySQL 8 по имени `db` после успешной проверки готовности. Оба сервиса перезапускаются при ошибке. Параметры подключения берутся из исходного `.env`.

Запрос `curl -L http://127.0.0.1:8090` вернул время и адрес клиента. Проверила содержимое базы командами ниже, затем остановила локальный проект через `docker compose down --volumes`.

```sql
SHOW DATABASES;
USE virtd;
SHOW TABLES;
SELECT * FROM requests LIMIT 10;
```

![Локальная база virtd и запросы с 127.0.0.1](evidence/03-local.jpg)

[Вывод терминала](evidence/03-local.txt)

## Задача 4. Развёртывание в Yandex Cloud

Подключилась по SSH к прерываемой ВМ Ubuntu 22.04 с 2 ГиБ памяти. Установила Docker и Compose. [Скрипт](https://github.com/lobasov77777-debug/shvirtd-example-python/blob/main/deploy.sh) клонирует [форк](https://github.com/lobasov77777-debug/shvirtd-example-python) в `/opt/shvirtd-example-python` и запускает проект. На сервере поверх учебного `.env` подключила закрытый `.env.local` со случайными паролями. При первом запуске исправила права чтения конфигурации HAProxy и кода FastAPI. В итоговом скрипте строгая маска `077` применяется перед записью секретов.

[Внешняя проверка Check-Host](https://check-host.net/check-report/616744c8kcb4) дала HTTP 200 из 13 точек. Часть узлов не дождалась ответа. Запросы прошли через Nginx на порту 8090, HAProxy на 8080 и FastAPI на 5000. В MySQL обнаружила 15 строк, включая два контрольных запроса до внешней проверки.

![Первые десять строк и общее количество запросов на облачной ВМ](evidence/04-cloud.jpg)

[Вывод терминала](evidence/04-cloud.txt)

### Дополнительный пункт. Удалённый Docker Context

Создала контекст `practice04` с подключением по SSH. Команда `docker --context practice04 ps -a` показала четыре работающих контейнера, в том числе MySQL со статусом `healthy`.

![Список контекстов и удалённых контейнеров](evidence/04-context.jpg)

[Вывод терминала](evidence/04-context.txt)

## Задача 5*. Резервное копирование MySQL

[Скрипт backup.sh](backup.sh) находит сеть базы `shvirtd-example-python_backend` и запускает в ней одноразовый контейнер `schnitzler/mysqldump`. Для подключения к MySQL 8 установила в нём `mariadb-connector-c`. Скрипт получает параметры из файлов окружения и сохраняет в `/opt/backup` сжатый дамп только после проверки архива и наличия `CREATE TABLE`.

Первый запуск выполнила вручную. Затем установила [задание cron](practice-backup) в `/etc/cron.d/practice-backup`. Копии появились в 09:08:43, 09:09:01 и 09:10:01 UTC. Все три прошли проверку `gzip -t`.

![Поминутное расписание и проверка трёх архивов](evidence/05-backup.jpg)

[Вывод терминала](evidence/05-backup.txt)

## Задача 6. Извлечение Terraform

Скачала `hashicorp/terraform:latest` и сохранила образ командой `docker save`. Через Dive 0.13.1 нашла инструкцию копирования `/bin/terraform` в слое с индексом 3.

![Загрузка, сохранение образа и поиск слоя через Dive](evidence/06-dive.jpg)

[Вывод терминала](evidence/06-dive.txt)

Из `manifest.json` взяла путь `Layers[3]` и извлекла `bin/terraform` из соответствующего архива. Бинарный файл запустился на Linux и показал версию 1.17.3. SHA-256 извлечённого файла совпал с контрольной суммой внутри контейнера.

![Извлечение, запуск и сверка SHA-256](evidence/06-extract.jpg)

[Вывод терминала](evidence/06-extract.txt)
