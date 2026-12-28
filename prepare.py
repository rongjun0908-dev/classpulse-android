"""Refresh Flutter WebView assets/home.html and assets/login.html from built mobile sources."""
from pathlib import Path

base = Path(__file__).resolve().parent
mobile = base.parent / "课脉-手机端交互"
assets = base / "assets"
assets.mkdir(exist_ok=True)

home_src = (mobile / "课脉-打开体验.html").read_text(encoding="utf-8-sig")
login_src = (mobile / "课脉-登录注册动效-流光版.html").read_text(encoding="utf-8-sig")

home_out = home_src.replace("课脉-登录注册动效-流光版.html", "login.html")
assert home_out.count("<body>") == 1, "Expected exactly one <body> tag in home HTML"
home_out = home_out.replace(
    "<body>",
    '<body data-app><iframe id="loginLayer" name="classpulse-login" title="课脉登录" src="login.html"></iframe>',
)
login_out = login_src.replace("课脉-打开体验.html", "home.html")

(assets / "home.html").write_text(home_out, encoding="utf-8")
(assets / "login.html").write_text(login_out, encoding="utf-8")
print(
    f"Prepared Flutter assets: home.html ({(assets / 'home.html').stat().st_size / 1024:.1f} KB), "
    f"login.html ({(assets / 'login.html').stat().st_size / 1024:.1f} KB)"
)
