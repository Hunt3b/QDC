#!/usr/bin/env python3
"""Makes the round-N branch that the installer gives to players: a round without its source code.

    python3 publish_round.py 54            makes the local branch round-54 from HEAD
    python3 publish_round.py 54 --push     and puts it on GitHub, which makes it live for everybody

Run it in the repository, with the finished round committed (and pushed to main as before).
main keeps everything. Only the round-N branch is smaller: no src/, no maps/ (the .map sources;
the maps that are played are in qdc/maps/), no "Build code.bat", and of tools/ only the .bat files,
because the Play, Host and Join files call them. Licence files always stay.

Why: the installer fetches changed files one by one up to 400 files, and the whole round (over
600 MB) above that. Sources were more than a third of the changed files.
"""
import os, re, subprocess, sys, tempfile

def git(*a, **k):
    return subprocess.run(("git",) + a, check=True, stdout=subprocess.PIPE, text=True, **k).stdout.strip()

def for_players(path):
    top = path.split("/")[0]
    if re.search(r"(^|/)(LICEN[CS]E|OFL|COPYING)[^/]*$", path, re.I):
        return True         # what the maps, fonts and sounds were made from has to stay credited
    if top == "tools":
        return path.count("/") == 1 and path.endswith(".bat")
    return top not in ("src", "maps", "Build code.bat")

def main():
    args = [a for a in sys.argv[1:] if a != "--push"]
    if len(args) != 1 or not args[0].isdigit():
        sys.exit(__doc__)
    n, branch = args[0], "round-" + args[0]
    if git("status", "--porcelain", "--untracked-files=no"):
        sys.exit("There are changes that aren't committed.")
    head = git("rev-parse", "HEAD")
    top = "\n".join(git("show", "HEAD:README.md").splitlines()[:5])
    if not re.search(r"\bround %s\b" % n, top):
        sys.exit("The top of README.md doesn't say round %s. The installer reads it there." % n)
    if git("ls-remote", "origin", "refs/heads/" + branch):
        sys.exit(branch + " is on GitHub already.")
    files = [f for f in git("ls-tree", "-r", "-z", "--name-only", "HEAD").split("\0") if f]
    drop = [f for f in files if not for_players(f)]
    kept = set(files) - set(drop)
    # Every tools\x.bat that a kept .bat file calls has to be there.
    for f in sorted(kept):
        if f.endswith(".bat"):
            for t in re.findall(r"tools[\\/][\w.\\/-]+", git("show", "HEAD:" + f)):
                if t.replace("\\", "/") not in kept:
                    sys.exit("%s uses %s, which players wouldn't get." % (f, t))
    with tempfile.TemporaryDirectory() as d:
        env = dict(os.environ, GIT_INDEX_FILE=os.path.join(d, "index"))
        git("read-tree", "HEAD", env=env)
        git("update-index", "--force-remove", "-z", "--stdin", env=env, input="\0".join(drop) + "\0")
        tree = git("write-tree", env=env)
    text = git("log", "-1", "--format=%B") + "\n\nWhat players get: main at %s without the source code.\n" % head[:12]
    commit = git("commit-tree", tree, "-p", head, input=text)
    git("branch", "-f", branch, commit)
    print("%s is %s: %d files, %d left out." % (branch, commit[:12], len(kept), len(drop)))
    if "--push" in sys.argv:
        git("push", "origin", branch)
        print("It is live.")

main()
