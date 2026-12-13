PASS
Commit 81115092f (on top of side-09's ea2ef1fa2): plateWidth(block:) = logoX 124 + the shown logo's width + padding 8 + 1pt border, as the artifact's flex .chrome (padding 0 8 0 14, border-right 1, index.html:14) with .cbrand margin-left 4 (:15). Tile: 124 + 17*153.8/44 + 9 = 192.4 (artifact 192.42); block: 124 + 13*138/44 + 9 = 173.77 (artifact 173.77, viewBox -1 11 138 44, height 13, :333 / WexLogoArt.blockBox). The plate and the hit-test rect both follow WexLogoBlock, so a tap on the logo resizes it.
Shots: after-block's plate edge sits where artifact-block's does (~346px); after-tile's logo 124.5-182pt and edge 192pt match the artifact crop.
Nit only (pre-existing, not this item): WexLogoArt.tileBox width 153.8 vs the artifact's viewBox 153.6, 0.08pt.
