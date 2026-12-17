"""あるくお花の画面テスト。

iPhoneの機能（ヘルスケア・保存・お知らせ）は模擬し、画面側の動きを確認する。
準備: pip install playwright && playwright install chromium
実行: python3 tests/app_test.py
"""
import json
import pathlib
from datetime import date, timedelta

from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = (ROOT / "ArukuOhana/index.html").as_uri()
WEB = (ROOT / "docs/index.html").as_uri()
MOCK = """window.sent = [];
window.webkit = {messageHandlers: {garden: {postMessage: m => sent.push(JSON.parse(JSON.stringify(m)))}}};"""
NEED = {"daisy": 8000, "tulip": 12000, "pansy": 15000, "cosmos": 20000, "sun": 30000, "ajisai": 35000, "rose": 40000}

results = []


def day(n=0):
    return (date.today() - timedelta(n)).isoformat()


def check(no, name, ok):
    results.append(ok)
    print(f"{no}  {'合格' if ok else '不合格'}  {name}")


def state(**over):
    base = {"v": 1, "start": day(), "days": {}, "flowers": [], "remind": {"on": False, "hour": 20, "minute": 0}}
    return {**base, **over}


def flower(kind, got=0, done="", color=0):
    return {"k": kind, "c": color, "got": got, "done": done}


class App:
    def __init__(self, browser, saved=None, health="ok", width=390):
        self.errors = []
        self.p = browser.new_page(viewport={"width": width, "height": 844})
        self.p.on("pageerror", lambda e: self.errors.append(str(e)))
        self.p.add_init_script(MOCK)
        self.p.goto(APP)
        self.sent_before_boot = self.sent()
        self.call("boot", {"state": saved, "health": health})

    def call(self, name, payload):
        self.p.evaluate(f"x => app.{name}(x)", payload)

    def steps(self, days):
        self.call("steps", {"days": days})

    def sent(self, kind=None):
        return [m for m in self.p.evaluate("sent") if kind in (None, m["type"])]

    def saved(self):
        return json.loads(self.sent("save")[-1]["state"])

    def text(self, sel):
        return self.p.inner_text(sel)

    def click(self, sel):
        self.p.click(sel)

    def settle(self):
        self.p.wait_for_timeout(2300)


