#!/bin/sh

#
# Configure the worker-side USB gadget ethernet interface used by Cluster HAT.
#
# What this script does:
# 1. Read the Pi's CPU serial number from /proc/cpuinfo.
# 2. Derive a stable, reproducible MAC suffix from the last 10 hex digits.
# 3. Build two locally administered MAC addresses:
#    - dev_mac: the MAC address presented by the worker gadget itself
#    - host_mac: the MAC address expected on the controller side of the link
# 4. Reload g_ether with those explicit MAC addresses so each worker gets a
#    unique identity even when all workers boot from the same image.
#
# Why this exists:
# Cluster HAT workers are USB gadget ethernet devices. If every worker image
# presents the same default MAC address, the controller cannot reliably map a
# physical port (p1..p4) to a specific worker. Deriving the MAC from the Pi's
# hardware serial gives each board a stable per-device identity without needing
# per-worker images or manual provisioning.
#
# Notes:
# - The 02: prefix marks the gadget-side address as locally administered and
#   unicast.
# - The 12: prefix gives the paired host-side address a different stable value
#   derived from the same suffix.
# - g_ether is unloaded first so this script can reapply the correct MACs if
#   the module was already present.

serial="$(sed -n 's/^Serial[[:space:]]*:[[:space:]]*//p' /proc/cpuinfo | tail -n1)"
len="${#serial}"
tail10="$(printf '%s' "$serial" | cut -c $((len-9))-$len)"
suffix="$(printf '%s' "$tail10" | sed 's/../&:/g; s/:$//')"

# MAC presented by the worker USB gadget interface.
dev_mac="02:${suffix}"
# MAC expected for the host-facing end of the gadget link.
host_mac="12:${suffix}"

# Reload the gadget ethernet driver with deterministic MAC addresses.
modprobe -r g_ether 2>/dev/null || true
modprobe dwc2
modprobe g_ether dev_addr="${dev_mac}" host_addr="${host_mac}"
