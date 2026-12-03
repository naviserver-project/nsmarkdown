# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

NAVISERVER ?= /usr/local/ns
MODNAME = nsmarkdown
MOD = nsmarkdown.so
MD4C_OBJS = vendor/md4c/md4c.o vendor/md4c/md4c-html.o vendor/md4c/entity.o
MODOBJS = nsmarkdown.o $(MD4C_OBJS)
HDRS = vendor/md4c/md4c.h vendor/md4c/md4c-html.h vendor/md4c/entity.h
TCL = markdown-procs.tcl markdown-document.adp
MODULE_DOC_FILES = README.md doc/examples.md \
    doc/images/highlighting.jpg doc/images/highcharts.jpg
NS_MODULE_VERSION = 0.1
include $(NAVISERVER)/include/Makefile.module
.DEFAULT_GOAL := all

# Keep upstream sources on baseline warnings, preserving hardening flags.
# The module wrapper retains NaviServer's strict warning settings.
$(MD4C_OBJS): CFLAGS_WARNING = -Wall $(CFLAGS_FORTIFY)
$(MD4C_OBJS): CFLAGS_COMPILER =

# Empty selects the latest stable MD4C release; accept both upstream tag styles.
MD4C_VERSION ?=
GIT ?= git
.PHONY: refresh-md4c help
refresh-md4c:
	@set -eu; \
	version='$(MD4C_VERSION)'; \
	if test -n "$$version" && ! printf '%s\n' "$$version" | LC_ALL=C grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$'; then \
	    echo 'MD4C_VERSION must be a release number such as 0.6.0' >&2; exit 1; \
	fi; \
	tags=$$($(GIT) ls-remote --tags --refs https://github.com/mity/md4c.git 'v*' 'release-*'); \
	releases=$$(printf '%s\n' "$$tags" | \
	    sed -n -e 's|.*refs/tags/v\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$$|\1 v\1|p' \
	           -e 's|.*refs/tags/release-\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$$|\1 release-\1|p' | \
	    LC_ALL=C sort -t . -k1,1n -k2,2n -k3,3n); \
	if test -z "$$version"; then \
	    selected=$$(printf '%s\n' "$$releases" | tail -n 1); \
	else \
	    selected=$$(printf '%s\n' "$$releases" | awk -v version="$$version" '$$1 == version' | tail -n 1); \
	fi; \
	if test -z "$$selected"; then echo 'No matching MD4C release found upstream' >&2; exit 1; fi; \
	version=$${selected%% *}; tag=$${selected#* }; \
	tmp=$$(mktemp -d ./md4c-refresh.XXXXXX); \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	$(GIT) -c advice.detachedHead=false clone --quiet --depth 1 --branch "$$tag" https://github.com/mity/md4c.git "$$tmp/source"; \
	commit=$$($(GIT) -C "$$tmp/source" rev-parse HEAD); \
	for f in md4c.c md4c.h md4c-html.c md4c-html.h entity.c entity.h; do \
	    test -s "$$tmp/source/src/$$f"; \
	    cp "$$tmp/source/src/$$f" "$$tmp/$$f"; \
	done; \
	test -s "$$tmp/source/LICENSE.md"; \
	cp "$$tmp/source/LICENSE.md" "$$tmp/LICENSE.md"; \
	printf '%s\n' 'Project: MD4C' 'URL: https://github.com/mity/md4c' \
	    "Release: $$tag" "Commit: $$commit" 'License: MIT (LICENSE.md)' \
	    'Files: src/{md4c.c,md4c.h,md4c-html.c,md4c-html.h,entity.c,entity.h}' \
	    'Local modifications: none' > "$$tmp/UPSTREAM"; \
	for f in md4c.c md4c.h md4c-html.c md4c-html.h entity.c entity.h LICENSE.md UPSTREAM; do \
	    if ! cmp -s "$$tmp/$$f" "vendor/md4c/$$f"; then mv "$$tmp/$$f" "vendor/md4c/$$f"; fi; \
	done; \
	echo "Refreshed MD4C $$version ($$commit) from github.com/mity/md4c"

help:
	@printf '%s\n' \
	    'nsmarkdown targets:' \
	    '  all           Build the module (default; uses bundled MD4C)' \
	    '  install       Install the module and Tcl support into NAVISERVER' \
	    '  clean         Remove build artifacts' \
	    '  test          Run Tcl rendering and HTTP tests' \
	    '  refresh-md4c  Download the latest stable MD4C release' \
	    '  help          Show this help' \
	    '' \
	    'Variables (current values):' \
	    '  NAVISERVER=$(NAVISERVER)' \
	    '  MD4C_VERSION=$(MD4C_VERSION) (empty selects latest stable release)' \
	    '  GIT=$(GIT)' \
	    '  NSD=$(NSD)' \
	    '  TESTPORT=$(TESTPORT)' \
	    '  TESTFLAGS=$(TESTFLAGS)' \
	    '' \
	    'Examples:' \
	    '  make NAVISERVER=/opt/ns' \
	    '  make refresh-md4c' \
	    '  make refresh-md4c MD4C_VERSION=0.6.0' \
	    '' \
	    'Refresh preserves upstream licenses and records the release and commit.' \
	    'Review vendor changes and rerun the tests before committing an update.'

# Derive bundled-library provenance from the record updated by refresh-md4c.
nsmarkdown.o: .md4c-info.h
.md4c-info.h: vendor/md4c/UPSTREAM
	@set -eu; \
	version=$$(sed -n -e 's/^Release: v//p' -e 's/^Release: release-//p' $<); \
	if ! printf '%s\n' "$$version" | LC_ALL=C grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$'; then \
	    echo 'Invalid MD4C release in vendor/md4c/UPSTREAM' >&2; exit 1; \
	fi; \
	printf '#define NSMARKDOWN_MD4C_VERSION "%s"\n' "$$version" > $@.tmp; \
	if test -r $@ && cmp -s $@.tmp $@; then rm -f $@.tmp; else mv $@.tmp $@; fi

.PHONY: clean-md4c-info
clean: clean-md4c-info
clean-md4c-info:
	$(RM) .md4c-info.h .md4c-info.h.tmp

NSD ?= $(NAVISERVER)/bin/nsd
TESTFLAGS ?=
TESTPORT ?= 18086
.PHONY: test
test: all
	NSMARKDOWN_TEST_PORT=$(TESTPORT) $(NSD) -c -d -t $(CURDIR)/tests/config.tcl $(CURDIR)/tests/all.tcl $(TESTFLAGS)