def app_tests(b):
    a = App(b, None, "ask")
    check("T-01", "起動直後は準備完了だけを送り、保存しない", [m["type"] for m in a.sent_before_boot] == ["ready"])
    check("T-02", "初回はヘルスケアとつなぐ案内が出る", a.p.is_visible("#connect") and not a.p.is_visible("#steps"))
    a.click("#ask")
    check("T-03", "つなぐボタンで許可を求める", a.sent()[-1]["type"] == "connect")
    a = App(b, None, "none")
    check("T-04", "ヘルスケアが使えない端末では案内が出る", a.p.is_visible("#none"))

    a = App(b)
    a.steps({day(): 6200, day(1): 9000, day(3): 4000})
    check("T-05", "今日の歩数と7日間のグラフを表示する",
          a.text("#today") == "6,200" and "9,000" in a.text("#week") and a.p.locator("#week > div").count() == 7)
    check("T-06", "育て始める前の日はお水に入らない", a.saved()["days"] == {day(): 6200} and "6,200" in a.text("#tank"))
    check("T-07", "種をまくまで水をあげられない", a.p.is_disabled("#go"))
    a.click("[data-k=daisy]")
    a.click("#go")
    a.settle()
    s = a.saved()
    check("T-08", "水をあげると歩数ぶん育つ", s["flowers"][0]["got"] == 6200 and "1,800" in a.text("#left"))
    check("T-09", "お水が空なら押せない", a.p.is_disabled("#go"))
    a.steps({})
    a.steps({day(): 100})
    check("T-10", "読み取りが減ってもお水は減らない", a.saved()["days"][day()] == 6200)
    a.steps({day(): 9500})
    a.click("#go")
    a.settle()
    s = a.saved()
    check("T-11", "必要な歩数に届くと咲き、開花日を残す", s["flowers"][0]["done"] == day() and a.text("#left") == "咲きました！")
    check("T-12", "余ったお水は残る", "1,500" in a.text("#tank"))
    check("T-13", "花畑と図鑑に増える", a.p.locator("#rows svg").count() == 1 and a.text("#found") == "1 / 21")
    check("T-14", "水やりと開花で振動を頼む", len(a.sent("water")) == 2 and len(a.sent("bloom")) == 1)

    a = App(b, state(days={day(): 40000}, flowers=[flower("rose", 30000)]))
    a.click("#swap")
    a.click("#pickX")
    check("T-15", "別の種にするのをやめられる", a.p.is_hidden("#pick") and a.text("#name") == "バラ")
    a.click("#swap")
    a.click("[data-k=tulip]")
    a.settle()
    s = a.saved()
    check("T-16", "種を替えると歩数を引きつぎ、余りはお水に戻る",
          s["flowers"][0]["k"] == "tulip" and s["flowers"][0]["got"] == 12000 and "28,000" in a.text("#tank"))

    bloom = True
    for k, n in NEED.items():
        a = App(b, state(days={day(): n}, flowers=[flower(k, n - 1)]))
        before = a.saved()["flowers"][0]["done"]
        a.click("#go")
        bloom = bloom and before == "" and a.saved()["flowers"][0]["done"] == day() and not a.errors
    check("T-17", "7種類とも決めた歩数ちょうどで咲く", bloom)

    a = App(b, state())
    a.click("#remind")
    on = a.sent()[-1]
    a.p.fill("#time", "07:30")
    a.p.dispatch_event("#time", "change")
    later = a.sent()[-1]
    check("T-18", "お知らせの入切と時刻を伝える", on == {"type": "reminder", "on": True, "hour": 20, "minute": 0}
          and later == {"type": "reminder", "on": True, "hour": 7, "minute": 30})
    a.call("reminder", {"on": False, "denied": True})
    check("T-19", "お知らせが不許可ならオフに戻り案内が出る", not a.p.is_checked("#remind") and "設定" in a.text("#remindMsg"))

    old = state(start=day(10), days={day(): 5000}, flowers=[flower("daisy", 8000, day(2)), flower("rose", 3000)])
    a = App(b, old)
    check("T-20", "再起動しても記録が続く", a.saved() == old and a.text("#name") == "バラ")
    a.click("#reset")
    one = a.saved()["flowers"] == old["flowers"]
    a.click("#reset")
    check("T-21", "やり直しは2回押したときだけ消える", one and a.saved()["flowers"] == [] and a.saved()["start"] == day())
    a = App(b, {"bad": 1})
    check("T-22", "形の違う記録でも起動する", a.text("#name") == "種をまこう" and not a.errors)

    def fits(w):
        a = App(b, old, width=w)
        a.steps({day(i): 12345 for i in range(7)})
        return a.p.evaluate("document.documentElement.scrollWidth") <= w and not a.errors

    check("T-23", "幅375・390・402・430pxで横にはみ出さない", all(fits(w) for w in (375, 390, 402, 430)))
    check("T-24", "幅320pxで横にはみ出さない", fits(320))
    a = App(b, state(days={day(): 8000}, flowers=[flower("daisy", 5000)]))
    a.click("#go")
    a.p.wait_for_timeout(400)
    a.steps({day(): 8100})
    a.settle()
    check("T-25", "水やりの演出中に歩数が届いても、開花の振動を頼む", len(a.sent("bloom")) == 1)
    reqs = []
    p = b.new_page()
    p.on("request", lambda r: reqs.append(r.url))
    p.goto(APP)
    check("T-26", "外部への通信がない", all(u.startswith(("file:", "data:")) for u in reqs))


def web_tests(b):
    p = b.new_page(viewport={"width": 390, "height": 844})
    p.goto(WEB, wait_until="domcontentloaded")
    p.click("[data-k=daisy]")
    p.fill("#steps", "８，５００")
    p.click(".go")
    p.wait_for_timeout(2300)
    check("T-27", "Web版：歩数を入れると咲く（全角も可）", p.inner_text("#left") == "咲きました！" and "500" in p.inner_text("#pickS"))
    p.click("#undo")
    check("T-28", "Web版：ひとつ前に戻せる", "8,000" in p.inner_text("#left"))
    p.fill("#steps", "200001")
    p.click(".go")
    check("T-29", "Web版：範囲外の数字は受け付けない", "0〜200,000" in p.inner_text("#msg"))
    p.click("#week button:nth-child(1)")
    p.fill("#steps", "3000")
    p.click(".go")
    p.wait_for_timeout(2300)
    p.reload(wait_until="domcontentloaded")
    check("T-30", "Web版：6日前の分も入れられ、再読み込みしても残る",
          "5,000" in p.inner_text("#left") and "3,000" in p.inner_text("#week"))


with sync_playwright() as pw:
    browser = pw.chromium.launch()
    app_tests(browser)
    web_tests(browser)
    browser.close()
print(f"{sum(results)} / {len(results)} 件 合格")
raise SystemExit(0 if all(results) else 1)
