PASS

`c860e6c26`: when the zone has a folder, the branch line always draws: `meta(branch.map{"⎇ \($0)"} ?? "")`. An empty `meta` keeps the same box (minHeight 16.2 + 2 + 2), so the folder line, brief and everything below them stay put when git answers. That is what the decision asks for. The artifact always draws both `.meta` lines (index.html:703), so keeping the empty line for a folder that isn't a git repo is fine. A zone with no folder showing neither line is outside this decision.
