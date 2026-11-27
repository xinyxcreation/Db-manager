import json
import shutil
import subprocess
import socket
import ssl
import time
import urllib.request
import urllib.error

_tunnels = {}

def _ssh_prefix(password=None):
    """Utilise sshpass si un mot de passe est configuré et que l'outil existe."""
    import os
    env = os.environ.copy()
    prefix = []
    if password:
        if not shutil.which("sshpass"):
            raise RuntimeError("Mot de passe renseigné, mais sshpass n'est pas installé. Sur Fedora : sudo dnf install sshpass")
        prefix = ["sshpass", "-e"]
        env["SSHPASS"] = password
    return prefix, env


def check_web_server(url, port=None):
    """Vérifie une URL HTTP(S), en utilisant le port du profil si l'URL n'en précise pas."""
    from urllib.parse import urlsplit, urlunsplit

    url = (url or "").strip()
    if not url.startswith(("http://", "https://")):
        url = "https://" + url
    parsed = urlsplit(url)
    if not parsed.hostname:
        return subprocess.CompletedProcess(
            ["web-check", url], 1, "", "Adresse web invalide : nom d'hôte manquant"
        )

    # Le champ Port des paramètres est utilisé si l'URL ne contient pas déjà :port.
    try:
        explicit_port = parsed.port
    except ValueError as exc:
        return subprocess.CompletedProcess(["web-check", url], 1, "", f"Port invalide : {exc}")
    if explicit_port is None and port:
        netloc = parsed.netloc
        if parsed.username or parsed.password:
            return subprocess.CompletedProcess(
                ["web-check", url], 1, "", "Les identifiants ne doivent pas être intégrés dans l'URL."
            )
        netloc = f"{parsed.hostname}:{int(port)}"
        if ":" in parsed.hostname and not parsed.hostname.startswith("["):
            netloc = f"[{parsed.hostname}]:{int(port)}"
        parsed = parsed._replace(netloc=netloc)
        url = urlunsplit(parsed)

    request = urllib.request.Request(
        url, method="GET", headers={"User-Agent": "DevCenter-Monitor/1.0"}
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            status_text = f"HTTP {response.status} {response.reason}"
            return subprocess.CompletedProcess(
                ["web-check", url], 0,
                f"WEB_STATUS\n{status_text}\nWEB_URL\n{response.geturl()}\n", ""
            )
    except urllib.error.HTTPError as exc:
        # Une réponse 401/403 confirme que le serveur web répond mais protège la ressource.
        code = 0 if exc.code in (401, 403) else 1
        return subprocess.CompletedProcess(
            ["web-check", url], code,
            f"WEB_STATUS\nHTTP {exc.code} {exc.reason}\nWEB_URL\n{url}\n", ""
        )
    except urllib.error.URLError as exc:
        # Diagnostic de disponibilité uniquement : retenter sans validation TLS
        # permet de distinguer un serveur joignable d'un serveur réellement hors ligne.
        reason = getattr(exc, "reason", exc)
        if isinstance(reason, ssl.SSLCertVerificationError):
            try:
                diagnostic_context = ssl._create_unverified_context()
                with urllib.request.urlopen(request, timeout=20, context=diagnostic_context) as response:
                    status_text = f"HTTP {response.status} {response.reason}"
                    return subprocess.CompletedProcess(
                        ["web-check", url], 0,
                        f"WEB_TLS_WARNING\nCERTIFICAT TLS NON VALIDÉ\nWEB_STATUS\n{status_text}\nWEB_URL\n{response.geturl()}\n",
                        ""
                    )
            except urllib.error.HTTPError as http_exc:
                if http_exc.code in (401, 403):
                    return subprocess.CompletedProcess(
                        ["web-check", url], 0,
                        f"WEB_TLS_WARNING\nCERTIFICAT TLS NON VALIDÉ\nWEB_STATUS\nHTTP {http_exc.code} {http_exc.reason}\nWEB_URL\n{url}\n",
                        ""
                    )
                return subprocess.CompletedProcess(
                    ["web-check", url], 1, "", f"WEB_ERROR\\nHTTP {http_exc.code} {http_exc.reason}"
                )
            except Exception as retry_exc:
                return subprocess.CompletedProcess(
                    ["web-check", url], 1, "", f"WEB_ERROR\\n{type(retry_exc).__name__}: {retry_exc}"
                )
        return subprocess.CompletedProcess(
            ["web-check", url], 1, "", f"WEB_ERROR\\n{type(reason).__name__}: {reason}"
        )
    except Exception as exc:
        return subprocess.CompletedProcess(
            ["web-check", url], 1, "", f"WEB_ERROR\\n{type(exc).__name__}: {exc}"
        )


def check_adguard_server(base_url, port=3000, username="", password=""):
    """Interroge l'API AdGuard Home /control/status avec authentification HTTP Basic."""
    import base64
    from urllib.parse import urlsplit, urlunsplit
    base_url = (base_url or "").strip()
    if not base_url.startswith(("http://", "https://")):
        base_url = "http://" + base_url
    parsed = urlsplit(base_url)
    if not parsed.hostname:
        return subprocess.CompletedProcess(["adguard-check", base_url], 1, "", "Adresse AdGuard invalide")
    try:
        explicit_port = parsed.port
    except ValueError as exc:
        return subprocess.CompletedProcess(["adguard-check", base_url], 1, "", f"Port invalide : {exc}")
    if explicit_port is None and port:
        netloc = f"{parsed.hostname}:{int(port)}"
        parsed = parsed._replace(netloc=netloc)
    endpoint = urlunsplit((parsed.scheme, parsed.netloc, parsed.path.rstrip("/") + "/control/status", "", ""))
    token = base64.b64encode(f"{username}:{password}".encode()).decode()
    headers = {"User-Agent":"DevCenter-AdGuard-Monitor/1.0", "Authorization":f"Basic {token}"}
    request = urllib.request.Request(endpoint, headers=headers, method="GET")
    def read_status(context=None):
        with urllib.request.urlopen(request, timeout=15, context=context) as response:
            payload = json.loads(response.read().decode("utf-8", errors="replace"))
            protection = payload.get("protection_enabled")
            running = payload.get("running")
            version = payload.get("version", "")
            state = "Protection active" if protection else "Protection désactivée"
            if running is False:
                state = "Service arrêté"
            return state, version
    try:
        state, version = read_status()
        text = f"ADGUARD_STATUS: {state}" + (f" • v{version}" if version else "")
        return subprocess.CompletedProcess(["adguard-check", endpoint], 0, text, "")
    except urllib.error.HTTPError as exc:
        if exc.code in (401, 403):
            return subprocess.CompletedProcess(
                ["adguard-check", endpoint], 0,
                f"ADGUARD_AUTH_WARNING: Authentification refusée (HTTP {exc.code})",
                ""
            )
        return subprocess.CompletedProcess(["adguard-check", endpoint], 1, "", f"API AdGuard HTTP {exc.code} {exc.reason}")
    except urllib.error.URLError as exc:
        reason = getattr(exc, "reason", exc)
        if isinstance(reason, ssl.SSLCertVerificationError):
            try:
                state, version = read_status(ssl._create_unverified_context())
                text = f"WEB_TLS_WARNING\nADGUARD_STATUS: {state}" + (f" • v{version}" if version else "")
                return subprocess.CompletedProcess(["adguard-check", endpoint], 0, text, "")
            except Exception as retry_exc:
                return subprocess.CompletedProcess(["adguard-check", endpoint], 1, "", f"Erreur API AdGuard après diagnostic TLS : {retry_exc}")
        return subprocess.CompletedProcess(["adguard-check", endpoint], 1, "", f"AdGuard inaccessible : {reason}")
    except Exception as exc:
        return subprocess.CompletedProcess(["adguard-check", endpoint], 1, "", f"Erreur AdGuard : {type(exc).__name__}: {exc}")


def ssh_installed():
    return shutil.which("ssh") is not None

def test(alias, password=None, port=22):
    prefix, env = _ssh_prefix(password)
    return subprocess.run(
        prefix + ["ssh", "-p", str(port), "-o", "BatchMode=" + ("no" if password else "yes"),
         "-o", "ConnectTimeout=8", alias,
         "printf 'Connexion SSH OK\\\\n'; hostname; uptime"],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=18, env=env
    )

def server_overview(alias, password=None, port=22):
    """Retourne un diagnostic système et Docker en lecture seule."""
    command = r"""
printf 'HOSTNAME\n'; hostname
printf 'UPTIME\n'; uptime -p 2>/dev/null || uptime
printf 'LOAD\n'; awk '{print $1 " " $2 " " $3}' /proc/loadavg
printf 'MEMORY\n'; free -h 2>/dev/null | awk 'NR==2 {print $2 "|" $3 "|" $4 "|" $7}'
printf 'DISK\n'; df -hP / | awk 'NR==2 {print $2 "|" $3 "|" $4 "|" $5}'
printf 'DOCKER\n'
if ! command -v docker >/dev/null 2>&1; then
  echo 'ERREUR: Docker non installé ou absent du PATH'
elif ! docker info >/dev/null 2>&1; then
  echo 'ERREUR: Docker inaccessible (service arrêté ou droits insuffisants)'
else
  docker ps -a --format '{{.Names}}|{{.Status}}|{{.Image}}' 2>&1
fi
printf 'COMPOSE\n'
if ! command -v docker >/dev/null 2>&1; then
  echo 'ERREUR: Docker non installé ou absent du PATH'
elif ! docker info >/dev/null 2>&1; then
  echo 'ERREUR: Docker inaccessible (service arrêté ou droits insuffisants)'
else
  docker compose ls --all --format json 2>&1
fi
"""
    prefix, env = _ssh_prefix(password)
    return subprocess.run(
        prefix + ["ssh", "-p", str(port), "-o", "BatchMode=" + ("no" if password else "yes"),
         "-o", "ConnectTimeout=8", alias, command],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=45, env=env
    )

def run_readonly(alias, action):
    commands = {
        "status": "hostname; uptime; df -h /; free -h",
        "docker": "if command -v docker >/dev/null 2>&1; then docker ps --format 'table {{.Names}}\\t{{.Status}}\\t{{.Ports}}'; else echo 'Docker non installé'; fi",
        "compose": "if command -v docker >/dev/null 2>&1; then docker compose ls; else echo 'Docker non installé'; fi"
    }
    if action not in commands:
        raise ValueError("Commande non autorisée.")
    return subprocess.run(
        ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8", alias, commands[action]],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30
    )

def tunnel_status(alias):
    proc = _tunnels.get(alias)
    if proc is None:
        return False
    if proc.poll() is not None:
        _tunnels.pop(alias, None)
        return False
    return True

def open_tunnel(alias, local_port=3307, remote_port=3306, password=None, ssh_port=22):
    """Ouvre un tunnel MariaDB local_port -> VPS:127.0.0.1:remote_port."""
    local_port, remote_port = int(local_port), int(remote_port)
    if not (1 <= local_port <= 65535 and 1 <= remote_port <= 65535):
        raise ValueError("Port invalide.")
    if tunnel_status(alias):
        return "Tunnel déjà ouvert."
    # Vérifie que le port local est disponible avant de lancer SSH.
    with socket.socket() as sock:
        try:
            sock.bind(("127.0.0.1", local_port))
        except OSError:
            raise RuntimeError(f"Le port local {local_port} est déjà utilisé.")
    if not shutil.which("ssh"):
        raise RuntimeError("Le client SSH n'est pas installé.")
    prefix, env = _ssh_prefix(password)
    proc = subprocess.Popen(
        prefix + ["ssh", "-p", str(ssh_port), "-N", "-L", f"127.0.0.1:{local_port}:127.0.0.1:{remote_port}",
         "-o", "ExitOnForwardFailure=yes", "-o", "ServerAliveInterval=30",
         "-o", "ServerAliveCountMax=3", "-o", "ConnectTimeout=10",
         "-o", "BatchMode=" + ("no" if password else "yes"), alias],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env
    )
    _tunnels[alias] = proc
    time.sleep(0.6)
    if proc.poll() is not None:
        _tunnels.pop(alias, None)
        raise RuntimeError("SSH n'a pas pu ouvrir le tunnel. Vérifie l'alias, les clés SSH et le port local.")
    return f"Tunnel actif : 127.0.0.1:{local_port} → {alias}:127.0.0.1:{remote_port}"

def close_tunnel(alias):
    proc = _tunnels.pop(alias, None)
    if proc is None or proc.poll() is not None:
        return "Aucun tunnel actif pour ce profil."
    proc.terminate()
    try:
        proc.wait(timeout=4)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait(timeout=2)
    return "Tunnel fermé."

def close_all_tunnels():
    for alias in list(_tunnels):
        try:
            close_tunnel(alias)
        except Exception:
            pass
