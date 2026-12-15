#!/bin/zsh
# A wex-port test copy, isolated: its own bundle id and process name (wex<name>), home, tmux socket.
#   app.sh <name> start <worktree>   build must exist: <worktree>/macos/build/Debug/Wex.app (or Lostty.app)
#   app.sh <name> pid | shot <out.png> | ax <args...> | quit | clean
# Never touches /Applications/Lostty.app or the shared `tmux -L lostty` server.
# Never deletes anything: each start reuses one run folder and overwrites the app copy in place (ditto); `clean` queues the old ones in
# pending-deletions.md for the owner's OK at the end (owner's rule: no rm -rf during work).
NAME=$1; CMD=$2; shift 2
T=${0:A:h}
S=/private/tmp/claude-501/s/928343410144/scratchpad/wexkit/$NAME
mkdir -p $S
R=$(cat $S/run 2>/dev/null)
A=$R/Wex$NAME.app
SOCK=$R/tmux/tmux-501/lostty
QUEUE=/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/pending-deletions.md
BID=com.lawliang.lostty.wex$NAME
mkdir -p $S
[ -x $S/../ax ] || swiftc -O $T/ax.swift -o $S/../ax 2>/dev/null
case "$CMD" in
start)
  WT=${1:?give your worktree path}
  [ -s $S/pid ] && kill -0 $(cat $S/pid) 2>/dev/null && { echo "already running $(cat $S/pid)"; exit 1; }
  [ -n "$R" ] || { R=$S/run-1; echo $R > $S/run; }
  A=$R/Wex$NAME.app; SOCK=$R/tmux/tmux-501/lostty
  B=$WT/macos/build/Debug/Wex.app; [ -d $B ] || B=$WT/macos/build/Debug/Lostty.app
  mkdir -p $R && ditto $B $A || exit 1
  P=$A/Contents/Info.plist
  cp $A/Contents/MacOS/$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" $P) $A/Contents/MacOS/wex$NAME
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BID" -c "Set :CFBundleName Wex$NAME" -c "Set :LosttyEdition orca" -c "Set :CFBundleExecutable wex$NAME" $P
  codesign --force --deep -s - $A >/dev/null 2>&1 || { echo sign failed; exit 1; }
  mkdir -p $R/home $R/tmux
  WEX_BIN=$A/Contents/MacOS/wex$NAME python3 -I $T/fixture.py $R/home $BID || exit 1
  cd $R/home
  # WEX_TEST_DOOR: it stays behind the owner's windows and takes `door` input (TestDoor.swift).
  rm -f $R/door.out
  # LLVM_PROFILE_FILE: Debug builds have coverage on; without this each terminal writes a default.profraw.
  env -i LLVM_PROFILE_FILE=/dev/null WEX_TEST_DOOR=$R/door HOME=$R/home CFFIXED_USER_HOME=$R/home CLAUDE_CONFIG_DIR=$R/home/.claude ZDOTDIR=$R/home TMUX_TMPDIR=$R/tmux USER=$USER LOGNAME=$LOGNAME SHELL=/bin/zsh TERM=xterm-256color \
    PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin LANG=en_US.UTF-8 \
    $A/Contents/MacOS/wex$NAME > $R/app.log 2>&1 &
  echo $! > $S/pid
  # With the door open it continues the last session without asking (SessionRestore.swift).
  sleep 3
  # Every pane runs its fake agent or shell from the home's .zshrc (fixture.py): nothing is typed into them.
  sleep 3
  echo "started $(cat $S/pid) ($BID); tmux: env -u TMUX tmux -S $SOCK ...";;
pid) cat $S/pid;;
shot) python3 -I $T/shot.py $(cat $S/pid) "$1";;
ax) $S/../ax $(cat $S/pid) "$@";;
door)
  # door <command>: fed to the test copy's own window, never the owner's (TestDoor.swift).
  n=$(cat $R/door.out 2>/dev/null | wc -l); echo "$*" > $R/door
  for i in {1..40}; do [ "$(cat $R/door.out 2>/dev/null | wc -l)" -gt $n ] && break; sleep 0.05; done
  tail -1 $R/door.out 2>/dev/null;;
front)
  # Which app is in front, and whether the test copy's window sits above any of the owner's.
  python3 -I $T/front.py $(cat $S/pid);;
tmux) env -u TMUX tmux -S $SOCK "$@";;
quit)
  pid=$(cat $S/pid 2>/dev/null)
  [ -n "$pid" ] && { osascript -e "tell application \"$A\" to quit" >/dev/null 2>&1 & }
  # Running agents (the fakes) make it ask "Quit Lostty?": answer by AX, by pid.
  for i in {1..20}; do kill -0 $pid 2>/dev/null || break; $S/../ax $pid press 'Close Wex' >/dev/null 2>&1 || $S/../ax $pid press 'Close Lostty' >/dev/null 2>&1; sleep 0.5; done
  kill -0 $pid 2>/dev/null && echo "STILL RUNNING $pid" || echo "quit $pid"
  [ -S $SOCK ] && env -u TMUX tmux -S $SOCK kill-server 2>/dev/null
  : > $S/pid;;
clean)
  $0 $NAME quit
  grep -qF "$S" $QUEUE 2>/dev/null || echo "| wexkit $NAME | \`rm -rf $S\` | Test copies of the '$NAME' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |" >> $QUEUE
  tmux -L lostty ls -F '#{session_name} #{pane_current_path}' 2>/dev/null | grep -F "$S" && echo "LEFTOVER SESSIONS in the shared server" || echo "clean";;
*) echo "app.sh <name> start|pid|shot|ax|tmux|quit|clean";;
esac
