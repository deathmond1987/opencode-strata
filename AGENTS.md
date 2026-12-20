# opencode-strata

Проект с конфигурацией OpenCode и развёртыванием Strata Engine (llama.cpp-сервер).

## Модель и контекст

- Модель: `strata/local-model` (на стороне Strata Engine — `qwen4-35b-a3b-ud-iq4_xs`)
- **Контекст модели: 131072 токена (128k)**
- Максимальный выход: 131064 токена
- Лимиты зафиксированы в `opencode.jsonc` (`providers.strata.models.local-model.limit`)

Не уменьшай лимиты в конфиге: Strata Engine действительно поддерживает контекст 128k, и сессии должны использовать всё окно.