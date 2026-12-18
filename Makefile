.PHONY:  setup-venv setup-test test unit-test modinput-test clean-build build package run help \
	docs setup-docs docs-fetch docs-sync docs-build docs-clean docs-refresh

APP_NAME := $$(cat globalConfig.json | jq -r '.meta.name')
APP_VERSION := $$(cat package/app.manifest | jq -r '.info.id.version')

PYTHON_PATH := $(shell which python3.9 || pyenv which python3.9 2>/dev/null || which python3)
VENV_COMMAND := $(PYTHON_PATH) -m venv

VENV := .venv
UCC_GEN := $(VENV)/bin/ucc-gen

OUTPUT_PATH := output
OUTPUT_BUILD_PATH := $(OUTPUT_PATH)/$(APP_NAME)

SPLUNK_HOST ?= localhost
SPLUNK_HEC_TOKEN ?= 00000000-0000-0000-0000-000000000000
SPLUNK_USER ?= admin
SPLUNK_PASSWORD ?= Chang3d!

MODINPUT_TEST_PREPARE ?= true
RUN_PREPARE ?= true

define PRINT_HELP_PYSCRIPT
import re, sys

for line in sys.stdin:
	match = re.match(r'^([a-zA-Z_-]+):.*?## (.*)$$', line)
	if match:
		target, help = match.groups()
		print("%-20s %s" % (target, help))
endef
export PRINT_HELP_PYSCRIPT

help:
	@cat $(MAKEFILE_LIST) | python3 -c "$$PRINT_HELP_PYSCRIPT"


# ──# ── Documentation ────────────────

DOCS_TOOLS_REPO ?= git@github.com:splunk-platform-apps/.github.git
DOCS_TOOLS_REF ?= main
DOCS_TOOLS_DIR := .docs_site/tooling
DOCS_TOOL := $(DOCS_TOOLS_DIR)/documentation/app-docs.sh

DOCS_CONTENT ?= docs
DOCS_LOCAL_DIR ?= website
DOCS_HOST ?= localhost
DOCS_PORT ?= 3000
NPM ?= npm
export DOCS_CONTENT DOCS_LOCAL_DIR DOCS_HOST DOCS_PORT NPM

docs-fetch: ## Fetch or refresh the shared docs template
	@if [ -d "$(DOCS_TOOLS_DIR)/.git" ]; then \
		git -C "$(DOCS_TOOLS_DIR)" pull --ff-only origin "refs/heads/$(DOCS_TOOLS_REF)"; \
	else \
		git clone --depth 1 --sparse --branch "$(DOCS_TOOLS_REF)" -- "$(DOCS_TOOLS_REPO)" "$(DOCS_TOOLS_DIR)"; \
	fi
	@if [ ! -f "$(DOCS_TOOL)" ]; then \
		git -C "$(DOCS_TOOLS_DIR)" sparse-checkout set -- documentation; \
	fi
	bash "$(DOCS_TOOL)" fetch "$(CURDIR)"

docs-refresh: docs-fetch ## Refresh the shared docs tooling without building

docs-sync: docs-fetch ## Assemble the docs site from the template and app files
	bash "$(DOCS_TOOL)" sync "$(CURDIR)"

setup-docs: docs-sync ## Assemble the docs site and install its dependencies
	bash "$(DOCS_TOOL)" setup "$(CURDIR)"

docs-build: setup-docs ## Build the static docs site
	bash "$(DOCS_TOOL)" build "$(CURDIR)"

docs: docs-build ## Build and serve the docs site locally
	bash "$(DOCS_TOOL)" serve "$(CURDIR)"

docs-clean: ## Remove generated docs files and installed dependencies
	@if [ -f "$(DOCS_TOOL)" ]; then \
		bash "$(DOCS_TOOL)" clean "$(CURDIR)"; \
	fi


# ── Build ──────────────────────────

setup-venv: ## Create Python virtual environment
	$(VENV_COMMAND) $(VENV)
	. $(VENV)/bin/activate && pip install --upgrade splunk-add-on-ucc-framework

build: setup-venv ## Build with UCC
	$(UCC_GEN) build --ta-version=$(APP_VERSION);

package: build ## Build and package with UCC
	mkdir -p dist
	$(UCC_GEN) package --path $(OUTPUT_BUILD_PATH) -o dist


# ── Clean ──────────────────────────

clean-build: ## Remove build artifacts
	rm -rf $(OUTPUT_BUILD_PATH)


# ── Docker Development ─────────────────────────

run: ## Run add-on in docker container
	$(RUN_PREPARE)
	@if [ -f "docker-compose.yml" ]; then \
		( \
			export SPLUNK_APP_ID=$(APP_NAME); \
			export SPLUNK_APP_PACKAGE=$(OUTPUT_BUILD_PATH); \
			export SPLUNK_HEC_TOKEN=$(SPLUNK_HEC_TOKEN); \
			export SPLUNK_USER=$(SPLUNK_USER); \
			export SPLUNK_PASSWORD=$(SPLUNK_PASSWORD); \
			docker compose up -d; \
			echo "Waiting for Splunk to be ready..."; \
			until docker compose logs splunk 2>&1 | grep -q "Ansible playbook complete"; do sleep 1; printf "."; done; \
			echo " SPLUNK READY"; \
		); \
	else \
		echo "Skipping: docker-compose.yml file not found"; \
	fi


## ── Tests ─────────────────────────

setup-test: ## Create the test environment and install dependencies
	$(VENV_COMMAND) $(VENV)
	@if [ -f tests/test-requirements.txt ]; then \
		"$(VENV)/bin/python" -m pip install -r tests/test-requirements.txt; \
	fi

test: unit-test ## Run default test suite (unit tests)

unit-test: $(if $(wildcard tests/unit/.),setup-test) ## Run unit tests
	@if [ -d "tests/unit" ]; then \
		( . $(VENV)/bin/activate; pytest -v tests/unit ); \
	else \
		echo "Skipping: tests/unit directory not found"; \
	fi

modinput-test: $(if $(wildcard tests/modinput_functional/.),setup-test) ## Run modinput functional tests
	$(if $(wildcard tests/modinput_functional/.),$(MODINPUT_TEST_PREPARE))
	@if [ -d "tests/modinput_functional" ]; then \
		( . $(VENV)/bin/activate; \
		pytest -vvv -n 1 \
			--splunk-type=external \
			--splunk-hec-token="$(SPLUNK_HEC_TOKEN)" \
			--splunk-user="$(SPLUNK_USER)" \
			--splunk-password="$(SPLUNK_PASSWORD)" \
			--password="$(SPLUNK_PASSWORD)" \
			--splunk-web-scheme=https \
			--splunk-host="$(SPLUNK_HOST)" \
			tests/modinput_functional ); \
	else \
		echo "Skipping: tests/modinput_functional directory not found"; \
	fi
