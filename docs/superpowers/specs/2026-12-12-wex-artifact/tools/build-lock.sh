#!/bin/zsh
# build-lock.sh <command...>: runs the command while holding the port's one build lock (waits for it).
L=/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/final-pass/build.lock
until shlock -p $$ -f $L; do sleep 5; done
trap ': > /dev/null; unlink $L' EXIT
"$@"
