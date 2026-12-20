# Оркестрация группой Docker-контейнеров на примере Docker Compose

[Условие задания Нетологии](https://github.com/netology-code/virtd-homeworks/blob/shvirtd-1/05-virt-03-docker-intro/README.md)

Практику выполнила 19–20 декабря 2026 года на локальной ВМ Ubuntu в VirtualBox. На снимках терминала показан сохранённый вывод SSH-сеансов. При установке редактора на снимке пропущены промежуточные строки загрузки пакетов. Полные журналы приложены к задачам. Снимки Portainer сделаны во время работы стека.

## Задача 1. Образ custom-nginx

Проверила Docker Engine 28.1.1 и плагин Docker Compose v2.35.1. Базовый `nginx:1.29.0` скачался с Docker Hub напрямую, поэтому настройка зеркал не потребовалась.

[Dockerfile](Dockerfile) заменяет стандартный `/usr/share/nginx/html/index.html` файлом [index.html](index.html). Собрала образ `custom-nginx:1.0.0` и опубликовала его в [публичном репозитории Docker Hub](https://hub.docker.com/r/sorokonozhka/custom-nginx) с тегом `1.0.0`. [Страница General](https://hub.docker.com/repository/docker/sorokonozhka/custom-nginx/general) доступна владельцу репозитория.

```bash
docker pull sorokonozhka/custom-nginx:1.0.0
```

После выхода из аккаунта повторила `docker pull` с пустой конфигурацией авторизации. Digest опубликованного манифеста совпал с ответом на `docker push`, ID образа совпал с ID локальной сборки. Файл внутри контейнера побайтно совпал с исходным `index.html`.

[Сборка и запуск](console/01-02_build_and_run.txt) · [Публикация и проверка доступа](console/01_docker_hub.txt)

## Задача 2. Запуск и проверка страницы

Запустила контейнер `kolesnikova-aa-custom-nginx-t2` в фоне с пробросом `127.0.0.1:8080 → 80/tcp` и переименовала его в `custom-nginx-t2`. После переименования ID сохранился. Выполнила составную команду из задания. Запрос `curl` к `127.0.0.1:8080` вернул исходную HTML-страницу.

![Запуск, переименование, дата, docker ps, ss, журнал, base64 и curl](evidence/01-task2-container.jpg)

## Задача 3. Attach, Nginx и проброс порта

Подключилась к основному процессу командой `docker attach custom-nginx-t2`. После `Ctrl+C` Docker передал Nginx сигнал `SIGINT`. Главный процесс Nginx, PID 1 внутри контейнера, завершился штатно. Поэтому `docker ps -a` показал `Exited (0)`. [Документация docker attach](https://docs.docker.com/reference/cli/docker/container/attach/)

![Attach, SIGINT и Exited (0)](evidence/02-task3-attach.jpg)

Запустила тот же контейнер, выполнила команды в Bash через `docker exec -it custom-nginx-t2 bash -c`, установила `vim-tiny` и изменила директивы `listen` с 80 на 81. После `nginx -s reload` внутри контейнера порт 80 перестал отвечать, а порт 81 вернул HTML.

![Установка редактора и изменение порта](evidence/03-task3-editor.jpg)

На хосте `ss` по-прежнему показывал слушающий `127.0.0.1:8080`, а `docker port` — `80/tcp → 127.0.0.1:8080`. Docker продолжал направлять запрос на порт 80 контейнера, который Nginx уже не слушал. Поэтому хостовый `curl` вернул `Empty reply from server`.

![Проверка портов изнутри контейнера и с хоста](evidence/04-task3-port-mismatch.jpg)

### Задача 3.11* — исправление проброса без пересоздания контейнера

Остановила учебный контейнер и Docker на локальной ВМ. [Скрипт изменения проброса](task3/repair_ports.py) сохранил копии двух файлов и заменил только порт назначения в `PortBindings` и `ExposedPorts`. После запуска Docker и того же контейнера `docker port` показал `81/tcp → 127.0.0.1:8080`, а `curl` снова вернул страницу. До и после правки полный ID контейнера совпал. Конфигурация Nginx сохранила порт 81. После проверки выполнила `docker rm -f custom-nginx-t2` при работающем контейнере. [Описание способа](https://www.baeldung.com/linux/assign-port-docker-container)

![Тот же ID, исправленный проброс, ответ curl и принудительное удаление](evidence/05-task3-star-repair.jpg)

[Вывод attach и установки редактора](console/03_attach_reload_and_ports.txt) · [Проверка портов](console/03_ports_inside_outside.txt) · [Исправление проброса и удаление](console/03_star_repair_and_remove.txt)

## Задача 4. Общая папка

Подключила текущую рабочую папку к `/data` контейнеров `centos:7` и `debian:bookworm-slim` через `-v "$(pwd):/data"`. Первый файл создала в CentOS, второй — на хосте. Команда через `docker exec` в Debian показала оба имени и содержимое обоих файлов. [Вывод команд](console/04_bind_mount.txt)

![Оба файла из общей папки видны в Debian](evidence/06-task4-bind-mount.jpg)

## Задача 5. Compose, Registry и Portainer

1. При наличии `compose.yaml` и `docker-compose.yaml` команда `docker compose up -d` выбрала `compose.yaml` как основное имя файла. В списке появился только Portainer. После добавления `include: [./docker-compose.yaml]` в `compose.yaml` Compose запустил Portainer и Registry. [Приоритет имён](https://docs.docker.com/compose/intro/compose-application-model/#the-compose-file) · [Справка по include](https://docs.docker.com/reference/compose-file/include/)

   ![Приоритет compose.yaml и запуск обоих сервисов через include](evidence/07a-task5-compose-include.jpg)

2. Присвоила образу тег `127.0.0.1:5000/custom-nginx:latest` и выполнила `docker push`. API Registry вернул `{"name":"custom-nginx","tags":["latest"]}`. [Документация Registry](https://distribution.github.io/distribution/about/deploying/)

   ![Загрузка custom-nginx:latest в локальный Registry](evidence/07b-task5-registry-push.jpg)

3. Создала локального администратора Portainer 2.45.6 через штатный API с одноразовым токеном первичной настройки. Вошла через `http://127.0.0.1:9000` по локальному SSH-туннелю. В Portainer порт 9000 используется для HTTP, а стандартный порт HTTPS — 9443. В окружении `local` через **Stacks → Add stack → Web editor** развернула `netology-nginx` из [манифеста стека](task5/portainer-stack.yaml). Запрос к `127.0.0.1:9090` вернул нужный HTML. [Установка Portainer](https://docs.portainer.io/start/install-ce/server/docker/linux) · [Инициализация администратора](https://docs.portainer.io/api/examples#initialize-the-admin-password)

   ![Развёрнутый стек в Portainer](evidence/08-task5-portainer-stack.jpg)

4. В **Inspect → Tree** раскрыла `Config`. На снимке видны `AppArmorProfile: docker-default`, образ из локального Registry в `Config.Image` и `Driver: overlay2`.

   ![Inspect от AppArmorProfile до Driver, Config раскрыт](evidence/09-task5-portainer-inspect.jpg)

5. Удалила `compose.yaml` из рабочего каталога. Compose прочитал оставшийся `docker-compose.yaml` и предупредил о контейнере `task5-portainer-1`. Он относился к тому же проекту, но сервиса `portainer` в оставшемся файле уже не было. Выполнила `docker compose up -d --remove-orphans`. Проект `task5` погасила одной командой `docker compose down --volumes`. Стек `netology-nginx` был самостоятельным проектом, поэтому для него выполнила отдельный `down`. Предупреждение о `version` означает, что современный Compose V2 игнорирует это поле.

   ![Предупреждение, удаление orphan-контейнера и остановка проекта](evidence/10-task5-orphans-and-down.jpg)

[Исходный compose.yaml](task5/compose.initial.yaml) · [Итоговый compose.yaml с include](task5/compose.yaml) · [docker-compose.yaml для Registry](task5/docker-compose.yaml) · [Вывод Compose и Registry](console/05_compose_and_registry.txt) · [Вывод orphan и down](console/05_orphans_and_down.txt)
