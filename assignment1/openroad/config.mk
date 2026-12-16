export PLATFORM = asap7

_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
export SDC_FILE = $(_DIR)constraint.sdc

export SKIP_CTS_REPAIR_TIMING ?= 1

export DIE_AREA    ?= 0 0 8.0 8.0
export CORE_AREA   ?= 0.5 0.5 7.5 7.5
export PLACE_DENSITY ?= 0.45
