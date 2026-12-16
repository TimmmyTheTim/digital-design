SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.ONESHELL:

# Per-assignment settings. Resolves to assignments/a<N>/assignment.mk for the
# staff flow and to ./assignment.mk in a prepared template, so both read the
# same file and cannot drift.
-include assignment.mk

DESIGN ?=
RTL    ?= $(if $(wildcard rtl_answer),answer,rtl)
TB     ?= basic
TOP_TB ?= tb_$(TB)_$(DESIGN)
VERILATOR_EXTRA_FLAGS ?= -Wno-UNOPTFLAT

# CONT_REPO/CONT_MATERIAL are the container mount/-w targets used by the docker
# targets in basic_docker.mk. MATERIAL_DIR is where the build sources live and is
# resolved from the directory make runs in, so sims work both standalone (this
# dir mounted at /repo) and from the staff monorepo (cd assignments/aN).
HOST_PARENT   := $(notdir $(patsubst %/,%,$(dir $(CURDIR))))
MONOREPO_ROOT := $(abspath $(CURDIR)/../..)
ifeq ($(HOST_PARENT),student_templates)
HOST_REPO     ?= $(CURDIR)
else ifneq ($(wildcard $(MONOREPO_ROOT)/assignments/common/Makefile),)
HOST_REPO     ?= $(MONOREPO_ROOT)
else
HOST_REPO     ?= $(CURDIR)
endif
HOST_MATERIAL ?= $(CURDIR)
CONT_REPO     ?= /repo
_CONT_MATERIAL_REL := $(shell realpath --relative-to="$(HOST_REPO)" "$(HOST_MATERIAL)" 2>/dev/null || echo .)
CONT_MATERIAL := $(if $(filter .,$(_CONT_MATERIAL_REL)),$(CONT_REPO),$(CONT_REPO)/$(_CONT_MATERIAL_REL))
MATERIAL_DIR  := $(CURDIR)
# Staff assignment entry points use the same container as the staff monorepo
# root and digital-design.
CONTAINER     ?= orfs-$(USR)

_THIS := $(abspath $(lastword $(MAKEFILE_LIST)))
_COMMON_DIR := $(dir $(_THIS))
_DIGITAL_DESIGN := $(abspath $(_COMMON_DIR)/../../digital-design)

# In the staff monorepo, resolve assignment RTL by ownership: every module lives
# in exactly one assignments/a*/rtl_answer directory.  The Makefile is copied to
# student templates by `make prepare`; there is no assignments/common directory
# there, so prepared student builds resolve exclusively from their local rtl/.
_STAFF_ASSIGNMENTS_DIR := $(abspath $(_COMMON_DIR)/..)
ifneq ($(wildcard $(_STAFF_ASSIGNMENTS_DIR)/common/Makefile),)
STAFF_RTL_ANSWER_DIRS := $(sort $(wildcard $(_STAFF_ASSIGNMENTS_DIR)/a*/rtl_answer))
_STAFF_RTL_ANSWER_FILES := $(foreach d,$(STAFF_RTL_ANSWER_DIRS),$(wildcard $(d)/*.sv $(d)/*.svh))
_duplicate_words = $(strip $(foreach w,$(sort $(1)),$(if $(word 2,$(filter $(w),$(1))),$(w))))
_DUPLICATE_RTL_ANSWERS := $(call _duplicate_words,$(notdir $(_STAFF_RTL_ANSWER_FILES)))
ifneq ($(strip $(_DUPLICATE_RTL_ANSWERS)),)
$(error RTL answer files must have one owner; duplicate basenames: $(_DUPLICATE_RTL_ANSWERS))
endif
_DEFAULT_RTL_SEARCH_DIRS = $(RTL_DIR) $(STAFF_RTL_ANSWER_DIRS) $(EXTRA_RTL_SEARCH_DIRS)
else
_DEFAULT_RTL_SEARCH_DIRS = $(RTL_DIR)
endif

DESIGN_CONFIG ?= $(_COMMON_DIR)/openroad/config.mk

RTL_DIR := $(if $(filter rtl rtl_%,$(RTL)),$(RTL),rtl_$(RTL))
DESIGN_FLISTS := $(wildcard designs/$(DESIGN).f designs/*/$(DESIGN).f)
ifneq ($(word 2,$(DESIGN_FLISTS)),)
$(error DESIGN='$(DESIGN)' is ambiguous; found: $(DESIGN_FLISTS))
endif
FLIST := $(firstword $(DESIGN_FLISTS))

ifneq ($(filter compile sim gds,$(MAKECMDGOALS)),)
ifeq ($(strip $(DESIGN)),)
$(error DESIGN is required; for example: make gds DESIGN=dense_qrelu RTL=answer)
endif
ifeq ($(strip $(FLIST)),)
$(error No file list found for DESIGN='$(DESIGN)' under designs/)
endif
endif

# The `\#` is escaped so the awk program survives GNU Make 3.81 (the 2006 build
# macOS still ships), which treats an unescaped `#` in a function call as the
# start of a comment and silently truncates the recipe.
# Targets such as `run` are parsed by an outer make with no DESIGN/FLIST.  Do
# not invoke awk with an empty filename in that case: awk treats it as stdin
# and waits forever when make was launched from an interactive terminal.
_DESIGN_FILES_RAW := $(if $(FLIST),$(shell awk '{sub(/\#.*/, ""); gsub(/^[ \t]+|[ \t]+$$/, ""); if (length) print $$0}' "$(FLIST)" 2>/dev/null))
RTL_SEARCH_DIRS ?= $(_DEFAULT_RTL_SEARCH_DIRS)
_resolve_rtl_file = $(firstword $(foreach d,$(RTL_SEARCH_DIRS),$(wildcard $(d)/$(notdir $(1)))))
_DESIGN_FILES := $(foreach f,$(_DESIGN_FILES_RAW),$(or $(call _resolve_rtl_file,$(f)),$(patsubst rtl/%,$(RTL_DIR)/%,$(f))))
_SYNTH_FILES := $(foreach f,$(_DESIGN_FILES),$(if $(or $(filter tb/%,$(f)),$(findstring /tb/,$(f))),,$(f)))
_material_path = $(if $(filter /%,$(1)),$(1),$(MATERIAL_DIR)/$(1))
VERILOG_FILES := $(foreach f,$(_SYNTH_FILES),$(call _material_path,$(f)))

_SIM_SOURCES := $(foreach f,$(_DESIGN_FILES),"$(call _material_path,$(f))") "$(MATERIAL_DIR)/tb/$(TOP_TB).sv"

ifneq ($(wildcard $(CURDIR)/basic_run.mk),)
include $(CURDIR)/basic_run.mk
include $(CURDIR)/basic_docker.mk
else
include $(_DIGITAL_DESIGN)/material/basic_run.mk
include $(_DIGITAL_DESIGN)/basic_docker.mk
endif
