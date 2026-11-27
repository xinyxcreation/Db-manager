import json, shutil, subprocess
from datetime import datetime
from pathlib import Path

def run(args, cwd=None, timeout=60):
    return subprocess.run(args, cwd=cwd, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)

def tools():
    return {x: shutil.which(x) for x in ("git", "gh")}

def user():
    p = run(["gh", "api", "user", "--jq", ".login"], timeout=20)
    return p.stdout.strip() if p.returncode == 0 else ""

def repos():
    p = run(["gh", "repo", "list", "--limit", "200", "--json", "nameWithOwner,name,visibility,url"])
    if p.returncode: raise RuntimeError(p.stdout)
    return json.loads(p.stdout)

def clone(full_name, base):
    target = Path(base).expanduser() / full_name.split("/")[-1]
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists(): raise RuntimeError(f"Le dossier existe déjà : {target}")
    p = run(["gh", "repo", "clone", full_name, str(target)], timeout=300)
    if p.returncode: raise RuntimeError(p.stdout)
    return str(target), p.stdout

def sync_to_pc(path):
    repo = Path(path).expanduser()
    if not (repo / ".git").exists(): raise RuntimeError("Dépôt Git local introuvable.")
    p = run(["git", "fetch", "origin"], repo)
    if p.returncode: raise RuntimeError(p.stdout)
    branch = run(["git", "branch", "--show-current"], repo).stdout.strip()
    upstream = run(["git", "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"], repo)
    if not branch or upstream.returncode: raise RuntimeError("Branche locale sans branche distante associée.")
    p = run(["git", "pull", "--rebase", "--autostash", "origin", branch], repo, 300)
    if p.returncode: raise RuntimeError(p.stdout + "\nConflit possible : les changements locaux sont conservés, résolution manuelle nécessaire.")
    return p.stdout or "Déjà synchronisé."

def replace_pc(path, backup_root):
    repo = Path(path).expanduser()
    if not (repo / ".git").exists(): raise RuntimeError("Dépôt Git local introuvable.")
    backup_root = Path(backup_root).expanduser()
    backup_root.mkdir(parents=True, exist_ok=True)
    backup = backup_root / (repo.name + "-" + datetime.now().strftime("%Y%m%d-%H%M%S"))
    shutil.copytree(repo, backup, symlinks=True)
    p = run(["git", "fetch", "origin"], repo)
    if p.returncode: raise RuntimeError(f"Sauvegarde : {backup}\n{p.stdout}")
    branch = run(["git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD"], repo).stdout.strip()
    branch = branch.removeprefix("origin/") if branch else "main"
    p = run(["git", "reset", "--hard", "origin/" + branch], repo)
    if p.returncode: raise RuntimeError(f"Sauvegarde : {backup}\n{p.stdout}")
    p = run(["git", "clean", "-fd"], repo)
    if p.returncode: raise RuntimeError(f"Sauvegarde : {backup}\n{p.stdout}")
    return f"PC remplacé par origin/{branch}\nSauvegarde : {backup}\n{p.stdout}"

def replace_github(path):
    repo = Path(path).expanduser()
    if not (repo / ".git").exists(): raise RuntimeError("Dépôt Git local introuvable.")
    branch = run(["git", "branch", "--show-current"], repo).stdout.strip()
    if not branch: raise RuntimeError("Aucune branche locale active.")
    p = run(["git", "add", "-A"], repo)
    if p.returncode: raise RuntimeError(p.stdout)
    staged = run(["git", "diff", "--cached", "--quiet"], repo)
    if staged.returncode == 1:
        p = run(["git", "commit", "-m", "DevCenter sync " + datetime.now().strftime("%Y-%m-%d %H:%M")], repo)
        if p.returncode: raise RuntimeError(p.stdout)
    p = run(["git", "fetch", "origin"], repo)
    if p.returncode: raise RuntimeError(p.stdout)
    remote = run(["git", "rev-parse", "refs/remotes/origin/" + branch], repo)
    if remote.returncode: raise RuntimeError("Branche distante absente : origin/" + branch)
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    backup = "devcenter-backup/" + branch + "-" + stamp
    p = run(["git", "push", "origin", "refs/remotes/origin/" + branch + ":refs/heads/" + backup], repo, 300)
    if p.returncode: raise RuntimeError("Sauvegarde distante impossible, aucun remplacement effectué.\n" + p.stdout)
    p = run(["git", "push", "--force-with-lease=refs/heads/" + branch + ":" + remote.stdout.strip(), "origin", "HEAD:refs/heads/" + branch], repo, 300)
    if p.returncode: raise RuntimeError("Sauvegarde distante créée : " + backup + "\n" + p.stdout)
    return "GitHub remplacé par la version locale.\nSauvegarde distante : " + backup + "\n" + p.stdout
