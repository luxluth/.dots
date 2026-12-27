#!/usr/bin/env python3
"""Reports who has a camera open and whether gpu-screen-recorder runs.

Sleeps on inotify: opening or closing a camera, and starting or stopping the
recorder, all touch a watched file. /proc is only scanned after such an event.
"""
import ctypes
import glob
import json
import os
import select
import shutil
import struct
import time

IN_ATTRIB, IN_CLOSE, IN_OPEN = 0x4, 0x18, 0x20
IN_CREATE, IN_DELETE = 0x100, 0x200

RECORDER = "gpu-screen-recorder"
# They open the camera on behalf of apps, which Privacy.qml reads from PipeWire
BROKERS = {"pipewire", "wireplumber"}

libc = ctypes.CDLL(None, use_errno=True)


def cameras():
    # Virtual cameras (v4l2loopback) are not a lens
    return [
        d
        for d in glob.glob("/dev/video*")
        if "/devices/virtual/" not in os.path.realpath(f"/sys/class/video4linux/{d[5:]}")
    ]


def watch(fd):
    # Adding the same file again is harmless, so this also picks up new devices,
    # permissions granted late by udev, and a recorder replaced by an update
    libc.inotify_add_watch(fd, b"/dev", IN_CREATE | IN_DELETE | IN_ATTRIB)
    for path in [*cameras(), shutil.which(RECORDER)]:
        if path:
            libc.inotify_add_watch(fd, os.fsencode(path), IN_OPEN | IN_CLOSE)


def scan():
    devices = set(cameras())
    users, recording = set(), False
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                argv0 = os.path.basename(f.read().split(b"\0")[0]).decode(errors="replace")
            recording = recording or argv0 == RECORDER
            for entry in os.scandir(f"/proc/{pid}/fd"):
                try:
                    used = os.readlink(entry.path) in devices
                except OSError:
                    continue
                if used:
                    with open(f"/proc/{pid}/comm") as f:
                        name = f.read().strip()
                    if name not in BROKERS:
                        users.add(name)
                    break
        except OSError:
            continue  # Gone, or owned by another user
    return {"camera": sorted(users), "recorder": recording}


def main():
    parent = os.getppid()
    fd = libc.inotify_init1(os.O_NONBLOCK | os.O_CLOEXEC)
    watch(fd)
    last = None
    dirty = True
    while os.getppid() == parent:
        if dirty:
            state = scan()
            if state != last:
                print(json.dumps(state), flush=True)
                last = state
        dirty = False
        if select.select([fd], [], [], 60)[0]:
            time.sleep(0.2)  # Let a burst of events settle
            try:
                data = os.read(fd, 65536)
            except BlockingIOError:
                continue
            offset = 0
            while offset < len(data):
                _, mask, _, length = struct.unpack_from("iIII", data, offset)
                offset += 16 + length
                dirty = dirty or bool(mask & (IN_OPEN | IN_CLOSE))
        watch(fd)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
