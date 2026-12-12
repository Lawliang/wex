import sys, asyncio
from playwright.async_api import async_playwright
SRC = "file:///Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/index.html"
OUT = sys.argv[1]
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch()
        pg = await b.new_page(viewport={"width":1600,"height":1000}, device_scale_factor=2)
        await pg.goto(SRC); await pg.wait_for_timeout(1500)
        await pg.screenshot(path=f"{OUT}/a01-initial.png")
        await pg.locator("#side").screenshot(path=f"{OUT}/a02-side.png")
        # zoom view to 1.0 around c1 to see cards
        async def setview(x,y,z):
            await pg.evaluate("""([x,y,z])=>{const c=document.getElementById('canvas');c.dispatchEvent(new WheelEvent('wheel',{deltaY:0,ctrlKey:true}));}""",[x,y,z])
        for cid in ["c1","c2","c3","c4","c5","c6","c7"]:
            el = pg.locator(f"#c-{cid}")
            await el.screenshot(path=f"{OUT}/a10-card-{cid}.png")
        # status mode
        await pg.click("#grpby button:nth-child(2)"); await pg.wait_for_timeout(400)
        await pg.locator("#side").screenshot(path=f"{OUT}/a03-side-status.png")
        await pg.click("#grpby button:nth-child(1)"); await pg.wait_for_timeout(300)
        # row click pans
        await pg.click("#r-c6\\:0"); await pg.wait_for_timeout(900)
        await pg.screenshot(path=f"{OUT}/a04-rowclick.png")
        # task row open
        await pg.click("#r-c5\\:0"); await pg.wait_for_timeout(900)
        rows = pg.locator("#c-c5 .trow")
        await rows.nth(0).click(); await pg.wait_for_timeout(300)
        await pg.locator("#c-c5").screenshot(path=f"{OUT}/a11-taskview.png")
        await pg.keyboard.press("Escape"); await pg.wait_for_timeout(300)
        # empty canvas tap clears focus
        await pg.mouse.click(1500, 950); await pg.wait_for_timeout(400)
        await pg.screenshot(path=f"{OUT}/a05-nofocus.png")
        # hide menu
        await pg.keyboard.press("Control+Meta+s"); await pg.wait_for_timeout(500)
        await pg.screenshot(path=f"{OUT}/a06-hidden.png")
        await pg.keyboard.press("Control+Meta+s"); await pg.wait_for_timeout(500)
        # logo toggle
        await pg.click("#top .brand"); await pg.wait_for_timeout(200)
        await pg.locator("#top").screenshot(path=f"{OUT}/a07-logo-block.png")
        await pg.click("#top .brand"); await pg.wait_for_timeout(200)
        await pg.locator("#top").screenshot(path=f"{OUT}/a07-logo-tile.png")
        # search
        await pg.click("#sbox"); await pg.wait_for_timeout(600)
        await pg.screenshot(path=f"{OUT}/a08-search.png")
        await pg.keyboard.press("Escape"); await pg.wait_for_timeout(400)
        # zone page
        await pg.hover("#g-lostty > .zgh"); await pg.click("#g-lostty > .zgh .more"); await pg.wait_for_timeout(600)
        await pg.locator("#side").screenshot(path=f"{OUT}/a09-zonepage.png")
        await b.close()
asyncio.run(main())
