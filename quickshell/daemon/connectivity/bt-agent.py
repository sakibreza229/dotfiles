#!/usr/bin/env python3
import json
import os
import shutil
import sys
from gi.repository import Gio, GLib

AGENT_PATH = "/org/quickshell/BluetoothAgent"
OBEX_AGENT_PATH = "/org/quickshell/ObexAgent"

AGENT_XML = """
<node>
  <interface name="org.bluez.Agent1">
    <method name="Release"/>
    <method name="RequestPinCode">
      <arg type="o" name="device" direction="in"/>
      <arg type="s" name="pincode" direction="out"/>
    </method>
    <method name="DisplayPinCode">
      <arg type="o" name="device" direction="in"/>
      <arg type="s" name="pincode" direction="in"/>
    </method>
    <method name="RequestPasskey">
      <arg type="o" name="device" direction="in"/>
      <arg type="u" name="passkey" direction="out"/>
    </method>
    <method name="DisplayPasskey">
      <arg type="o" name="device" direction="in"/>
      <arg type="u" name="passkey" direction="in"/>
      <arg type="q" name="entered" direction="in"/>
    </method>
    <method name="RequestConfirmation">
      <arg type="o" name="device" direction="in"/>
      <arg type="u" name="passkey" direction="in"/>
    </method>
    <method name="RequestAuthorization">
      <arg type="o" name="device" direction="in"/>
    </method>
    <method name="AuthorizeService">
      <arg type="o" name="device" direction="in"/>
      <arg type="s" name="uuid" direction="in"/>
    </method>
    <method name="Cancel"/>
  </interface>
</node>
"""

OBEX_AGENT_XML = """
<node>
  <interface name="org.bluez.obex.Agent1">
    <method name="Release"/>
    <method name="AuthorizePush">
      <arg type="o" name="transfer" direction="in"/>
      <arg type="s" name="path" direction="out"/>
    </method>
    <method name="Cancel"/>
  </interface>
</node>
"""


def emit(line: str) -> None:
    print(line, flush=True)


def clean_err(exc: Exception) -> str:
    msg = str(exc)
    if "GDBus.Error:" in msg:
        msg = msg.split("GDBus.Error:", 1)[1].strip()
    if ":" in msg and (msg.startswith("org.bluez.") or msg.startswith("org.freedesktop.")):
        err_name, rest = msg.split(":", 1)
        short = err_name.split(".")[-1]
        rest = rest.strip()
        return f"{short}: {rest}" if rest else short
    return msg.replace("|", " ").replace("\n", " ").strip()


def format_size(num_bytes: int) -> str:
    if num_bytes <= 0:
        return "0 B"
    units = ["B", "KB", "MB", "GB"]
    val = float(num_bytes)
    for unit in units:
        if val < 1024.0 or unit == units[-1]:
            return f"{int(val)} {unit}" if unit == "B" else f"{val:.1f} {unit}"
        val /= 1024.0
    return f"{num_bytes} B"


def sanitize_filename(filename: str) -> str:
    safe_name = os.path.basename(filename).replace("/", "_").replace("\x00", "").strip()
    if not safe_name or safe_name in (".", ".."):
        return "bluetooth_file"
    return safe_name


def unique_download_path(filename: str) -> tuple[str, str]:
    downloads_dir = os.path.join(os.path.expanduser("~"), "Downloads")
    os.makedirs(downloads_dir, exist_ok=True)
    safe_name = sanitize_filename(filename)
    stem, ext = os.path.splitext(safe_name)
    candidate = os.path.join(downloads_dir, safe_name)
    idx = 1
    while os.path.exists(candidate):
        candidate = os.path.join(downloads_dir, f"{stem}_{idx}{ext}")
        idx += 1
    return candidate, os.path.basename(candidate)


def staging_part_path(filename: str) -> str:
    cache_dir = os.path.join(os.path.expanduser("~"), ".cache", "obexd")
    os.makedirs(cache_dir, exist_ok=True)
    safe_name = sanitize_filename(filename)
    candidate = os.path.join(cache_dir, f"recv_{os.getpid()}_{safe_name}.part")
    idx = 1
    while os.path.exists(candidate):
        candidate = os.path.join(cache_dir, f"recv_{os.getpid()}_{idx}_{safe_name}.part")
        idx += 1
    return candidate


