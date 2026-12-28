FROM alpine:latest

ENV LANG=C.UTF-8 \
    PIP_BREAK_SYSTEM_PACKAGES=1 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_FUND=false \
    OPENCODE_DISABLE_AUTOUPDATE=true \
    OPENCODE_DISABLE_LSP_DOWNLOAD=true \
    XDG_DATA_HOME=/home/opencode-dev/.local/share \
    XDG_CONFIG_HOME=/home/opencode-dev/.config \
    XDG_CACHE_HOME=/home/opencode-dev/.cache \
    PYTHONPATH=

# Недельная инвалидация кэша слоёв ниже (apk/npm/cargo). CI передаёт сюда номер
# недели (меняется раз в неделю), поэтому плановая пересборка реально подтягивает
# новые версии пакетов и @opencode/cli, а не живёт на мёртвом кэше; внутри недели
# значение стабильно — обычные push-сборки продолжают использовать кэш.
ARG CACHEBUST=0

RUN apk add --no-cache \
        bash \
        curl \
        wget \
        ca-certificates \
        unzip \
        tar \
        gzip \
        bzip2 \
        xz \
        zstd \
        git \
        git-lfs \
        openssh \
        openssh-client \
        coreutils \
        grep \
        sed \
        findutils \
        diffutils \
        gawk \
        time \
        util-linux \
        procps \
        which \
        tzdata \
        build-base \
        clang \
        cmake \
        pkgconf \
        make \
        gperf \
        meson \
        ccache \
        nodejs \
        npm \
        deno \
        go \
        rust \
        cargo \
        rust-clippy \
        rustfmt \
        rust-analyzer \
        python3 \
        py3-pip \
        python3-dev \
        zig \
        zls \
        lua-language-server \
        gopls \
        docker-cli \
        docker-cli-buildx \
        docker-cli-compose \
        ansible \
        ansible-lint \
        ripgrep \
        jq \
        fd \
        sqlite \
        fzf \
        github-cli \
        shellcheck \
        ruff \
        libstdc++
RUN CLANG_VER=$(clang --version | sed -n 's/.*clang version \([0-9]\{1,2\}\).*/\1/p') && \
    [ -n "$CLANG_VER" ] || { echo "ERROR: failed to parse clang version" >&2; exit 1; } && \
    apk add --no-cache "clang${CLANG_VER}-extra-tools" "clang${CLANG_VER}-dev" "lld${CLANG_VER}" && \
    git config --system --add safe.directory '*' && \
    git config --system user.name 'OpenCode Dev' && \
    git config --system user.email 'opencode-dev@localhost' && \
    curl -fsSL -o /usr/local/bin/hadolint \
        https://github.com/hadolint/hadolint/releases/download/v2.15.1/hadolint-Linux-x86_64 && \
    chmod 0755 /usr/local/bin/hadolint

RUN npm install -g \
        --allow-scripts=@opencode/cli \
        @opencode/cli \
        pyright \
        typescript \
        typescript-language-server \
        bash-language-server \
        @ansible/ansible-language-server \
        @tailwindcss/language-server \
        emmet-ls \
        vscode-langservers-extracted \
        yaml-language-server \
        @biomejs/biome \
        @vue/language-server \
        @astrojs/language-server \
        svelte-language-server \
        oxlint \
        dockerfile-language-server-nodejs

# hadolint ignore=DL3019
RUN apk add --no-cache openssl-dev && \
    CARGO_HOME=/usr/local/cargo cargo install --locked forgejo-cli -j 20 && \
    apk del openssl-dev
ENV PATH=/usr/local/cargo/bin:${PATH}

RUN adduser -D -u 1000 -h /home/opencode-dev opencode-dev && \
    mkdir -p /home/opencode-dev/.local/share/opencode \
             /home/opencode-dev/.config/opencode \
             /home/opencode-dev/.cache/opencode

RUN chown -R opencode-dev:opencode-dev /home/opencode-dev

# Каталог сессий OpenCode: владелец — opencode-dev (может писать),
# группе/остальным запись закрыта (go-w).
RUN install -d -m 755 -o opencode-dev -g opencode-dev /tmp/opencode

USER opencode-dev
WORKDIR /home/opencode-dev

# browse — MCP-сервер (stdio) для управления реальным браузером пользователя.
# В compose-сценарии /home/opencode-dev монтируется с хоста и затеняет эту
# копию; в образе browse нужен для запуска без монтирования home.
# --agent none: конфиг MCP прописан вручную в opencode.jsonc, а не установщиком.
RUN curl -fsSL https://opencode.ai/browse/install | bash -s -- --agent none

#CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
CMD ["opencode"]
