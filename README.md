# devops-netology

Учебный репозиторий курса Нетологии. Первая работа посвящена системам контроля версий и основным операциям Git.

## Какие файлы Terraform игнорирует Git

Правила в `terraform/.gitignore` действуют внутри каталога `terraform` и его подкаталогов. Общий `.gitignore` в корне оставлен для правил всего репозитория.

- `.terraform/` — рабочие каталоги, которые Terraform создаёт при инициализации для провайдеров, модулей и служебных данных.
- `*.tfstate` и `*.tfstate.*` — состояние инфраструктуры и его резервные копии. В них могут быть чувствительные данные.
- `crash.log` и `crash.*.log` — журналы аварийного завершения Terraform.
- `*.tfvars` и `*.tfvars.json` — файлы со значениями переменных окружения. В них могут оказаться пароли, ключи и другие секреты.
- `override.tf`, `override.tf.json`, `*_override.tf` и `*_override.tf.json` — локальные переопределения конфигурации.
- `.terraform.tfstate.lock.info` — временная информация о блокировке состояния.
- `.terraformrc` и `terraform.rc` — локальные настройки командной строки Terraform.

Основные файлы конфигурации, например `main.tf`, и файл блокировки версий провайдеров `.terraform.lock.hcl` можно добавить в Git. Правила для сохранённых планов и файлов графов в примере закомментированы.

[Шаблон Terraform.gitignore](https://github.com/github/gitignore/blob/main/Terraform.gitignore)

This repository contains practical exercises from the Netology DevOps course.