class BluetoothAgent:
    def __init__(self, loop: GLib.MainLoop) -> None:
        self.loop = loop
        self.bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        self.node_info = Gio.DBusNodeInfo.new_for_xml(AGENT_XML)
        self.reg_id = self.bus.register_object(
            AGENT_PATH,
            self.node_info.interfaces[0],
            self._on_method_call,
            None,
            None,
        )
        self.pending_invocation = None
        self.pending_kind = ""

        self.obex_bus = None
        self.obex_online = False
        self.obex_pending_invocation = None
        self.obex_pending_transfer = ""
        self.obex_pending_filename = ""
        self.obex_pending_size = 0
        self._obex_subs = {}

        self._stdin_buf = ""

        GLib.io_add_watch(
            sys.stdin.fileno(),
            GLib.IOCondition.IN | GLib.IOCondition.HUP | GLib.IOCondition.ERR,
            self._on_stdin,
        )

        self.watch_id = Gio.bus_watch_name_on_connection(
            self.bus,
            "org.bluez",
            Gio.BusNameWatcherFlags.NONE,
            self._on_bluez_appeared,
            self._on_bluez_vanished,
        )

        try:
            self.obex_bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
            self.obex_node_info = Gio.DBusNodeInfo.new_for_xml(OBEX_AGENT_XML)
            self.obex_reg_id = self.obex_bus.register_object(
                OBEX_AGENT_PATH,
                self.obex_node_info.interfaces[0],
                self._on_obex_method_call,
                None,
                None,
            )
            self.obex_watch_id = Gio.bus_watch_name_on_connection(
                self.obex_bus,
                "org.bluez.obex",
                Gio.BusNameWatcherFlags.NONE,
                self._on_obex_appeared,
                self._on_obex_vanished,
            )
        except Exception:
            self.obex_bus = None

    def _on_bluez_appeared(self, _conn, _name, _owner) -> None:
        try:
            self.bus.call_sync(
                "org.bluez",
                "/org/bluez",
                "org.bluez.AgentManager1",
                "RegisterAgent",
                GLib.Variant("(os)", (AGENT_PATH, "KeyboardDisplay")),
                None,
                Gio.DBusCallFlags.NONE,
                -1,
                None,
            )
            self.bus.call_sync(
                "org.bluez",
                "/org/bluez",
                "org.bluez.AgentManager1",
                "RequestDefaultAgent",
                GLib.Variant("(o)", (AGENT_PATH,)),
                None,
                Gio.DBusCallFlags.NONE,
                -1,
                None,
            )
            emit("READY")
            self._emit_snapshot()
        except Exception as exc:
            emit(f"ERROR|RegisterAgent failed: {clean_err(exc)}")

    def _on_bluez_vanished(self, _conn, _name) -> None:
        self._cancel_pending("org.bluez.Error.Canceled", "Bluetooth service stopped")

    def _on_obex_appeared(self, _conn, _name, _owner) -> None:
        if not self.obex_bus:
            return
        try:
            self.obex_bus.call_sync(
                "org.bluez.obex",
                "/org/bluez/obex",
                "org.bluez.obex.AgentManager1",
                "RegisterAgent",
                GLib.Variant("(o)", (OBEX_AGENT_PATH,)),
                None,
                Gio.DBusCallFlags.NONE,
                -1,
                None,
            )
            self.obex_online = True
            emit("OBEX_READY")
        except Exception as exc:
            self.obex_online = False
            emit(f"OBEX_ERROR|RegisterAgent failed: {clean_err(exc)}")

    def _on_obex_vanished(self, _conn, _name) -> None:
        self.obex_online = False
        self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "OBEX service stopped")

    def _get_managed_objects(self) -> dict:
        res = self.bus.call_sync(
            "org.bluez",
            "/",
            "org.freedesktop.DBus.ObjectManager",
            "GetManagedObjects",
            None,
            GLib.VariantType("(a{oa{sa{sv}}})"),
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        )
        return res.unpack()[0]

    def _emit_snapshot(self) -> None:
        try:
            objs = self._get_managed_objects()
        except Exception:
            return

        powered = False
        discoverable = False
        any_connected = False
        devices = []

        for path, ifaces in objs.items():
            adapter = ifaces.get("org.bluez.Adapter1")
            if adapter:
                powered = powered or bool(adapter.get("Powered", False))
                discoverable = discoverable or bool(adapter.get("Discoverable", False))
                continue

            dev = ifaces.get("org.bluez.Device1")
            if not dev:
                continue
            mac = str(dev.get("Address", "")).strip()
            name = str(dev.get("Alias") or dev.get("Name") or "").strip()
            if not mac or not name:
                continue
            conn = bool(dev.get("Connected", False))
            paired = bool(dev.get("Paired", False))
            if conn:
                any_connected = True
            batt_iface = ifaces.get("org.bluez.Battery1")
            battery = int(batt_iface.get("Percentage", -1)) if batt_iface else -1
            devices.append({
                "mac": mac,
                "name": name,
                "connected": conn,
                "paired": paired,
                "icon": str(dev.get("Icon", "")),
                "battery": battery,
            })

        devices.sort(key=lambda d: (not d["connected"], not d["paired"], d["name"].lower()))
        emit(f"ADAPTER|{'1' if powered else '0'}|{'1' if any_connected else '0'}|{'1' if discoverable else '0'}")
        emit("DEVICES|" + json.dumps(devices, separators=(",", ":")))

    def _find_adapter(self) -> str:
        try:
            objs = self._get_managed_objects()
            for path, ifaces in objs.items():
                if "org.bluez.Adapter1" in ifaces:
                    return path
        except Exception:
            pass
        return ""

    def _find_device(self, mac: str) -> tuple[str, str, bool]:
        target = mac.strip().upper()
        try:
            objs = self._get_managed_objects()
            for path, ifaces in objs.items():
                dev = ifaces.get("org.bluez.Device1")
                if dev and str(dev.get("Address", "")).upper() == target:
                    adapter = str(dev.get("Adapter", ""))
                    paired = bool(dev.get("Paired", False))
                    return path, adapter, paired
        except Exception:
            pass
        return "", "", False

    def _set_prop(self, path: str, iface: str, prop: str, variant: GLib.Variant) -> None:
        self.bus.call_sync(
            "org.bluez",
            path,
            "org.freedesktop.DBus.Properties",
            "Set",
            GLib.Variant("(ssv)", (iface, prop, variant)),
            None,
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        )

    def _device_info(self, device_path: str) -> tuple[str, str, bool, bool]:
        mac = ""
        if "/dev_" in device_path:
            mac = device_path.split("/dev_", 1)[1].replace("_", ":")
        name = mac or "Bluetooth Device"
        paired = False
        trusted = False
        try:
            res = self.bus.call_sync(
                "org.bluez",
                device_path,
                "org.freedesktop.DBus.Properties",
                "GetAll",
                GLib.Variant("(s)", ("org.bluez.Device1",)),
                GLib.VariantType("(a{sv})"),
                Gio.DBusCallFlags.NONE,
                -1,
                None,
            )
            props = res.unpack()[0]
            mac = props.get("Address", mac)
            name = props.get("Alias") or props.get("Name") or mac or name
            paired = bool(props.get("Paired", False))
            trusted = bool(props.get("Trusted", False))
        except Exception:
            pass
        safe_name = str(name).replace("|", " ").replace("\n", " ").strip()
        return mac, safe_name, paired, trusted

    def _cancel_pending(self, dbus_err: str, msg: str) -> None:
        if self.pending_invocation is not None:
            inv = self.pending_invocation
            self.pending_invocation = None
            self.pending_kind = ""
            inv.return_dbus_error(dbus_err, msg)
            emit("CANCEL")

    def _cancel_obex_pending(self, dbus_err: str, msg: str) -> None:
        if self.obex_pending_invocation is not None:
            inv = self.obex_pending_invocation
            self.obex_pending_invocation = None
            self.obex_pending_transfer = ""
            self.obex_pending_filename = ""
            self.obex_pending_size = 0
            inv.return_dbus_error(dbus_err, msg)
            emit("OBEX_CANCEL")

    def _start_pair(self, mac: str) -> None:
        path, adapter, already_paired = self._find_device(mac)
        if not path:
            emit(f"ACTION_ERR|{mac}|Device not found. Scan again.")
            return

        if adapter:
            try:
                self._set_prop(adapter, "org.bluez.Adapter1", "Pairable", GLib.Variant("b", True))
            except Exception:
                pass

        if already_paired:
            self._trust_and_connect(path, mac, just_paired=False)
            return

        def on_paired(conn, res):
            try:
                conn.call_finish(res)
            except Exception as exc:
                self._cancel_pending("org.bluez.Error.Canceled", "Pairing ended")
                emit(f"ACTION_ERR|{mac}|{clean_err(exc)}")
                return
            self._trust_and_connect(path, mac, just_paired=True)

        self.bus.call(
            "org.bluez",
            path,
            "org.bluez.Device1",
            "Pair",
            None,
            None,
            Gio.DBusCallFlags.NONE,
            60000,
            None,
            on_paired,
        )

    def _trust_and_connect(self, path: str, mac: str, just_paired: bool) -> None:
        try:
            self._set_prop(path, "org.bluez.Device1", "Trusted", GLib.Variant("b", True))
        except Exception:
            pass

        if just_paired:
            emit(f"PAIRED|{mac}")

        def do_connect():
            def on_connected(conn, res):
                try:
                    conn.call_finish(res)
                    emit(f"ACTION_OK|{mac}")
                except Exception as exc:
                    if just_paired:
                        emit(f"PAIRED_ONLY|{mac}|{clean_err(exc)}")
                    else:
                        emit(f"ACTION_ERR|{mac}|{clean_err(exc)}")
                self._emit_snapshot()

            self.bus.call(
                "org.bluez",
                path,
                "org.bluez.Device1",
                "Connect",
                None,
                None,
                Gio.DBusCallFlags.NONE,
                30000,
                None,
                on_connected,
            )
            return False

        if just_paired:
            GLib.timeout_add(500, do_connect)
        else:
            do_connect()

    def _watch_obex_transfer(
        self,
        transfer_path: str,
        direction: str,
        orig_name: str,
        expected_size: int,
        part_path: str = "",
        session_path: str = "",
    ) -> None:
        if not self.obex_bus:
            return

        state = {"done": False, "transferred": 0, "size": expected_size}
        safe_label = sanitize_filename(orig_name).replace("|", " ")

        def finish(status: str) -> None:
            if state["done"]:
                return
            state["done"] = True
            sub_id = self._obex_subs.pop(transfer_path, None)
            if sub_id is not None:
                self.obex_bus.signal_unsubscribe(sub_id)

            if session_path:
                try:
                    self.obex_bus.call_sync(
                        "org.bluez.obex",
                        "/org/bluez/obex",
                        "org.bluez.obex.Client1",
                        "RemoveSession",
                        GLib.Variant("(o)", (session_path,)),
                        None,
                        Gio.DBusCallFlags.NONE,
                        -1,
                        None,
                    )
                except Exception:
                    pass

            if direction == "receive":
                if status == "complete":
                    if not os.path.exists(part_path):
                        emit(f"OBEX_ERR|{safe_label}|Received file missing")
                        return
                    actual_size = os.path.getsize(part_path)
                    if state["size"] > 0 and actual_size != state["size"]:
                        try:
                            os.remove(part_path)
                        except Exception:
                            pass
                        emit(f"OBEX_ERR|{safe_label}|Incomplete transfer ({actual_size}/{state['size']} B)")
                        return
                    final_path, saved_name = unique_download_path(orig_name)
                    try:
                        shutil.move(part_path, final_path)
                        os.chmod(final_path, 0o644)
                        emit(f"OBEX_DONE|{saved_name}|{final_path}")
                    except Exception as exc:
                        emit(f"OBEX_ERR|{safe_label}|Save failed: {clean_err(exc)}")
                else:
                    try:
                        if part_path and os.path.exists(part_path):
                            os.remove(part_path)
                    except Exception:
                        pass
                    emit(f"OBEX_ERR|{safe_label}|Transfer failed or canceled")
            else:
                if status == "complete":
                    emit(f"OBEX_SENT|{safe_label}")
                else:
                    emit(f"OBEX_ERR|{safe_label}|Send failed or rejected by device")

        def handle_props(props: dict) -> None:
            if "Size" in props:
                state["size"] = int(props["Size"])
            if "Transferred" in props:
                state["transferred"] = int(props["Transferred"])
                total = state["size"]
                pct = int((state["transferred"] * 100) / total) if total > 0 else 0
                pct = max(0, min(100, pct))
                emit(
                    f"OBEX_PROGRESS|{direction}|{safe_label}|{pct}|"
                    f"{format_size(state['transferred'])}|{format_size(total)}"
                )
            if "Status" in props:
                st = str(props["Status"])
                if st in ("complete", "error"):
                    finish(st)

        def on_props_changed(_conn, _sender, path, _iface, _signal, params):
            if path != transfer_path:
                return
            _, changed, _ = params.unpack()
            handle_props(changed)

        sub_id = self.obex_bus.signal_subscribe(
            "org.bluez.obex",
            "org.freedesktop.DBus.Properties",
            "PropertiesChanged",
            transfer_path,
            None,
            Gio.DBusSignalFlags.NONE,
            on_props_changed,
        )
        self._obex_subs[transfer_path] = sub_id

        def check_initial():
            if state["done"] or not self.obex_bus:
                return False
            try:
                res = self.obex_bus.call_sync(
                    "org.bluez.obex",
                    transfer_path,
                    "org.freedesktop.DBus.Properties",
                    "GetAll",
                    GLib.Variant("(s)", ("org.bluez.obex.Transfer1",)),
                    GLib.VariantType("(a{sv})"),
                    Gio.DBusCallFlags.NONE,
                    -1,
                    None,
                )
                handle_props(res.unpack()[0])
            except Exception:
                pass
            return False

        GLib.idle_add(check_initial)

    def _send_file(self, mac: str, filepath: str) -> None:
        fname = os.path.basename(filepath)
        if not os.path.isfile(filepath):
            emit(f"OBEX_ERR|{fname}|File not found")
            return
        if not self.obex_bus:
            emit(f"OBEX_ERR|{fname}|Session D-Bus unavailable")
            return

        total_size = os.path.getsize(filepath)
        safe_label = sanitize_filename(fname).replace("|", " ")
        emit(f"OBEX_PROGRESS|send|{safe_label}|0|0 B|{format_size(total_size)}")

        def on_session_created(conn, res):
            try:
                session_path = conn.call_finish(res).unpack()[0]
            except Exception as exc:
                emit(f"OBEX_ERR|{safe_label}|{clean_err(exc)}")
                return

            def on_send_started(c2, r2):
                try:
                    transfer_path, props = c2.call_finish(r2).unpack()
                except Exception as exc:
                    try:
                        conn.call_sync(
                            "org.bluez.obex",
                            "/org/bluez/obex",
                            "org.bluez.obex.Client1",
                            "RemoveSession",
                            GLib.Variant("(o)", (session_path,)),
                            None,
                            Gio.DBusCallFlags.NONE,
                            -1,
                            None,
                        )
                    except Exception:
                        pass
                    emit(f"OBEX_ERR|{safe_label}|{clean_err(exc)}")
                    return

                expected = int(props.get("Size", total_size))
                self._watch_obex_transfer(
                    transfer_path,
                    "send",
                    fname,
                    expected,
                    session_path=session_path,
                )

            conn.call(
                "org.bluez.obex",
                session_path,
                "org.bluez.obex.ObjectPush1",
                "SendFile",
                GLib.Variant("(s)", (filepath,)),
                GLib.VariantType("(oa{sv})"),
                Gio.DBusCallFlags.NONE,
                30000,
                None,
                on_send_started,
            )

        self.obex_bus.call(
            "org.bluez.obex",
            "/org/bluez/obex",
            "org.bluez.obex.Client1",
            "CreateSession",
            GLib.Variant("(sa{sv})", (mac, {"Target": GLib.Variant("s", "opp")})),
            GLib.VariantType("(o)"),
            Gio.DBusCallFlags.NONE,
            30000,
            None,
            on_session_created,
        )

    def _on_stdin(self, fd, condition) -> bool:
        if condition & (GLib.IOCondition.HUP | GLib.IOCondition.ERR):
            self._cancel_pending("org.bluez.Error.Canceled", "Agent exiting")
            self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "Agent exiting")
            self.loop.quit()
            return False

        try:
            chunk = os.read(fd, 4096)
        except Exception:
            chunk = b""

        if not chunk:
            self._cancel_pending("org.bluez.Error.Canceled", "Agent stdin closed")
            self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "Agent stdin closed")
            self.loop.quit()
            return False

        self._stdin_buf += chunk.decode("utf-8", errors="replace")
        while "\n" in self._stdin_buf:
            line, self._stdin_buf = self._stdin_buf.split("\n", 1)
            self._handle_command(line.strip())
        return True

    def _handle_command(self, cmd: str) -> None:
        if not cmd:
            return

        if cmd == "SNAPSHOT":
            self._emit_snapshot()
            return

        if cmd.startswith("DISCOVERABLE|"):
            val = cmd.split("|", 1)[1].strip() == "1"
            adapter = self._find_adapter()
            if adapter:
                try:
                    if val:
                        self._set_prop(adapter, "org.bluez.Adapter1", "Pairable", GLib.Variant("b", True))
                        self._set_prop(adapter, "org.bluez.Adapter1", "DiscoverableTimeout", GLib.Variant("u", 180))
                    self._set_prop(adapter, "org.bluez.Adapter1", "Discoverable", GLib.Variant("b", val))
                except Exception as exc:
                    emit(f"ERROR|{clean_err(exc)}")
            self._emit_snapshot()
            return

        if cmd.startswith("PAIR|"):
            self._start_pair(cmd[5:].strip())
            return

        if cmd.startswith("CONNECT|"):
            mac = cmd[8:].strip()
            path, _, _ = self._find_device(mac)
            if not path:
                emit(f"ACTION_ERR|{mac}|Device not found. Scan again.")
            else:
                self._trust_and_connect(path, mac, just_paired=False)
            return

        if cmd.startswith("OBEX_SEND|"):
            parts = cmd.split("|", 2)
            if len(parts) == 3:
                self._send_file(parts[1].strip(), parts[2].strip())
            return

        if cmd in ("OBEX_ACCEPT", "OBEX_REJECT"):
            if self.obex_pending_invocation is None:
                return
            inv = self.obex_pending_invocation
            t_path = self.obex_pending_transfer
            fname = self.obex_pending_filename
            fsize = self.obex_pending_size
            self.obex_pending_invocation = None
            self.obex_pending_transfer = ""
            self.obex_pending_filename = ""
            self.obex_pending_size = 0

            if cmd == "OBEX_ACCEPT":
                part_path = staging_part_path(fname)
                safe_label = sanitize_filename(fname).replace("|", " ")
                emit(f"OBEX_PROGRESS|receive|{safe_label}|0|0 B|{format_size(fsize)}")
                self._watch_obex_transfer(t_path, "receive", fname, fsize, part_path=part_path)
                inv.return_value(GLib.Variant("(s)", (part_path,)))
            else:
                inv.return_dbus_error("org.bluez.obex.Error.Rejected", "User rejected transfer")
            return

        if self.pending_invocation is None:
            return

        inv = self.pending_invocation
        kind = self.pending_kind
        self.pending_invocation = None
        self.pending_kind = ""

        if cmd == "ACCEPT" and kind in ("confirm", "authorize"):
            inv.return_value(None)
        elif cmd.startswith("PIN:") and kind == "pin":
            inv.return_value(GLib.Variant("(s)", (cmd[4:],)))
        elif cmd.startswith("PASSKEY:") and kind == "passkey":
            try:
                num = int(cmd[8:].strip())
                inv.return_value(GLib.Variant("(u)", (num,)))
            except ValueError:
                inv.return_dbus_error("org.bluez.Error.Rejected", "Invalid passkey")
        else:
            inv.return_dbus_error("org.bluez.Error.Rejected", "User rejected pairing")

    def _on_obex_method_call(self, _conn, _sender, _path, _iface, method, params, invocation) -> None:
        if method == "Release":
            self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "Released")
            invocation.return_value(None)
            return

        if method == "Cancel":
            self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "Canceled")
            invocation.return_value(None)
            return

        if method == "AuthorizePush":
            transfer_path = params.unpack()[0]
            filename = "bluetooth_file"
            size_bytes = 0
            try:
                res = self.obex_bus.call_sync(
                    "org.bluez.obex",
                    transfer_path,
                    "org.freedesktop.DBus.Properties",
                    "GetAll",
                    GLib.Variant("(s)", ("org.bluez.obex.Transfer1",)),
                    GLib.VariantType("(a{sv})"),
                    Gio.DBusCallFlags.NONE,
                    -1,
                    None,
                )
                props = res.unpack()[0]
                filename = str(props.get("Name") or filename)
                size_bytes = int(props.get("Size", 0))
            except Exception:
                pass

            safe_label = sanitize_filename(filename).replace("|", " ")
            self._cancel_obex_pending("org.bluez.obex.Error.Canceled", "Superseded")
            self.obex_pending_invocation = invocation
            self.obex_pending_transfer = transfer_path
            self.obex_pending_filename = filename
            self.obex_pending_size = size_bytes
            emit(f"OBEX_PUSH|{safe_label}|{format_size(size_bytes)}")
            return

        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", f"Unknown method {method}")

    def _on_method_call(self, _conn, _sender, _path, _iface, method, params, invocation) -> None:
        args = params.unpack()

        if method == "Release":
            self._cancel_pending("org.bluez.Error.Canceled", "Released")
            invocation.return_value(None)
            self.loop.quit()
            return

        if method == "Cancel":
            self._cancel_pending("org.bluez.Error.Canceled", "Canceled by BlueZ")
            invocation.return_value(None)
            return

        if method == "DisplayPasskey":
            device_path, passkey, _entered = args
            mac, name, _, _ = self._device_info(device_path)
            emit(f"DISPLAY|{mac}|{name}|{passkey:06d}")
            invocation.return_value(None)
            return

        if method == "DisplayPinCode":
            device_path, pincode = args
            mac, name, _, _ = self._device_info(device_path)
            safe_pin = str(pincode).replace("|", " ").replace("\n", " ")
            emit(f"DISPLAY|{mac}|{name}|{safe_pin}")
            invocation.return_value(None)
            return

        if method == "AuthorizeService":
            device_path, _uuid = args
            mac, name, paired, trusted = self._device_info(device_path)
            if paired or trusted:
                invocation.return_value(None)
                return
            self._cancel_pending("org.bluez.Error.Canceled", "Superseded")
            self.pending_invocation = invocation
            self.pending_kind = "authorize"
            emit(f"AUTHORIZE|{mac}|{name}")
            return

        if method == "RequestConfirmation":
            device_path, passkey = args
            mac, name, _, _ = self._device_info(device_path)
            self._cancel_pending("org.bluez.Error.Canceled", "Superseded")
            self.pending_invocation = invocation
            self.pending_kind = "confirm"
            emit(f"CONFIRM|{mac}|{name}|{passkey:06d}")
            return

        if method == "RequestAuthorization":
            device_path = args[0]
            mac, name, _, _ = self._device_info(device_path)
            self._cancel_pending("org.bluez.Error.Canceled", "Superseded")
            self.pending_invocation = invocation
            self.pending_kind = "authorize"
            emit(f"AUTHORIZE|{mac}|{name}")
            return

        if method == "RequestPinCode":
            device_path = args[0]
            mac, name, _, _ = self._device_info(device_path)
            self._cancel_pending("org.bluez.Error.Canceled", "Superseded")
            self.pending_invocation = invocation
            self.pending_kind = "pin"
            emit(f"PIN|{mac}|{name}")
            return

        if method == "RequestPasskey":
            device_path = args[0]
            mac, name, _, _ = self._device_info(device_path)
            self._cancel_pending("org.bluez.Error.Canceled", "Superseded")
            self.pending_invocation = invocation
            self.pending_kind = "passkey"
            emit(f"PASSKEY|{mac}|{name}")
            return

        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", f"Unknown method {method}")


def main() -> None:
    loop = GLib.MainLoop()
    agent = BluetoothAgent(loop)
    try:
        loop.run()
    finally:
        try:
            agent.bus.call_sync(
                "org.bluez",
                "/org/bluez",
                "org.bluez.AgentManager1",
                "UnregisterAgent",
                GLib.Variant("(o)", (AGENT_PATH,)),
                None,
                Gio.DBusCallFlags.NONE,
                -1,
                None,
            )
        except Exception:
            pass
        if agent.obex_bus:
            try:
                agent.obex_bus.call_sync(
                    "org.bluez.obex",
                    "/org/bluez/obex",
                    "org.bluez.obex.AgentManager1",
                    "UnregisterAgent",
                    GLib.Variant("(o)", (OBEX_AGENT_PATH,)),
                    None,
                    Gio.DBusCallFlags.NONE,
                    -1,
                    None,
                )
            except Exception:
                pass


if __name__ == "__main__":
    main()
