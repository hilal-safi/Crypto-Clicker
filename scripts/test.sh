#!/bin/bash
# Tests the game's rules (CryptoClickerKit), on a Mac or Linux:
#
#   scripts/test.sh                    every quick test: the rules, random play, older saves (about a minute)
#   scripts/test.sh balance            and the long simulations: pacing, casino, arcade (about ten minutes)
#   scripts/test.sh report             how a casual player gets on for three weeks, as a table
#   scripts/test.sh report active 60   the same for another kind of player, for 60 days: glance, quick, light,
#                                      short, casual, walker, fast, handsOff, random, sitter or active
#                                      (PlayerProfile says what each one does)
#
# REPORT_DIFFICULTY=easy|hard and REPORT_SEED=2 change the game the report plays. All of it runs an
# optimized build, in which the simulations are about five times as fast.
set -euo pipefail
cd "$(dirname "$0")/../CryptoClickerKit"

# The simulated players' days turn at midnight here, so every machine plays the same games.
export TZ=America/Toronto

# Debug tools are tested too, so DEBUG is set as it is in the app's debug builds.
kit() { swift "$@" -c release -Xswiftc -enable-testing -Xswiftc -DDEBUG; }

case "${1:-quick}" in
  quick)
    kit test ;;
  balance)
    RUN_BALANCE_TESTS=1 kit test ;;
  report)
    kit build --build-tests > /dev/null
    BALANCE_REPORT="${2:-casual}" REPORT_DAYS="${3:-21}" kit test --skip-build --filter BalanceReportTests 2>&1 \
      | sed -n '/^## /,/without buying any/p' ;;
  *)
    sed -n '2,13p' "$0"; exit 1 ;;
esac
