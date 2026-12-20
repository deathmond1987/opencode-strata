# opencode-strata

Образ с [OpenCode](https://opencode.ai) CLI и полным dev-тулейчейном, заточенный под работу
с локальной моделью через **Strata Engine** (llama.cpp-сервер). Образ собирается в CI
(Forgejo Actions) и публикуется в реестр Forgejo этого репозитория.

## Образ

```
192.168.1.37:3000/kosh/opencode-strata:latest
```

Что внутри (Alpine):

- **opencode CLI** + готовый конфиг V2: провайдер `strata`, модель `local-model`, контекст 131072
- **тулчейны**: nodejs/npm, go, rust/cargo, python3/pip, zig, clang/lld, cmake, meson, build-base
- **LSP-серверы**: pyright, typescript, gopls, rust-analyzer, clangd, zls, bash, lua, yaml, dockerfile, ansible и др.
- **инструменты**: git + git-lfs, docker-cli (+ buildx/compose), forgejo-cli, gh, ripgrep, fd, jq, fzf, shellcheck, ruff, sqlite
- пользователь `opencode-dev` (uid 1000), home — `/home/opencode-dev`
- `CMD ["opencode"]` — запускается TUI

Конфиг зашит в образ: `/home/opencode-dev/.config/opencode/opencode.jsonc`
(baseURL — `http://172.2.0.1:15000/v1`, API-ключ берётся из переменной окружения `STRATA_API_KEY`).

## Быстрый старт

```bash
# 1. забрать образ (при необходимости сначала docker login 192.168.1.37:3000)
docker pull 192.168.1.37:3000/kosh/opencode-strata:latest

# 2. запустить TUI в каталоге проекта
docker run --rm -it \
  -e STRATA_API_KEY="sk-strata-..." \
  -v "$(pwd)":/workspace \
  -w /workspace \
  192.168.1.37:3000/kosh/opencode-strata:latest
```

Переменная `STRATA_API_KEY` обязательна — без неё провайдер не авторизуется в Strata Engine.

### Web-режим (opencode serve)

Вместо TUI можно поднять сервер с веб-интерфейсом:

```bash
docker run --rm -d \
  -e STRATA_API_KEY="sk-strata-..." \
  -p 4096:4096 \
  -v "$(pwd)":/workspace -w /workspace \
  192.168.1.37:3000/kosh/opencode-strata:latest \
  opencode serve --hostname 0.0.0.0 --port 4096
```

### Если адрес Strata Engine другой

baseURL зашит в конфиг образа (`172.2.0.1:15000`). Если сервер модели недоступен по этому
адресу — смонтируйте свой конфиг поверх:

```bash
docker run --rm -it \
  -e STRATA_API_KEY="sk-strata-..." \
  -v ./my-opencode.jsonc:/home/opencode-dev/.config/opencode/opencode.jsonc:ro \
  192.168.1.37:3000/kosh/opencode-strata:latest
```

(актуальный шаблон конфига — `opencode.jsonc` в корне репозитория).

## Запуск через docker compose (рекомендуется)

В репозитории готовы compose-файлы:

| Файл | Что поднимает |
|---|---|
| `docker-compose-strata.yml` | Strata Engine (GPU, порт 15000) |
| `docker-compose.yml` | среду opencode (`opencode-env`) |
| `start-opencode.sh` | одна команда: стартует Strata (если не запущен), ждёт healthy, запускает opencode |

```bash
./start-opencode.sh            # интерактивный TUI
./start-opencode.sh run .      # либо любая другая команда opencode
```

`docker-compose.yml` монтирует:

- `./workspace:/workspace` — файлы проекта (рабочая директория контейнера)
- `./opencode:/home/opencode-dev/` — persistent home: конфиг, кэш, state, данные сессий
- `/var/run/docker.sock` + `group_add: 973` — доступ к docker-демонy хоста изнутри контейнера

Чтобы вместо локальной сборки (`build: ./opencode-build`) использовать образ из реестра,
замените в `docker-compose.yml` секцию `build` на:

```yaml
    image: 192.168.1.37:3000/kosh/opencode-strata:latest
```

## Сборка образа и CI/CD

Workflow: `.forgejo/workflows/build-image.yml`.

- **Триггеры**: push в `main` при изменении `opencode-build/**` или самого workflow;
  cron — еженедельно, понедельник 01:00 (время сервера); ручной запуск — `workflow_dispatch`.
- **Публикация**: только тег `latest` (sha-теги не пушатся, старые `sha-*` автоматически удаляются).
- **Авторизация пуша**: секрет репозитория `DEPLOY_TOKEN` (значение — открытый токен Forgejo).

Ручная пересборка без изменения кода: Forgejo → Actions → *Build and push container image* → Run workflow.

Локальная сборка (для отладки Dockerfile):

```bash
docker build -t 192.168.1.37:3000/kosh/opencode-strata:latest ./opencode-build
```

## Структура репозитория

```
opencode-build/Dockerfile        # образ
opencode.jsonc                   # конфиг opencode (V2), шаблон для своего окружения
docker-compose.yml               # среда opencode
docker-compose-strata.yml        # Strata Engine
start-opencode.sh                # запуск «одной кнопкой»
workspace/                       # рабочие файлы проекта
opencode/                        # persistent home контейнера (конфиг/кэш/state)
.forgejo/workflows/build-image.yml
AGENTS.md                        # заметки по модели и контексту
```