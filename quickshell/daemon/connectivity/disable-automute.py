#!/usr/bin/env python3
"""Disable ALSA hardware Auto-Mute Mode so Speaker and Headphones can be switched independently."""

import ctypes
import glob
import re


def _disable_card(asound: ctypes.CDLL, card_name: bytes) -> None:
    ctl = ctypes.c_void_p()
    if asound.snd_ctl_open(ctypes.byref(ctl), card_name, 0) != 0:
        return

    clist = ctypes.c_void_p()
    info = ctypes.c_void_p()
    val = ctypes.c_void_p()
    allocated_space = False

    try:
        if asound.snd_ctl_elem_list_malloc(ctypes.byref(clist)) != 0:
            return
        if asound.snd_ctl_elem_info_malloc(ctypes.byref(info)) != 0:
            return
        if asound.snd_ctl_elem_value_malloc(ctypes.byref(val)) != 0:
            return

        if asound.snd_ctl_elem_list(ctl, clist) != 0:
            return
        count = asound.snd_ctl_elem_list_get_count(clist)
        if count <= 0:
            return
        if asound.snd_ctl_elem_list_alloc_space(clist, count) != 0:
            return
        allocated_space = True
        if asound.snd_ctl_elem_list(ctl, clist) != 0:
            return

        for idx in range(count):
            name_ptr = asound.snd_ctl_elem_list_get_name(clist, idx)
            if not name_ptr or name_ptr.decode("utf-8", errors="ignore") != "Auto-Mute Mode":
                continue

            numid = asound.snd_ctl_elem_list_get_numid(clist, idx)
            asound.snd_ctl_elem_info_set_numid(info, numid)
            if asound.snd_ctl_elem_info(ctl, info) != 0:
                continue

            # SND_CTL_ELEM_TYPE_ENUMERATED == 3
            if asound.snd_ctl_elem_info_get_type(info) != 3:
                continue

            disabled_idx = None
            items = asound.snd_ctl_elem_info_get_items(info)
            for item_idx in range(items):
                asound.snd_ctl_elem_info_set_item(info, item_idx)
                if asound.snd_ctl_elem_info(ctl, info) == 0:
                    item_name = asound.snd_ctl_elem_info_get_item_name(info)
                    if item_name and item_name.decode("utf-8", errors="ignore") == "Disabled":
                        disabled_idx = item_idx
                        break

            if disabled_idx is None:
                continue

            asound.snd_ctl_elem_value_set_numid(val, numid)
            if asound.snd_ctl_elem_read(ctl, val) != 0:
                continue

            if asound.snd_ctl_elem_value_get_enumerated(val, 0) != disabled_idx:
                asound.snd_ctl_elem_value_set_enumerated(val, 0, disabled_idx)
                asound.snd_ctl_elem_write(ctl, val)
    finally:
        if val:
            asound.snd_ctl_elem_value_free(val)
        if info:
            asound.snd_ctl_elem_info_free(info)
        if clist:
            if allocated_space:
                asound.snd_ctl_elem_list_free_space(clist)
            asound.snd_ctl_elem_list_free(clist)
        asound.snd_ctl_close(ctl)


def main() -> None:
    try:
        asound = ctypes.CDLL("libasound.so.2")
    except OSError:
        return

    asound.snd_ctl_elem_list_get_name.restype = ctypes.c_char_p
    asound.snd_ctl_elem_info_get_item_name.restype = ctypes.c_char_p

    for dev in sorted(glob.glob("/dev/snd/controlC*")):
        match = re.search(r"controlC(\d+)$", dev)
        if match:
            _disable_card(asound, f"hw:{match.group(1)}".encode("ascii"))


if __name__ == "__main__":
    main()
