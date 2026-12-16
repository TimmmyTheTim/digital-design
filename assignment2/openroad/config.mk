export PLATFORM = asap7

_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
export SDC_FILE = $(_DIR)constraint.sdc

export SKIP_CTS_REPAIR_TIMING ?= 1

export CORE_UTILIZATION ?= 50
export CORE_ASPECT_RATIO ?= 1
export CORE_MARGIN ?= 1

export PLACE_DENSITY ?= 0.60
