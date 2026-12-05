#!/usr/bin/env python3
"""Check a Windows KDF DLL with a disposable DB and local RPC only."""

import argparse
import ctypes
import json
import os
from pathlib import Path
import secrets
import socket
import tempfile
import time
import urllib.request

NOT_RUNNING = 0
RPC_READY = 3


class ProbeFailure(Exception):
    """A failure with a report label that contains no RPC data."""


def wait_for_status(library, expected, statuses):
    deadline = time.monotonic() + 30
    while time.monotonic() < deadline:
        status = library.mm2_main_status()
        if not statuses or statuses[-1] != status:
            statuses.append(status)
        if status == expected:
            return
        if status == NOT_RUNNING and expected == RPC_READY:
            raise ProbeFailure("worker_exited_before_rpc")
        time.sleep(0.05)
    raise ProbeFailure("native_status_timed_out")


def run_probe(library_path, expected_version, p2p_loopback, wallet_cycle, report):
    library = ctypes.CDLL(str(library_path.resolve(strict=True)))
    callback_type = ctypes.CFUNCTYPE(None, ctypes.c_void_p)
    callback = callback_type(lambda _: None)
    library.mm2_main.argtypes = [ctypes.c_char_p, callback_type]
    library.mm2_main.restype = ctypes.c_int8
    library.mm2_main_status.argtypes = []
    library.mm2_main_status.restype = ctypes.c_int8
    library.mm2_stop.argtypes = []
    library.mm2_stop.restype = ctypes.c_int8
    if library.mm2_main_status() != NOT_RUNNING:
        raise ProbeFailure("unexpected_active_runtime")

    with socket.socket() as reserved_port:
        reserved_port.bind(("127.0.0.1", 0))
        port = reserved_port.getsockname()[1]
    rpc_password = secrets.token_urlsafe(24)
    http = urllib.request.build_opener(urllib.request.ProxyHandler({}))

    def rpc(method, params=None):
        payload = {"method": method, "userpass": rpc_password}
        if method != "version":
            payload.update(mmrpc="2.0", params=params or {})
        request = urllib.request.Request(
            f"http://127.0.0.1:{port}/",
            data=json.dumps(payload).encode(),
            headers={"Content-Type": "application/json"},
        )
        with http.open(request, timeout=10) as response:
            decoded = json.load(response)
        if "error" in decoded or "error_type" in decoded:
            raise ProbeFailure(f"{method}_rpc_failed")
        return decoded.get("result", decoded)

    def start(config, phase):
        evidence = {"statuses": []}
        report[phase] = evidence
        buffer = ctypes.create_string_buffer(json.dumps(config).encode())
        try:
            evidence["start_code"] = library.mm2_main(buffer, callback)
        finally:
            ctypes.memset(buffer, 0, ctypes.sizeof(buffer))
        if evidence["start_code"] != 0:
            raise ProbeFailure(f"{phase}_start_failed")
        wait_for_status(library, RPC_READY, evidence["statuses"])
        return evidence

    def stop(evidence, accepted_codes=(0,)):
        evidence["stop_code"] = library.mm2_stop()
        if evidence["stop_code"] not in accepted_codes:
            raise ProbeFailure("native_stop_failed")
        evidence["stop_statuses"] = []
        wait_for_status(library, NOT_RUNNING, evidence["stop_statuses"])

    previous_directory = os.getcwd()
    with tempfile.TemporaryDirectory(prefix="gleec-windows-kdf-") as temporary:
        db = Path(temporary, "db")
        db.mkdir()
        config = {
            "mm2": 1,
            "gui": "windows-release-validation",
            "netid": 9999,
            "rpc_password": rpc_password,
            "rpcip": "127.0.0.1",
            "rpcport": port,
            "rpc_local_only": True,
            "https": False,
            "disable_p2p": not p2p_loopback,
            "coins": [],
            "silent_console": True,
            "allow_weak_password": True,
            "allow_registrations": False,
            "enable_hd": False,
            "dbdir": str(db),
            "userhome": temporary,
        }
        if p2p_loopback:
            config["seednodes"] = ["127.0.0.1"]
        os.chdir(temporary)
        try:
            cold = start(config, "no_wallet")
            cold["version_verified"] = expected_version in str(rpc("version"))
            if not cold["version_verified"]:
                raise ProbeFailure("wrong_source_version")
            if rpc("get_wallet_names")["wallet_names"] != []:
                raise ProbeFailure("expected_empty_wallet_catalog")
            stop(cold)

            if wallet_cycle:
                wallet = dict(
                    config,
                    wallet_name="windows-probe",
                    wallet_password=secrets.token_urlsafe(24),
                    enable_hd=True,
                )
                created = start(dict(wallet, allow_registrations=True), "create")
                identity = rpc("get_public_key_hash")["public_key_hash"]
                stop(created)
                reopened = start(wallet, "reopen")
                report["wallet_identity_matches"] = bool(identity) and (
                    rpc("get_public_key_hash")["public_key_hash"] == identity
                )
                stop(reopened)
                if not report["wallet_identity_matches"]:
                    raise ProbeFailure("wallet_identity_changed")
        finally:
            try:
                if library.mm2_main_status() != NOT_RUNNING:
                    stop(report.setdefault("cleanup", {}), accepted_codes=(0, 1, 3))
            except Exception as error:
                report["cleanup_error"] = type(error).__name__
            finally:
                os.chdir(previous_directory)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("library", type=Path)
    parser.add_argument("--expected-version", required=True)
    parser.add_argument("--p2p-loopback", action="store_true")
    parser.add_argument("--wallet-cycle", action="store_true")
    args = parser.parse_args()
    if not args.expected_version:
        parser.error("--expected-version must be nonempty")

    report = {"p2p_loopback": args.p2p_loopback, "passed": False}
    try:
        run_probe(
            args.library,
            args.expected_version,
            args.p2p_loopback,
            args.wallet_cycle,
            report,
        )
        report["passed"] = "cleanup_error" not in report
    except ProbeFailure as error:
        report["failure"] = str(error)
    except Exception as error:
        report["failure"] = type(error).__name__
    print(json.dumps(report, sort_keys=True), flush=True)
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
