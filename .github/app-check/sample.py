"""Copies the sample game, moving its clock to now: python3 sample.py from.json to.json"""
import json, sys, time

game = json.load(open(sys.argv[1]))
now = time.time() - 978_307_200  # The save counts seconds from 2001.
shift = now - game["lastUpdate"]
for key in ("lastUpdate", "runStart", "created"):
    game[key] += shift
game.pop("incomeHistory", None)
json.dump(game, open(sys.argv[2], "w"))
