SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.ONESHELL:

DESIGN ?=
RTL    ?= $(if $(wildcard rtl_answer),answer,rtl)
TB     ?= basic
TOP_TB ?= tb_$(TB)_$(DESIGN)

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

_THIS := $(abspath $(lastword $(MAKEFILE_LIST)))
_COMMON_DIR := $(dir $(_THIS))
_DIGITAL_DESIGN := $(abspath $(_COMMON_DIR)/../../digital-design)

DESIGN_CONFIG ?= $(_COMMON_DIR)/openroad/config.mk

RTL_DIR := $(if $(filter rtl rtl_%,$(RTL)),$(RTL),rtl_$(RTL))
FLIST := designs/$(DESIGN).f

_DESIGN_FILES_RAW := $(shell awk '{sub(/\#.*/, ""); gsub(/^[ \t]+|[ \t]+$$/, ""); if (length) print $$0}' "$(FLIST)" 2>/dev/null)
_DESIGN_FILES := $(patsubst rtl/%,$(RTL_DIR)/%,$(_DESIGN_FILES_RAW))
VERILOG_FILES := $(foreach f,$(_DESIGN_FILES),$(MATERIAL_DIR)/$(f))

_SIM_SOURCES := $(foreach f,$(_DESIGN_FILES),"$(MATERIAL_DIR)/$(f)") "$(MATERIAL_DIR)/tb/$(TOP_TB).sv"

ifneq ($(wildcard $(CURDIR)/basic_run.mk),)
include $(CURDIR)/basic_run.mk
include $(CURDIR)/basic_docker.mk
else
include $(_DIGITAL_DESIGN)/material/basic_run.mk
include $(_DIGITAL_DESIGN)/basic_docker.mk
endif
