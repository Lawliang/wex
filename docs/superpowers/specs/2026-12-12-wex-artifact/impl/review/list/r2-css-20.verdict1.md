PASS

`7075fcebc` tracks `list.keyFocused` from `WexRowChrome`'s keyboard focus state and checks it for both `key` and `previous` in `ruled(_:after:)`, hiding the hairlines both above and below a keyboard-focused row — matching `.row:focus-visible::before, .row:focus-visible+.row::before{opacity:0}` (`index.html:87`).
