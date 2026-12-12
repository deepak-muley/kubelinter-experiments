.DEFAULT_GOAL := help

KUBE_LINTER ?= kube-linter

.PHONY: help version checks check lint-good lint-bad lint-optional lint-ignore lint-custom sync-kustomize

help:
	@printf '%s\n' \
	  'version          print the kube-linter version' \
	  'checks           list built-in checks' \
	  'lint-good        team policy on ready manifests (must be clean)' \
	  'lint-bad         default checks on intentional failures' \
	  'lint-optional    built-in checks that are off by default' \
	  'lint-ignore      ignore annotations' \
	  'lint-custom      custom checks and CEL' \
	  'check            run every lesson' \
	  'sync-kustomize   copy examples/good/web into kustomize/web/resources'

version:
	$(KUBE_LINTER) version

checks:
	$(KUBE_LINTER) checks list

check:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh check

lint-good:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh lint-good

lint-bad:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh lint-bad

lint-optional:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh lint-optional

lint-ignore:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh lint-ignore

lint-custom:
	KUBE_LINTER=$(KUBE_LINTER) bash scripts/check.sh lint-custom

sync-kustomize:
	cp examples/good/web/*.yaml kustomize/web/resources/
