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
        cmake \
        pkgconf \
        make \
        gperf \
        meson \
        ccache \
        nodejs \
        npm \
        typescript \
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
        dockerfile-language-server-nodejs

RUN apk add openssl-dev && \
    cargo install --locked forgejo-cli -j 20 && \
    apk del openssl-dev

RUN adduser -D -u 1000 -h /home/opencode-dev opencode-dev && \
    mkdir -p /home/opencode-dev/.local/share/opencode \
             /home/opencode-dev/.config/opencode \
             /home/opencode-dev/.cache/opencode

COPY --chown=opencode-dev:opencode-dev <<'JSONC' /home/opencode-dev/.config/opencode/opencode.jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "model": "strata/local-model",
  "lsp": {
    "clangd": {
      "command": ["clangd"]
    },
    "rust": {
      "command": ["rust-analyzer"]
    },
    "gopls": {
      "command": ["gopls"]
    },
    "zls": {
      "command": ["zls"]
    },
    "pyright": {
      "command": ["pyright-langserver", "--stdio"]
    },
    "typescript": {
      "command": ["typescript-language-server", "--stdio"]
    },
    "bash": {
      "command": ["bash-language-server", "start"]
    },
    "lua-ls": {
      "command": ["lua-language-server"]
    },
    "yaml-ls": {
      "command": ["yaml-language-server", "--stdio"]
    },
    "dockerfile": {
      "command": ["docker-langserver", "--stdio"],
      "extensions": [".dockerfile", "Dockerfile"]
    },
    "ansible": {
      "command": ["ansible-language-server", "--stdio"],
      "extensions": [".yml", ".yaml"]
    },
    "html": {
      "command": ["vscode-html-language-server", "--stdio"],
      "extensions": [".html"]
    },
    "css": {
      "command": ["vscode-css-language-server", "--stdio"],
      "extensions": [".css"]
    },
    "json": {
      "command": ["vscode-json-language-server", "--stdio"],
      "extensions": [".json"]
    },
    "markdown": {
      "command": ["vscode-markdown-language-server", "--stdio"],
      "extensions": [".md"]
    },
    "tailwindcss": {
      "command": ["tailwindcss-language-server", "--stdio"],
      "extensions": [".css"]
    },
    "emmet": {
      "command": ["emmet-ls", "--stdio"],
      "extensions": [".html", ".css"]
    }
  },
  "providers": {
    "strata": {
      "name": "Strata Engine",
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": {
        "baseURL": "http://172.2.0.1:15000/v1",
        "apiKey": "{env:STRATA_API_KEY}"
      },
      "models": {
        "local-model": {
          "modelID": "local-model",
          "name": "local-model",
          "limit": {
            "context": 131072,
            "output": 131064
          }
        }
      }
    }
  }
}
JSONC

RUN chown -R opencode-dev:opencode-dev /home/opencode-dev

USER opencode-dev
WORKDIR /home/opencode-dev

#CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
CMD ["opencode"]
