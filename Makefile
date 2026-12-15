.PHONY: help image need-image test lint docs
.DEFAULT_GOAL := help
IMAGE ?= localhost/trapkit-tools:dev
PODMAN ?= podman

# The rule for every target: anything that is not completely trivial runs in the tools container
# (Lua, $(run)), with no network and only the mounts it needs (read-only where it only reads). The
# host does only what the container cannot: git, where your identity, credentials or the network
# are needed. Kit builds nothing: the projects copy lib/ in (see README.md).

# With an init process in the container Ctrl+C can stop a run: the tool would otherwise be process 1,
# which the kernel does not let a signal kill. Asked once per make run, the first time it is needed.
init = $(eval init := $(shell $(PODMAN) run --rm --init --pull=never --network=none $(IMAGE) -e '' >/dev/null 2>&1 && echo --init))$(init)
run = $(PODMAN) run --rm $(init) --pull=never --network=none --userns=keep-id --security-opt label=disable
ro = --mount "type=bind,source=$$(pwd),target=/work,ro"
rw = --mount "type=bind,source=$$(pwd),target=/work,rw"

help:
	@printf '%s\n' \
	  'make image     Build the rootless Podman tools image (done for you the first time; again after Containerfile changes)' \
	  'make test      Run the Lua tests' \
	  'make lint      Run luacheck over lib/ (debug code stripped, as it ships), tools/ and tests/' \
	  'make docs      Reformat the Markdown files (80 columns, links at the bottom)'

image:
	$(PODMAN) build -t $(IMAGE) .

# Builds the image the first time a target needs it.
need-image:
	@$(PODMAN) image exists $(IMAGE) || $(MAKE) --no-print-directory image IMAGE=$(IMAGE)

# Quiet on success, loud on failure.
test: need-image
	@out=$$($(run) $(ro) $(IMAGE) tests/test.lua 2>&1) || { printf '%s\n' "$$out" >&2; exit 1; }

lint: need-image
	@$(run) $(ro) $(IMAGE) tools/lint.lua

# The only target that writes the tree, so the only one with a read-write mount.
docs: need-image
	@$(run) $(rw) $(IMAGE) tools/mdfmt.lua $(wildcard *.md docs/*.md)
