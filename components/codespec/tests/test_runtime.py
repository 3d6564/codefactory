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
    """Install into a temporary project and wait for both runtime catalogs."""
    component = Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix="codespec-runtime-") as directory:
        root = Path(directory)
        project = root / "project"
        project.mkdir()
        home = root / "home"
        home.mkdir()
        password = secrets.token_urlsafe(32)
        env = {
            "PATH": os.environ["PATH"],
            "HOME": str(home),
            "OPENCODE_SERVER_PASSWORD": password,
        }
        subprocess.run(
            ["bash", str(component / "install.sh"), "--agent", "opencode", "--local", str(project), "--yes"],
            env=env, check=True,
        )
        subprocess.run(
            ["bash", str(component / "packaging/opencode/github-issues.sh"), "local", str(project)],
            input="yes\n", text=True, env=env, check=True,
        )
        config_path = project / "opencode.json"
        config = json.loads(config_path.read_text())
        server = config["mcp"]["servers"]["codefactory-github-issues"]
        assert server["url"] == "https://api.githubcopilot.com/mcp/readonly"
        assert server["headers"]["Authorization"] == "Bearer {env:CODESPEC_GITHUB_TOKEN}"
        # Keep the installed server entry discoverable without making a remote request.
        server.update(url="http://127.0.0.1:1", headers={}, oauth=False)
        config_path.write_text(json.dumps(config))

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
                    servers = catalog("mcp")
                    plugin = next((p for p in plugins if p["id"] == "codefactory-codespec-github"), None)
                    connector = next((s for s in servers if s["name"] == "codefactory-github-issues"), None)
                    if plugin and plugin["state"]["status"] == "active" and connector:
                        print("OpenCode discovered the active CodeSpec publisher and GitHub connector.")
                        return
                    time.sleep(0.2)
                raise AssertionError(f"CodeSpec discovery did not complete: plugin={plugin}, connector={connector}")
            finally:
                process.terminate()


if __name__ == "__main__":
    main()
