SHELL := /bin/bash


BIN := bin/wsdash
PKG := ./...

# Same version gitdash and dbx use; run with `go run`, no global binary.
GOLANGCI_LINT_VERSION := v2.15.0

# Pinned here too: the scan reaches the vulnerability database, so it is its own
# command and its own CI job, never mixed into the format/lint signal.
GOVULNCHECK_VERSION := v1.10.0
MUTATE_BASE ?= main

# Coverage: the deduplicated `go test -coverprofile` output plus main()'s subprocess profile.
COVER_PROFILE ?= coverage.out
COVER_MAIN ?= .covmain/main.txt

.PHONY: build install test lint fmt-check vuln check run coverage coverage-check mutate-all mutate-all-diff mutate-dry clean

# Toolchain: every Go invocation below runs through the project one, resolved by
# "mise which go", which honours this directory's .mise.toml even when mise's shims
# are not first in PATH (this machine puts the static installs/ dirs in front of
# them). GOROOT is cleared because a stale one can disagree with the binary.
# Override with: make GO=/path/to/go
GO_BIN ?= $(shell mise which go 2>/dev/null || command -v go)
GO     ?= env -u GOROOT $(GO_BIN)

build:
	@mkdir -p bin
	$(GO) build -o $(BIN) ./cmd/wsdash

install: build
	@mkdir -p $(HOME)/.local/bin
	install -m 0755 $(BIN) $(HOME)/.local/bin/wsdash

fmt-check:
	@scripts/fmt-check.sh

vuln:
	$(GO) run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...

# golangci-lint only: formatting is its own command (fmt-check), so a linter or
# toolchain break cannot hide it. Version pinned, always via go run.
lint:
	$(GO) run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run

test:
	$(GO) test -race -count=1 $(PKG)

check: fmt-check build lint vuln test

# .covmain is deleted, not reused: a previous build's counters point at ranges
# today's code no longer has.
coverage:
	@$(GO) test -count=1 -coverpkg ./... -coverprofile=$(COVER_PROFILE) ./... > /dev/null
	@rm -rf .covmain
	@mkdir -p .covmain
	@$(GO) build -cover -o .covmain/wsdash ./cmd/wsdash
	@cfg="$$(mktemp -d)"; mkdir -p "$$cfg/wsdash"; \
		printf 'default_backend = "fake"\n' > "$$cfg/wsdash/config.toml"; \
		XDG_CONFIG_HOME="$$cfg" GOCOVERDIR="$$PWD/.covmain" \
			./.covmain/wsdash --list --no-scan >/dev/null 2>&1 || true; \
		rm -rf "$$cfg"
	@$(GO) tool covdata textfmt -i=.covmain -o=$(COVER_MAIN)
	@echo "profiles: $(COVER_PROFILE) $(COVER_MAIN)"

coverage-check: coverage
	@extra=""; [ -f "$(COVER_MAIN)" ] && extra="-a $$PWD/$(COVER_MAIN)"; \
		scripts/diff-coverage.sh "$(COVER_PROFILE)" "$(MUTATE_BASE)" $$extra

run:
	$(GO) run ./cmd/wsdash

mutate-all:
	@scripts/mutate.sh --run

mutate-all-diff:
	@scripts/mutate.sh --diff

mutate-dry:
	@scripts/mutate.sh --diff --dry

clean:
	rm -rf bin
