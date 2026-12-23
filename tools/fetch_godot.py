import urllib.request, zipfile, os

TMP = r"C:\Users\Anthony\Documents\Default Project\tidefall\_godot"
os.makedirs(TMP, exist_ok=True)
ZIP = os.path.join(TMP, "godot.zip")
URL = "https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_win64.exe.zip"

if not os.path.exists(os.path.join(TMP, "Godot_v4.3-stable_win64_console.exe")):
    print("GET", URL)
    req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
    open(ZIP, "wb").write(urllib.request.urlopen(req, timeout=180).read())
    with zipfile.ZipFile(ZIP) as z:
        z.extractall(TMP)
    print("extracted")
print("READY")
