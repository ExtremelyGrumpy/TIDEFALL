"""Create the TIDEFALL GitHub repo using stored git credentials (token never printed)."""
import subprocess, json, urllib.request, os

env = dict(os.environ)
env.update({"GCM_INTERACTIVE": "never", "GIT_TERMINAL_PROMPT": "0"})
fill = subprocess.run(
    ["git", "credential", "fill"],
    input="url=https://github.com\n",
    capture_output=True, text=True, env=env,
)
token = None
for line in fill.stdout.splitlines():
    if line.startswith("password="):
        token = line[len("password="):]
if not token:
    raise SystemExit("no stored credentials")

headers = {"Authorization": f"token {token}", "User-Agent": "tidefall-push", "Accept": "application/vnd.github+json"}

def api(method, path, payload=None):
    req = urllib.request.Request(
        "https://api.github.com" + path,
        data=json.dumps(payload).encode() if payload else None,
        headers=headers, method=method,
    )
    try:
        with urllib.request.urlopen(req) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return {"error": e.code, "body": e.read().decode()[:300]}

me = api("GET", "/user")
if "login" not in me:
    raise SystemExit(f"auth failed: {me}")
print("authenticated as:", me["login"])

repo = api("POST", "/user/repos", {
    "name": "TIDEFALL",
    "description": "Godot 4 reskin of All Hallow's Eve (2004): defend a cliff-base boathouse from sea creatures. Same logic, new world.",
    "private": False,
    "has_wiki": False,
})
print("repo:", repo.get("html_url") or repo)
