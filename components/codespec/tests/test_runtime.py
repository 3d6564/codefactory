"""Check OpenCode runtime discovery without a GitHub token or live connection."""

import base64
import json
import os
from pathlib import Path
import secrets
import selectors
import subprocess
import tempfile
import time
from urllib.parse import urlencode
from urllib.request import Request, urlopen


def main():
    """Install into a temporary project and wait for plugin discovery."""
    component = Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix="codespec-runtime-") as directory:
        root = Path(directory)
        project = root / "project"
        project.mkdir()
        home = root / "home"
        home.mkdir()
        bin_dir = root / "bin"
        bin_dir.mkdir()
        gh = bin_dir / "gh"
        gh.write_text('#!/bin/sh\n[ "$*" = "auth status --hostname github.com" ]\n')
        gh.chmod(0o755)
        password = secrets.token_urlsafe(32)
        env = {
            "PATH": f"{bin_dir}:{os.environ['PATH']}",
            "HOME": str(home),
            "OPENCODE_SERVER_PASSWORD": password,
        }
        subprocess.run(
            ["bash", str(component / "install.sh"), "--agent", "opencode", "--local", str(project), "--yes"],
            env=env, check=True,
        )
        subprocess.run(
            ["bash", str(component / "packaging/opencode/github-cli.sh"), "local", str(project)],
            input="yes\n", text=True, env=env, check=True,
        )
        assert not (project / "opencode.json").exists(), "GitHub CLI setup wrote an OpenCode config"

        with subprocess.Popen(
            ["opencode", "serve", "--hostname", "127.0.0.1", "--port", "0"],
            cwd=project, env=env, stdout=subprocess.PIPE, text=True,
        ) as process:
            try:
                with selectors.DefaultSelector() as selector:
                    selector.register(process.stdout, selectors.EVENT_READ)
                    if not selector.select(timeout=10):
                        raise TimeoutError("OpenCode did not start within 10 seconds")
                    address = process.stdout.readline().strip().removeprefix("server listening on ")
                assert address.startswith("http://127.0.0.1:"), "OpenCode did not report a loopback address"
                authorization = base64.b64encode(f"opencode:{password}".encode()).decode()
                query = urlencode({"location[directory]": str(project)})

                def catalog(path):
                    request = Request(f"{address}/api/{path}?{query}",
                                      headers={"Authorization": f"Basic {authorization}"})
                    with urlopen(request, timeout=3) as response:
                        return json.load(response)["data"]

                deadline = time.monotonic() + 15
                while time.monotonic() < deadline:
                    plugins = catalog("plugin")
                    plugin = next((p for p in plugins if p["id"] == "codefactory-codespec-github"), None)
                    if plugin and plugin["state"]["status"] == "active":
                        print("OpenCode discovered the active CodeSpec GitHub CLI plugin.")
                        return
                    time.sleep(0.2)
                raise AssertionError(f"CodeSpec discovery did not complete: plugin={plugin}")
            finally:
                process.terminate()


if __name__ == "__main__":
    main()
