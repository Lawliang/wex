PASS

`3b17b0bcc`: `WexZoneHeader` uses `.focusable(zone != nil)`, so Tab skips the 'No zone' header and its accent ring can't show. Real zone headers keep Tab, Enter and Space. This matches index.html:691-692, where only a real zone's header gets `press()` / tabindex 0. Its `.help` is already empty. Keeping its fold chevron as a button is right too: the artifact's `.fold` is a button on every group.
