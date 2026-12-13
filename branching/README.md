# Ветвления в Git

[Граф GitHub Network](https://github.com/lobasov77777-debug/devops-netology/network) · [История `main`](https://github.com/lobasov77777-debug/devops-netology/commits/main/)

## Подготовка веток

В коммите `a7bc757` (`prepare for merge and rebase`) добавила `merge.sh` и `rebase.sh`. Первоначально `"$*"` передавал все аргументы в цикл одной строкой. От этого коммита создала `git-merge` и `git-rebase`.

- В `git-merge` коммит `bff2261` заменил `"$*"` на `"$@"`, а `b5f598f` заменил цикл на обработку аргументов с `shift`.
- В `main` коммит `31de52a` изменил `rebase.sh` на цикл с `"$@"` и добавил разделитель `=====`.
- В `git-rebase` коммиты `b390ad7` и `3eb0bfa` последовательно изменили строку вывода на `Parameter: $param` и `Next parameter: $param`.

![Ветки main, git-merge и git-rebase в GitHub Network до слияния](evidence/01-network-before-merge.jpg)

## Слияние `git-merge`

Выполнила `git merge git-merge` в `main`. Git объединил ветки без конфликтов. У коммита `d2ec76a` два родителя — прежняя вершина `main` (`31de52a`) и вершина `git-merge` (`b5f598f`). [Коммит слияния](https://github.com/lobasov77777-debug/devops-netology/commit/d2ec76ac46f2289fd057dd9624b0ba168c78fa0d)

![Merge-коммит с двумя родителями и правкой merge.sh](evidence/02-merge-commit.jpg)

## Интерактивный `rebase` ветки `git-rebase`

Выполнила `git rebase -i main` в ветке `git-rebase` и поставила `fixup` для второго коммита. Git дважды остановился на конфликте в `branching/rebase.sh`.

1. В первом конфликте оставила строку из `main` — `echo "\$@ Parameter #$count = $param"`. После `git add` изменений относительно `main` не осталось. Сохранила первый шаг пустым коммитом (`git commit --allow-empty -C REBASE_HEAD`), чтобы `fixup` присоединил вторую правку к нему и сохранил родительский merge-коммит.
2. Во втором конфликте оставила `echo "Next parameter: $param"`, выполнила `git add` и `git rebase --continue`. Получился один коммит `c53831a` поверх `d2ec76a`. [Результат rebase](https://github.com/lobasov77777-debug/devops-netology/commit/c53831ac5ebb5501f609287b6d0752bd6b8b00b3)

Обычный `git push` отклонился с `non-fast-forward`. Отправила переписанную ветку `git-rebase` с `--force-with-lease`, указав ожидаемый прежний SHA `3eb0bfa4c87a8cd09185a3de43deaa261e4d69a0`. Затем выполнила `git merge --ff-only git-rebase` в `main` и отправила `main` обычным `git push`. Ветка `main` переместилась с `d2ec76a` на `c53831a` без дополнительного merge-коммита.

![Коммит после rebase с одним родителем и окончательной строкой rebase.sh](evidence/03-rebase-commit.jpg)

Итоговый `git log --graph --oneline` на момент fast-forward

```text
* c53831a (main, git-rebase) git-rebase 1
*   d2ec76a Merge branch 'git-merge'
|\
| * b5f598f (git-merge) merge: use shift
| * bff2261 merge: @ instead *
* | 31de52a main: display each parameter in rebase.sh
|/
* a7bc757 prepare for merge and rebase
```

## Проверка скриптов

Проверила синтаксис обоих файлов через `bash -n` и запустила их с аргументами `alpha`, `"beta gamma"` и `delta`. Строка с пробелом осталась одним аргументом.

```text
$ bash branching/merge.sh alpha "beta gamma" delta
Parameter #1 = alpha
Parameter #2 = beta gamma
Parameter #3 = delta

$ bash branching/rebase.sh alpha "beta gamma" delta
Next parameter: alpha
Next parameter: beta gamma
Next parameter: delta
=====
```

Исходники — [`merge.sh`](merge.sh) и [`rebase.sh`](rebase.sh).
