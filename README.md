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
- **browse** (`~/.local/bin/browse`) — MCP-сервер для управления реальным браузером; браузер на другой машине
  подключается к relay через расширение Chrome (`browse set hostname 0.0.0.0 && browse pair`)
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

В репозитории — один compose-файл `docker-compose.yml` с двумя сервисами:

| Сервис | Что поднимает |
|---|---|
| `strata` | Strata Engine (GPU, порт 15000); healthcheck из образа |
| `opencode-env` | **opencode server** (`opencode serve` на порту 4096); стартует только после `strata` в состоянии healthy |

Плюс `start-opencode.sh` — одна команда: стартует Strata (если не запущен), ждёт
healthy и поднимает сервер в фоне.

```bash
./start-opencode.sh                          # сервер в фоне (основной сценарий)
./start-opencode.sh run 'промпт'            # неинтерактивный режим opencode
# любые другие аргументы скрипта уходят как есть в opencode (TUI и т.п.)
```

### Подключение к серверу с хоста

Сервер (`opencode serve`) отдаёт HTTP-API и web UI на `4096` (пароль — `OPENCODE_PASSWORD`
из `docker-compose.yml`):

```bash
# TUI на хосте, подключающийся к серверу в контейнере:
OPENCODE_PASSWORD=<пароль> opencode --server http://<host>:4096

# Desktop-приложение: в поле server address указать http://<host>:4096, ввести пароль

# Web UI: сгенерировать одноразовую ссылку/QR и открыть её в браузере:
docker exec opencode-dev opencode pair
```

Интерактивный TUI **внутри** контейнера:

```bash
docker compose run --rm opencode-env opencode
```

`docker-compose.yml` монтирует:

- `./workspace:/workspace` — файлы проекта (рабочая директория контейнера)
- `./opencode:/home/opencode-dev/` — persistent home: конфиг, кэш, state, данные сессий
- `/var/run/docker.sock` + `group_add: 973` — доступ к docker-демонy хоста изнутри контейнера

### docker compose с уже собранным образом (из реестра)

По умолчанию `docker-compose.yml` собирает образ локально (`build: ./opencode-build`).
Чтобы использовать готовый образ из реестра, есть два способа.

**Способ 1 — правка `docker-compose.yml`** (самый предсказуемый):
замените строку `build: ./opencode-build` на:

```yaml
    image: 192.168.1.37:3000/kosh/opencode-strata:latest
```

**Способ 2 — override-файл** (репозиторный файл не трогаем; compose подхватывает
`docker-compose.override.yml` автоматически, если он лежит рядом):

```yaml
# docker-compose.override.yml
services:
  opencode-env:
    image: 192.168.1.37:3000/kosh/opencode-strata:latest
```

Полный цикл команд:

```bash
# 1. забрать свежий образ
docker compose pull opencode-env        # при override-способе сначала pull,
                                        # чтобы compose гарантированно взял реестр, а не local build

# 2. поднять контейнер (opencode serve стартует внутри, контейнер живёт в фоне)
docker compose up -d opencode-env

# 3. проверить сервер или открыть shell в контейнере
curl -u opencode:qweqweqwe http://localhost:4096/api/info   # проверка сервера
docker exec -it opencode-dev bash      # отдельная shell-сессия в контейнере

# 4. остановить
docker compose down                    # убрать контейнеры проекта
docker stop opencode-dev               # либо просто остановить контейнер
```

Одноразовый интерактивный запуск (без фонового контейнера) — так работает
`start-opencode.sh`:

```bash
docker compose run --rm opencode-env           # TUI
docker compose run --rm opencode-env --help    # любая другая команда opencode
```

**Обновление после новой CI-сборки** (образ в реестре — единственный тег `latest`,
поэтому достаточно перетянуть и пересоздать контейнер):

```bash
docker compose pull opencode-env
docker compose up -d opencode-env        # пересоздаст контейнер из нового образа
```

**Вместе со Strata Engine** (модель должна быть доступна по адресу из конфига
`baseURL`, по умолчанию `http://172.2.0.1:15000/v1`). Strata и opencode теперь
описаны в одном `docker-compose.yml`, а `opencode-env` стартует только после того,
как `strata` перейдёт в состояние healthy (`depends_on: condition: service_healthy`,
healthcheck наследуется от образа):

```bash
docker compose up -d    # поднимет strata, дождётся healthy и стартует opencode server
```

Или одной командой `./start-opencode.sh` — скрипт сам поднимет Strata, дождётся
healthy и запустит opencode (использует тот образ, на который настроен compose).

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
docker-compose.yml               # Strata Engine + opencode server (один файл, opencode ждёт healthy strata)
start-opencode.sh                # запуск «одной кнопкой»
workspace/                       # рабочие файлы проекта
opencode/                        # persistent home контейнера (конфиг/кэш/state)
.forgejo/workflows/build-image.yml
AGENTS.md                        # заметки по модели и контексту
```