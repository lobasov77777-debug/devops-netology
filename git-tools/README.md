# Домашнее задание «Инструменты Git»

Для проверки склонировала полную историю Terraform командой `git clone --no-checkout https://github.com/hashicorp/terraform.git`. Команды ниже выполняла внутри клона. [Исходный репозиторий Terraform](https://github.com/hashicorp/terraform)

## 1. Полный хеш коммита `aefea`

**`aefead2207ef7e2aa5dc81a34aedf0cad4c32545`** — `Update CHANGELOG.md`. Команда показывает полный хеш (`%H`) и тему сообщения (`%s`). [Коммит Terraform](https://github.com/hashicorp/terraform/commit/aefead2207ef7e2aa5dc81a34aedf0cad4c32545)

```bash
git show -s --format='%H %s' aefea
```

## 2. Тег коммита `85024d3`

На коммит указывает тег **`v0.12.23`**. Команда `--points-at` находит теги, указывающие на конкретный объект. [Тег v0.12.23](https://github.com/hashicorp/terraform/releases/tag/v0.12.23)

```bash
git tag --points-at 85024d3
```

## 3. Родители коммита `b8d720`

У коммита слияния **два родителя**. Формат `%P` выдаёт их полные хеши в порядке родителей. [Коммит слияния](https://github.com/hashicorp/terraform/commit/b8d720f8340221f2146e4e4870bf2ee0bc48f2d5)

1. `56cd7859e05c36c06b56d013b55a252d0bb7e158`
2. `9ea88f22fc6269854151c571162c5bcf958bee2b`

```bash
git show -s --format='%P' b8d720
```

![Оба родителя merge-коммита b8d720](evidence/01-merge-parents.jpg)

## 4. Коммиты в диапазоне `v0.12.23..v0.12.24`

В диапазоне **10 коммитов**. Две точки выбирают коммиты, достижимые от `v0.12.24`, за вычетом коммитов, достижимых от `v0.12.23`. Коммит верхнего тега входит в список. [Сравнение версий Terraform](https://github.com/hashicorp/terraform/compare/v0.12.23...v0.12.24)

```bash
git log --format='%H %s' v0.12.23..v0.12.24
git rev-list --count v0.12.23..v0.12.24
```

| Полный хеш | Сообщение коммита |
| --- | --- |
| `33ff1c03bb960b332be3af2e333462dde88b279e` | v0.12.24 |
| `b14b74c4939dcab573326f4e3ee2a62e23e12f89` | [Website] vmc provider links |
| `3f235065b9347a758efadc92295b540ee0a5e26e` | Update CHANGELOG.md |
| `6ae64e247b332925b872447e9ce869657281c2bf` | registry: Fix panic when server is unreachable |
| `5c619ca1baf2e21a155fcdb4c264cc9e24a2a353` | website: Remove links to the getting started guide's old location |
| `06275647e2b53d97d4f0a19a0fec11f6d69820b5` | Update CHANGELOG.md |
| `d5f9411f5108260320064349b757f55c09bc4b80` | command: Fix bug when using terraform login on Windows |
| `4b6d06cc5dcb78af637bbb19c198faff37a066ed` | Update CHANGELOG.md |
| `dd01a35078f040ca984cdd349f18d0b67e486c35` | Update CHANGELOG.md |
| `225466bc3e5f35baa5d07197bbc079345b77525e` | Cleanup after v0.12.23 release |

![Сравнение тегов v0.12.23 и v0.12.24 показывает 10 коммитов](evidence/02-release-comparison.jpg)

## 5. Создание функции `providerSource`

Функция появилась в коммите **`8c928e83589d90a031f811fae52a81be7153e82f`** (`main: Consult local directories as potential mirrors of providers`). `git grep` нашёл файл с определением. `git log -S` нашёл изменение числа вхождений строки объявления, а `git show` подтвердил, что в этом коммите добавлены и файл, и функция. [Коммит создания `providerSource`](https://github.com/hashicorp/terraform/commit/8c928e83589d90a031f811fae52a81be7153e82f)

```bash
git grep -n -E '^func providerSource\(' v0.13.0 -- '*.go'
git log --all --format='%H %s' -S 'func providerSource(' -- provider_source.go
git show 8c928e83589d90a031f811fae52a81be7153e82f -- provider_source.go
```

## 6. История функции `globalPluginDirs`

По `git log -S` нашла добавление и удаление объявления в `plugins.go`. В родительском коммите удаления функция ещё была в файле. От него `git log -L` проследил диапазон строк от объявления функции до закрывающей фигурной скобки и показал создание и четыре изменения тела.

```bash
git log --all --format='%H %s' -S 'func globalPluginDirs(' -- plugins.go
git log '7c4aeac5f30aed09c5ef3198141b033eea9912be^' --no-patch \
  --format='%H %s' -L '/^func globalPluginDirs(/,/^}/:plugins.go'
```

| Полный хеш | Сообщение коммита |
| --- | --- |
| [`78b12205587fe839f10d946ea3fdc06719decb05`](https://github.com/hashicorp/terraform/commit/78b12205587fe839f10d946ea3fdc06719decb05) | Remove config.go and update things using its aliases |
| [`52dbf94834cb970b510f2fba853a5b49ad9b1a46`](https://github.com/hashicorp/terraform/commit/52dbf94834cb970b510f2fba853a5b49ad9b1a46) | keep .terraform.d/plugins for discovery |
| [`41ab0aef7a0fe030e84018973a64135b11abcd70`](https://github.com/hashicorp/terraform/commit/41ab0aef7a0fe030e84018973a64135b11abcd70) | Add missing OS_ARCH dir to global plugin paths |
| [`66ebff90cdfaa6938f26f908c7ebad8d547fea17`](https://github.com/hashicorp/terraform/commit/66ebff90cdfaa6938f26f908c7ebad8d547fea17) | move some more plugin search path logic to command |
| [`8364383c359a6b738a436d1b7745ccdce178df47`](https://github.com/hashicorp/terraform/commit/8364383c359a6b738a436d1b7745ccdce178df47) | Push plugin discovery down into command package |

В 2024 году коммит `7c4aeac5f30aed09c5ef3198141b033eea9912be` (`stacks: load credentials from config file on startup (#35952)`) удалил `plugins.go` вместе с функцией. Удаление видно в `git show 7c4aeac -- plugins.go`. [Коммит удаления](https://github.com/hashicorp/terraform/commit/7c4aeac5f30aed09c5ef3198141b033eea9912be)

## 7. Автор функции `synchronizedWriters`

Автор — **Martin Atkins**. `git blame` для строки 15 в `synchronized_writers.go` на теге `v0.12.24` указал на коммит `5ac311e2a91e381e2f52234668b49ba670aa0fe5` (`main: synchronize writes to VT100-faker on Windows`). `git show` подтвердил, что в этом коммите файл с определением добавлен. [Строка в GitHub Blame](https://github.com/hashicorp/terraform/blame/v0.12.24/synchronized_writers.go#L15)

```bash
git blame -L '/^func synchronizedWriters(/,+1' v0.12.24 -- synchronized_writers.go
git show --format='%H%n%an%n%s' 5ac311e2a91e381e2f52234668b49ba670aa0fe5 -- synchronized_writers.go
```

![Определение synchronizedWriters и коммит пользователя apparentlymart](evidence/03-synchronized-writers-author.jpg)
