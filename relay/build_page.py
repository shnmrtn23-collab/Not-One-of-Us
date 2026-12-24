"""Copies net/web/controller.html into relay/page.js so the relay serves the
same phone page the game does. Run before deploying:  python relay/build_page.py"""
import json, os
here = os.path.dirname(os.path.abspath(__file__))
html = open(os.path.join(here, "..", "net", "web", "controller.html"), encoding="utf-8").read()
open(os.path.join(here, "page.js"), "w", encoding="utf-8").write("export default " + json.dumps(html) + ";\n")
print("wrote relay/page.js")
