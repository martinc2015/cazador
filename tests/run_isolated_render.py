"""Run a Godot GPU test on a private, never activated Windows desktop.

No desktop switching, input injection, focus changes or sound. GPU renders normally;
the Godot test is responsible for logging/captures and for quitting. Uses pywin32.
Usage: python tests/run_isolated_render.py GODOT_EXE [Godot arguments...]
"""
import os
import subprocess
import sys
import time

import win32api
import win32event
import win32process
import win32service


def run(arguments):
    desktop = win32service.CreateDesktop(f"SanoTest_{os.getpid()}", 0, 0x1FF, None)
    startup = win32process.STARTUPINFO()
    startup.lpDesktop = f"SanoTest_{os.getpid()}"
    process = thread = None
    try:
        process, thread, _, _ = win32process.CreateProcess(
            arguments[0], subprocess.list2cmdline(arguments), None, None,
            False, 0, None, os.getcwd(), startup)
        start = time.monotonic()
        while win32event.WaitForSingleObject(process, 1000) == win32event.WAIT_TIMEOUT:
            if time.monotonic() - start > 240:
                win32process.TerminateProcess(process, 124)
                raise TimeoutError("Isolated render exceeded 240 seconds")
        return win32process.GetExitCodeProcess(process)
    finally:
        if thread:
            win32api.CloseHandle(thread)
        if process:
            win32api.CloseHandle(process)
        desktop.CloseDesktop()


if __name__ == "__main__":
    sys.exit(run(sys.argv[1:]))
