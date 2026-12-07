export
REPO_DIR := $(shell CDPATH='' cd -- "$$(dirname -- "$(lastword $(MAKEFILE_LIST))")" && pwd)
RESULTS_DIR := $(REPO_DIR)/results
TOML_FILE := $(REPO_DIR)/packages.toml
ENV_FILE := $(RESULTS_DIR)/env_settings
# Make splits target and prerequisite names on unescaped spaces.
empty :=
space := $(empty) $(empty)
ENV_FILE_TARGET := $(subst $(space),\ ,$(ENV_FILE))
NIX_CMD := nix
WITH_ENV = /usr/bin/env bash -c '. "$$REPO_DIR/scripts/load_env_settings.sh"; exec "$$@"' bash
RECURSIVE_MAKE_FLAGS := --no-print-directory -j1
LOCKED_MAKE = /usr/bin/env bash "$(REPO_DIR)/scripts/with_lock.sh" $(MAKE) $(RECURSIVE_MAKE_FLAGS)
CHECK_FLAKE_ENV := HOSTNAME_ENV=check-host DEV_ENV=y
CHECK_NIX_SHELL = $(NIX_CMD) shell --file "$(REPO_DIR)/nix/check-packages.nix"
TAPLO_FMT = $(CHECK_NIX_SHELL) taplo --command taplo fmt --config "$(REPO_DIR)/taplo.toml" "$(TOML_FILE)"

.PHONY: all
all: upgrade

.PHONY: help
help:
	@awk -F ':[^#]*## ' '/^[a-zA-Z0-9_-]+:.*## / { printf "make %-24s %s\n", $$1, $$2 }' "$(REPO_DIR)/Makefile"

.PHONY: create_env_file
create_env_file: $(ENV_FILE_TARGET)

$(ENV_FILE_TARGET):
	@/usr/bin/env bash "$(REPO_DIR)/scripts/setup_env.sh"

.PHONY: setup_env
setup_env: create_env_file
	@/usr/bin/env bash "$(REPO_DIR)/scripts/load_env_settings.sh"

.PHONY: update_repository
update_repository:
	@git -C "$(REPO_DIR)" pull --ff-only

.PHONY: update-cache-flake-lock
update-cache-flake-lock: ## Update nvfetcher sources and flake.lock for the cache builder
	@/usr/bin/env bash "$(REPO_DIR)/scripts/update_cache_flake_lock.sh"

.PHONY: install_essential_packages
install_essential_packages:
	@/usr/bin/env bash "$(REPO_DIR)/scripts/install_essential_packages.sh"

.PHONY: upgrade-nix
upgrade-nix: ## Upgrade the Ubuntu Nix installation
	@/usr/bin/env bash "$(REPO_DIR)/scripts/upgrade_nix.sh"

.PHONY: install_packages
install_packages: create_env_file
	@$(WITH_ENV) /usr/bin/env bash "$(REPO_DIR)/scripts/apply.sh"

.PHONY: _install_packages
_install_packages:
	@/usr/bin/env bash "$(REPO_DIR)/scripts/apply.sh"

.PHONY: install_git_hooks
install_git_hooks:
	@/usr/bin/env bash "$(REPO_DIR)/scripts/install_git_hooks.sh"

.PHONY: apply
apply: ## Apply current config with existing flake.lock
	+@$(LOCKED_MAKE) _apply

.PHONY: update
update: ## Pull repo without applying
	+@$(LOCKED_MAKE) update_repository

.PHONY: upgrade
upgrade: ## Update and then apply configuration
	+@$(LOCKED_MAKE) _upgrade

.PHONY: _upgrade
_upgrade: update_repository
	@$(MAKE) $(RECURSIVE_MAKE_FLAGS) _upgrade_after_pull

.PHONY: _apply _upgrade_after_pull
_upgrade_after_pull: upgrade_steps = upgrade-nix
_apply _upgrade_after_pull: create_env_file
	@$(WITH_ENV) $(MAKE) $(RECURSIVE_MAKE_FLAGS) $(upgrade_steps) install_essential_packages _install_packages install_git_hooks

.PHONY: reset-env
reset-env: ## Remove saved host, development, and GUI choices
	rm -f "$(ENV_FILE)"

.PHONY: check
check: check-format check-catalog check-shell check-workflow check-flake ## Run local checks similar to CI

.PHONY: check-format
check-format: ## Check packages.toml formatting
	@$(TAPLO_FMT) --check

.PHONY: check-catalog
check-catalog: ## Validate the package catalog
	@$(NIX_CMD) eval --raw --file "$(REPO_DIR)/nix/check-package-catalog.nix"

.PHONY: check-shell
check-shell: ## Run ShellCheck on all shell scripts
	@$(CHECK_NIX_SHELL) ripgrep shellcheck --command bash "$(REPO_DIR)/scripts/check_shell.sh" "$(REPO_DIR)"

.PHONY: check-workflow
check-workflow: ## Validate GitHub Actions workflows
	@$(CHECK_NIX_SHELL) actionlint --command actionlint "$(REPO_DIR)/.github/workflows/ci.yaml"

.PHONY: check-flake
check-flake: ## Evaluate the current OS configuration
	@$(CHECK_FLAKE_ENV) /usr/bin/env bash "$(REPO_DIR)/scripts/check_flake.sh"

.PHONY: check-nixos
check-nixos: ## Evaluate the NixOS configuration
	@$(CHECK_FLAKE_ENV) GUI_ENV=y CHECK_DISTRO=NixOS NIX_PLATFORM_OVERRIDE=x86_64-linux /usr/bin/env bash "$(REPO_DIR)/scripts/check_flake.sh"

.PHONY: build-cache-targets
build-cache-targets: ## Build the NixOS cache-warming profile
	@/usr/bin/env bash "$(REPO_DIR)/scripts/build_cache_targets.sh"

.PHONY: lint
lint: ## Format packages.toml with taplo
	@RUST_LOG=warn $(TAPLO_FMT)
