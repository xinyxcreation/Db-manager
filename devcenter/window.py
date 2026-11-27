import json, shutil, sys, re, traceback, datetime
from pathlib import Path
from PySide6.QtCore import Qt, QProcess, QTimer, QUrl, QObject, QRunnable, QThreadPool, Signal
from PySide6.QtGui import QDesktopServices, QIcon, QPixmap, QPainter, QPen, QFont, QColor, QClipboard
from PySide6.QtWidgets import (QApplication, QMainWindow, QWidget, QHBoxLayout, QVBoxLayout, QLabel, QPushButton,
    QStackedWidget, QTextEdit, QFrame, QMessageBox, QComboBox, QLineEdit, QTableWidget,
    QTableWidgetItem, QListWidget, QListWidgetItem, QGridLayout, QSizePolicy, QHeaderView, QInputDialog, QDialog, QDialogButtonBox, QTabWidget, QProgressBar, QScrollArea, QAbstractItemView, QAbstractScrollArea, QFileDialog)
from .process_manager import ProcessManager
from . import github_module, servers_module

ROOT = Path(__file__).resolve().parent.parent
CFG = ROOT / "config" / "settings.json"
VERSION_FILE = ROOT / "version.txt"
ERROR_HISTORY_FILE = ROOT / "data" / "errors.jsonl"

def app_version():
    try:
        return VERSION_FILE.read_text(encoding="utf-8").strip() or "version inconnue"
    except OSError:
        return "version inconnue"
def read_config():
    try: return json.loads(CFG.read_text())
    except Exception: return {"github_dir":"~/GitHub","ssh_profiles":[{"label":"OVH","alias":"ovh"},{"label":"PWA","alias":"pwa"}]}
def write_config(data):
    CFG.parent.mkdir(parents=True, exist_ok=True)
    CFG.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")

ITEMS = [("dashboard","Tableau de bord"),("github","GitHub"),
("database","Bases de données"),("servers","Serveurs"),("audible","Audible"),
("sites","Sites & Accès"),("history","Historique"),("maintenance","Maintenance"),("settings","Paramètres")]
INFO = {
"dashboard":("Vue d'ensemble","État général de DevCenter."),
"development":("Développement","Lancement et suivi des environnements locaux."),
"github":("Gestion GitHub","Comptes, dépôts, clonage et synchronisation."),
"database":("Bases de données","Gestionnaire MariaDB à intégrer."),
"servers":("Gestion des serveurs","Serveurs Linux, web, NAS et équipements réseau."),
"audible":("Bibliothèque Audible","Comptes, scan et extraction M4B."),
"scripts":("Scripts","Centralisation des scripts Bash et Python."),
"sites":("Sites & Accès","Accès rapides vers tes services en ligne."),
"history":("Historique","Journaux des opérations."),
"maintenance":("Installation et maintenance","Diagnostic et réparation de DevCenter."),
"settings":("Configuration","Chemins, comptes et serveurs.")}

class VPSWorkerSignals(QObject):
    finished = Signal(str, object, str)

class VPSWorker(QRunnable):
    def __init__(self, alias, target=None, password=None, port=22, username=""):
        super().__init__()
        self.alias = alias
        self.target = target or alias
        self.password = password
        self.username = username or ""
        self.port = int(port or 22)
        self.server_type = "Linux / SSH"
        self.url = None
        self.signals = VPSWorkerSignals()

    def run(self):
        try:
            if self.server_type == "Serveur web":
                result = servers_module.check_web_server(self.target, self.port)
            elif self.server_type == "AdGuard Home":
                result = servers_module.check_adguard_server(self.target, self.port, self.username, self.password)
            else:
                result = servers_module.server_overview(self.target, password=self.password, port=self.port)
            self.signals.finished.emit(self.alias, result, "")
        except Exception as exc:
            self.signals.finished.emit(self.alias, None, str(exc))

class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("DevCenter")
        self.setWindowIcon(self.create_app_icon())
        self.resize(1320, 860); self.setMinimumSize(1080, 700)
        self.manager = ProcessManager(self)
        self.manager.output.connect(self.log); self.manager.state_changed.connect(self.statusBar().showMessage)
        self.cfg = read_config(); self.pages = {}; self.page_scrolls = {}; self.nav = {}; self.repos = []
        self.vps_pool = QThreadPool.globalInstance(); self.vps_workers = {}; self.vps_results = {}; self.vps_refreshing = False
        self.build(); self.show_page("dashboard")
        self._previous_excepthook = sys.excepthook
        sys.excepthook = self.handle_uncaught_exception
        self.log(f"DevCenter {app_version()} prêt.")
        self.vps_timer = QTimer(self); self.vps_timer.setInterval(60000); self.vps_timer.timeout.connect(self.refresh_all_vps); self.vps_timer.start()
        QTimer.singleShot(1200, self.refresh_all_vps)
        # Afficher la demande après l’apparition effective de la fenêtre principale.
        QTimer.singleShot(700, lambda: self.check_github(prompt_login=True))

    def create_app_icon(self):
        pixmap = QPixmap(64, 64)
        pixmap.fill(Qt.GlobalColor.transparent)
        painter = QPainter(pixmap)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        painter.setBrush(QColor("#FFB52E"))
        painter.setPen(Qt.PenStyle.NoPen)
        painter.drawEllipse(2, 2, 60, 60)
        painter.setPen(QPen(QColor("#FFFFFF")))
        font = QFont("Noto Sans", 18, QFont.Weight.Bold)
        painter.setFont(font)
        painter.drawText(pixmap.rect(), Qt.AlignmentFlag.AlignCenter, "DC")
        painter.end()
        return QIcon(pixmap)

    def build(self):
        central=QWidget(); outer=QHBoxLayout(central); outer.setContentsMargins(0,0,0,0); outer.setSpacing(0)
        sidebox=QFrame(); sidebox.setObjectName("sidebar"); sidebox.setFixedWidth(240)
        side=QVBoxLayout(sidebox); side.setContentsMargins(18,22,18,18)
        brand=QLabel("<span style='color:#FF7F00'>DEV</span><span style='color:#FFFFFF'>CENTER</span>"); brand.setTextFormat(Qt.TextFormat.RichText); brand.setObjectName("brand"); side.addWidget(brand)
        sub=QLabel("ENVIRONNEMENT DE TRAVAIL"); sub.setObjectName("muted"); side.addWidget(sub); side.addSpacing(16)
        for key,label in ITEMS:
            b=QPushButton(label); b.setObjectName("nav"); b.clicked.connect(lambda checked=False,k=key:self.show_page(k)); self.nav[key]=b; side.addWidget(b)
        side.addStretch()
        body=QWidget(); lay=QVBoxLayout(body); lay.setContentsMargins(25,20,25,16)
        head=QHBoxLayout(); self.title=QLabel("Tableau de bord"); self.title.setObjectName("title"); head.addWidget(self.title); head.addStretch()
        st=QLabel("SYSTÈME PRÊT"); st.setObjectName("status"); head.addWidget(st); lay.addLayout(head)
        self.stack=QStackedWidget(); lay.addWidget(self.stack,1)
        for key,label in ITEMS:
            page=QWidget(); pl=QVBoxLayout(page); pl.setContentsMargins(0,12,0,0); pl.setSpacing(9)
            h,d=INFO[key]; a=QLabel(h); a.setObjectName("heading"); b=QLabel(d); b.setObjectName("muted"); b.setWordWrap(True); pl.addWidget(a); pl.addWidget(b)
            if key=="github": self.github_ui(pl)
            elif key=="servers": self.servers_ui(pl)
            elif key=="audible": self.audible_ui(pl)
            elif key=="sites":
                self.render_sites_page(pl)
            elif key=="history":
                history_toolbar = QHBoxLayout()
                refresh_history = QPushButton("Actualiser")
                refresh_history.clicked.connect(self.refresh_error_history)
                clear_history = QPushButton("Effacer l'historique des anomalies")
                clear_history.clicked.connect(self.clear_error_history)
                history_toolbar.addWidget(refresh_history); history_toolbar.addStretch(); history_toolbar.addWidget(clear_history)
                pl.addLayout(history_toolbar)
                self.history_view = QTextEdit(); self.history_view.setReadOnly(True)
                self.history_view.setMinimumHeight(300)
                self.history_view.setStyleSheet("QTextEdit{background:#0B0F14;border:1px solid #354252;border-radius:8px;color:#E8EDF3;font-family:monospace;font-size:9pt;padding:8px;}")
                pl.addWidget(self.history_view, 1)
                self.refresh_error_history()
            elif key=="dashboard":
                row=QHBoxLayout()
                row.addWidget(self.card("GITHUB","git + gh","Gestion des dépôts"))
                row.addWidget(self.card("SERVEURS",str(len(self.cfg.get("ssh_profiles",[]))),"Équipements configurés"))
                row.addWidget(self.card("PROCESSUS","QProcess","Journal centralisé"))
                pl.addLayout(row)
                dash_title=QLabel("Erreurs à traiter"); dash_title.setObjectName("heading"); pl.addWidget(dash_title)
                self.dashboard_errors=QListWidget()
                self.dashboard_errors.setMinimumHeight(90)
                self.dashboard_errors.setStyleSheet("QListWidget{background:#171D25;border:1px solid #354252;border-radius:8px;padding:6px;color:#FF7777;} QListWidget::item{padding:9px;border-bottom:1px solid #354252;} QListWidget::item:hover{background:#2B3542;}")
                self.dashboard_errors.itemClicked.connect(self.open_dashboard_error)
                pl.addWidget(self.dashboard_errors,1)
                self.refresh_dashboard_servers()
            elif key=="maintenance":
                pl.addWidget(self.card("INSTALLATION","Automatisée","Environnement Python et raccourci KDE."))
                btn=QPushButton("Lancer le diagnostic"); btn.clicked.connect(lambda:self.maintenance("--diagnose")); pl.addWidget(btn)
                fix=QPushButton("Réparer les dépendances"); fix.clicked.connect(lambda:self.maintenance("--repair")); pl.addWidget(fix)
            elif key=="settings":
                github_frame = QFrame(); github_frame.setObjectName("card"); github_layout = QVBoxLayout(github_frame)
                github_title = QLabel("GitHub"); github_title.setObjectName("heading"); github_layout.addWidget(github_title)
                github_path_row = QHBoxLayout(); github_path_row.addWidget(QLabel("Dossier local"))
                self.settings_github_dir = QLineEdit(self.cfg.get("github_dir", "~/GitHub"))
                github_path_row.addWidget(self.settings_github_dir, 1)
                save_github_path = QPushButton("Enregistrer le chemin"); save_github_path.clicked.connect(self.save_settings_github_path)
                github_path_row.addWidget(save_github_path); github_layout.addLayout(github_path_row)
                self.settings_gh_status = QLabel("État de connexion non vérifié"); self.settings_gh_status.setObjectName("muted")
                github_layout.addWidget(self.settings_gh_status)
                github_auth_row = QHBoxLayout()
                auth_btn = QPushButton("Se connecter / ajouter un compte"); auth_btn.clicked.connect(self.login_github)
                auth_refresh = QPushButton("Vérifier la connexion"); auth_refresh.clicked.connect(lambda: self.check_github(prompt_login=False))
                github_auth_row.addWidget(auth_btn); github_auth_row.addWidget(auth_refresh); github_layout.addLayout(github_auth_row)
                pl.addWidget(github_frame)
                sites_title = QLabel("Sites & Accès")
                sites_title.setObjectName("heading")
                pl.addWidget(sites_title)
                sites_help = QLabel("Gère les raccourcis et les identifiants associés. Les mots de passe sont stockés dans le trousseau sécurisé du bureau, pas dans settings.json.")
                sites_help.setObjectName("muted"); sites_help.setWordWrap(True); pl.addWidget(sites_help)
                self.settings_sites_table = QTableWidget(0,4)
                self.settings_sites_table.setHorizontalHeaderLabels(["Nom","URL","Identifiant","Mot de passe"])
                self.settings_sites_table.horizontalHeader().setSectionResizeMode(0,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_sites_table.horizontalHeader().setSectionResizeMode(1,QHeaderView.ResizeMode.Stretch)
                self.settings_sites_table.horizontalHeader().setSectionResizeMode(2,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_sites_table.horizontalHeader().setSectionResizeMode(3,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_sites_table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
                self.settings_sites_table.setEditTriggers(QAbstractItemView.EditTrigger.DoubleClicked | QAbstractItemView.EditTrigger.EditKeyPressed | QAbstractItemView.EditTrigger.AnyKeyPressed)
                self.settings_sites_table.setMinimumHeight(125)
                self.settings_sites_table.setSizeAdjustPolicy(QAbstractScrollArea.SizeAdjustPolicy.AdjustToContents)
                pl.addWidget(self.settings_sites_table)
                site_buttons = QHBoxLayout()
                add_site = QPushButton("Ajouter un site"); add_site.clicked.connect(self.add_site_profile)
                delete_site = QPushButton("Supprimer le site sélectionné"); delete_site.clicked.connect(self.delete_site_profile)
                save_site = QPushButton("Enregistrer les sites"); save_site.clicked.connect(self.save_site_profiles)
                site_buttons.addWidget(add_site); site_buttons.addWidget(delete_site); site_buttons.addStretch(); site_buttons.addWidget(save_site)
                pl.addLayout(site_buttons)
                self.load_site_profiles_table()
                servers_title = QLabel("Serveurs")
                servers_title.setObjectName("heading")
                pl.addWidget(servers_title)
                servers_help = QLabel("Gère ici tous tes équipements : VPS, serveurs web, NAS Synology et autres. Les identifiants sont conservés dans le trousseau sécurisé du bureau lorsque celui-ci est disponible.")
                servers_help.setObjectName("muted"); servers_help.setWordWrap(True); pl.addWidget(servers_help)
                self.settings_servers_table = QTableWidget(0,6)
                self.settings_servers_table.setHorizontalHeaderLabels(["Nom / alias","Adresse IP ou hôte","Type","Identifiant","Mot de passe","Port"])
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(0,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(1,QHeaderView.ResizeMode.Stretch)
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(2,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(3,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(4,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_servers_table.horizontalHeader().setSectionResizeMode(5,QHeaderView.ResizeMode.ResizeToContents)
                self.settings_servers_table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
                self.settings_servers_table.setEditTriggers(QAbstractItemView.EditTrigger.DoubleClicked | QAbstractItemView.EditTrigger.EditKeyPressed | QAbstractItemView.EditTrigger.AnyKeyPressed)
                self.settings_servers_table.setMinimumHeight(170)
                self.settings_servers_table.setSizeAdjustPolicy(QAbstractScrollArea.SizeAdjustPolicy.AdjustToContents)
                pl.addWidget(self.settings_servers_table)
                server_buttons = QHBoxLayout()
                add_server = QPushButton("Ajouter un serveur"); add_server.clicked.connect(self.add_server_profile)
                delete_server = QPushButton("Supprimer le serveur sélectionné"); delete_server.clicked.connect(self.delete_server_profile)
                save_servers = QPushButton("Enregistrer"); save_servers.clicked.connect(self.save_server_profiles)
                server_buttons.addWidget(add_server); server_buttons.addWidget(delete_server); server_buttons.addStretch(); server_buttons.addWidget(save_servers)
                pl.addLayout(server_buttons)
                self.load_server_profiles_table()
            else: pl.addWidget(self.card("MODULE EN PRÉPARATION","Structure prête","Intégration progressive des scripts existants."))
            pl.addStretch()
            self.pages[key] = page
            page_scroll = QScrollArea()
            page_scroll.setWidgetResizable(True)
            page_scroll.setFrameShape(QFrame.Shape.NoFrame)
            page_scroll.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAsNeeded)
            page_scroll.setVerticalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAsNeeded)
            page_scroll.setWidget(page)
            self.page_scrolls[key] = page_scroll
            self.stack.addWidget(page_scroll)
        loghead=QHBoxLayout(); lbl=QLabel("JOURNAL D'ACTIVITÉ"); lbl.setObjectName("muted"); loghead.addWidget(lbl); loghead.addStretch()
        clear=QPushButton("Effacer"); clear.clicked.connect(lambda:self.console.clear()); loghead.addWidget(clear); lay.addLayout(loghead)
        self.console=QTextEdit(); self.console.setObjectName("console"); self.console.setReadOnly(True); self.console.setFixedHeight(140); lay.addWidget(self.console)
        outer.addWidget(sidebox); outer.addWidget(body,1); self.setCentralWidget(central); self.setStyleSheet(STYLE)

    def card(self, title, value, detail):
        f=QFrame(); f.setObjectName("card"); v=QVBoxLayout(f)
        for txt,obj in [(title,"muted"),(value,"accent"),(detail,"muted")]:
            l=QLabel(txt); l.setObjectName(obj); l.setWordWrap(True); v.addWidget(l)
        return f

    def github_ui(self, lay):
        top=QHBoxLayout(); self.gh_state=QLabel("État GitHub non vérifié"); self.gh_state.setObjectName("muted"); top.addWidget(self.gh_state); top.addStretch()
        for text,fn in [("Vérifier",self.check_github),("Connexion / ajouter",self.login_github),("Changer de compte",self.switch_account)]:
            b=QPushButton(text); b.clicked.connect(fn); top.addWidget(b)
        lay.addLayout(top)
        pathrow=QHBoxLayout(); pathrow.addWidget(QLabel("Dossier local"))
        self.gh_path=QLineEdit(self.cfg.get("github_dir","~/GitHub")); pathrow.addWidget(self.gh_path,1)
        save=QPushButton("Enregistrer"); save.clicked.connect(self.save_path); pathrow.addWidget(save); lay.addLayout(pathrow)

        self.github_tabs=QTabWidget()
        # Vue des dépôts distants GitHub
        remote_page=QWidget(); remote_lay=QVBoxLayout(remote_page); remote_lay.setContentsMargins(4,8,4,4)
        self.repo_table=QTableWidget(0,5); self.repo_table.setHorizontalHeaderLabels(["Dépôt GitHub","Visibilité","URL","Présence sur le PC","Dossier local"])
        self.repo_table.horizontalHeader().setSectionResizeMode(0,QHeaderView.ResizeMode.ResizeToContents)
        self.repo_table.horizontalHeader().setSectionResizeMode(1,QHeaderView.ResizeMode.ResizeToContents)
        self.repo_table.horizontalHeader().setSectionResizeMode(2,QHeaderView.ResizeMode.Stretch)
        self.repo_table.horizontalHeader().setSectionResizeMode(3,QHeaderView.ResizeMode.ResizeToContents)
        self.repo_table.horizontalHeader().setSectionResizeMode(4,QHeaderView.ResizeMode.Stretch)
        self.repo_table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows); self.repo_table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        remote_lay.addWidget(self.repo_table,1)
        row=QHBoxLayout()
        for text,fn in [("Actualiser GitHub + PC",self.refresh_repos),("Cloner",self.clone_repo),("Synchroniser GitHub → PC",self.sync_repo),("Remplacer PC par GitHub",self.replace_pc),("Remplacer GitHub par PC",self.replace_remote)]:
            b=QPushButton(text); b.clicked.connect(fn); row.addWidget(b)
        remote_lay.addLayout(row)
        note=QLabel("Synchroniser utilise pull --rebase. Les deux actions Remplacer demandent confirmation et créent une sauvegarde avant modification."); note.setObjectName("muted"); note.setWordWrap(True); remote_lay.addWidget(note)

        # Vue indépendante des dossiers réellement présents sur le PC
        local_page=QWidget(); local_lay=QVBoxLayout(local_page); local_lay.setContentsMargins(4,8,4,4)
        self.local_summary=QLabel("Dossiers présents dans le dossier local configuré."); self.local_summary.setObjectName("muted")
        local_lay.addWidget(self.local_summary)
        self.local_table=QTableWidget(0,6)
        self.local_table.setHorizontalHeaderLabels(["Dossier local","Type","Branche Git","Dépôt GitHub lié","Synchronisation","Chemin"])
        self.local_table.horizontalHeader().setSectionResizeMode(0,QHeaderView.ResizeMode.ResizeToContents)
        self.local_table.horizontalHeader().setSectionResizeMode(1,QHeaderView.ResizeMode.ResizeToContents)
        self.local_table.horizontalHeader().setSectionResizeMode(2,QHeaderView.ResizeMode.ResizeToContents)
        self.local_table.horizontalHeader().setSectionResizeMode(3,QHeaderView.ResizeMode.ResizeToContents)
        self.local_table.horizontalHeader().setSectionResizeMode(4,QHeaderView.ResizeMode.ResizeToContents)
        self.local_table.horizontalHeader().setSectionResizeMode(5,QHeaderView.ResizeMode.Stretch)
        self.local_table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
        self.local_table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        self.local_table.setSelectionMode(QTableWidget.SelectionMode.SingleSelection)
        local_lay.addWidget(self.local_table,1)
        local_buttons=QHBoxLayout()
        for text,fn in [("Actualiser les dossiers",self.refresh_local_folders),("Actualiser aussi GitHub",self.refresh_repos),("Ouvrir le dossier",self.open_local_folder),("Ouvrir dans un terminal",self.terminal_local_folder),("État Git",self.local_git_status)]:
            b=QPushButton(text); b.clicked.connect(fn); local_buttons.addWidget(b)
        local_lay.addLayout(local_buttons)
        local_note=QLabel("La liaison est détectée par l'URL origin de Git. Les indications « à envoyer / à récupérer » reposent sur le dernier fetch ; elles ne lancent pas de synchronisation.")
        local_note.setObjectName("muted"); local_note.setWordWrap(True); local_lay.addWidget(local_note)

        self.github_tabs.addTab(remote_page,"Dépôts GitHub")
        self.github_tabs.addTab(local_page,"Dossiers locaux")
        self.github_tabs.currentChanged.connect(lambda index: (self.refresh_repos() if not getattr(self, "repos", []) else self.refresh_local_folders()) if index == 1 else None)
        lay.addWidget(self.github_tabs,1)

    def local_root(self):
        return Path(self.gh_path.text().strip() or "~/GitHub").expanduser()

    def refresh_local_folders(self):
        root = self.local_root()
        self.local_table.setRowCount(0)
        if not root.exists():
            self.local_summary.setText(f"Le dossier n'existe pas : {root}")
            self.log(f"[Local] Dossier introuvable : {root}")
            return
        if not root.is_dir():
            self.local_summary.setText(f"Le chemin n'est pas un dossier : {root}")
            return
        try:
            folders = sorted((p for p in root.iterdir() if p.is_dir() and not p.name.startswith(".")), key=lambda p: p.name.casefold())
        except OSError as e:
            self.local_summary.setText(f"Impossible de lire le dossier : {e}")
            return
        self.local_folders = folders
        remote_repos = getattr(self, "repos", [])
        self.local_table.setRowCount(len(folders))
        for row, folder in enumerate(folders):
            info = self.local_git_info(folder)
            linked_repo = next((repo for repo in remote_repos
                if info["remote"] and self.normalize_git_url(repo.get("url", "")) == self.normalize_git_url(info["remote"])), None)
            repo_name = linked_repo.get("nameWithOwner", "") if linked_repo else (
                info["remote"] if info["remote"] else "Aucun dépôt distant"
            )
            values = [
                folder.name,
                "Dépôt Git" if info["is_git"] else "Dossier simple",
                info["branch"],
                repo_name,
                info["sync"],
                str(folder)
            ]
            for col, value in enumerate(values):
                self.local_table.setItem(row, col, QTableWidgetItem(value))
        self.local_summary.setText(f"{len(folders)} dossier(s) local(aux) dans {root} • correspondance avec GitHub selon l'URL origin")
        self.log(f"[Local] {len(folders)} dossiers locaux recensés et analysés.")

    def selected_local_folder(self):
        row = self.local_table.currentRow()
        folders = getattr(self, "local_folders", [])
        if row < 0 or row >= len(folders):
            QMessageBox.information(self, "Dossiers locaux", "Sélectionne un dossier dans la liste.")
            return None
        return folders[row]

    def open_local_folder(self):
        folder = self.selected_local_folder()
        if folder:
            QDesktopServices.openUrl(QUrl.fromLocalFile(str(folder)))

    def terminal_local_folder(self):
        folder = self.selected_local_folder()
        if not folder:
            return
        if not shutil.which("konsole"):
            QMessageBox.warning(self, "Terminal", "Konsole est introuvable.")
            return
        QProcess.startDetached("konsole", ["--workdir", str(folder)])

    def local_git_status(self):
        folder = self.selected_local_folder()
        if not folder:
            return
        if not (folder / ".git").exists():
            QMessageBox.information(self, "État Git", "Ce dossier n'est pas un dépôt Git.")
            return
        try:
            result = github_module.run(["git", "-C", str(folder), "status", "--short", "--branch"], timeout=15)
            self.log(f"[Git local] {folder.name}\\n{result.stdout}")
            QMessageBox.information(self, "État Git — " + folder.name, result.stdout.strip() or "Aucune modification.")
        except Exception as e:
            QMessageBox.warning(self, "État Git", str(e))

    def check_github(self, prompt_login=False):
        missing=[k for k,v in github_module.tools().items() if not v]
        if missing:
            message = "Outils manquants : " + ", ".join(missing)
            self.gh_state.setText(message)
            if hasattr(self, "settings_gh_status"):
                self.settings_gh_status.setText(message)
            self.log("[GitHub] Installer avec : sudo dnf install git gh")
            return
        user=github_module.user()
        if user:
            message = "Compte GitHub connecté : " + user
            self.gh_state.setText("Connecté : " + user)
        else:
            message = "Aucun compte GitHub connecté."
            self.gh_state.setText("Connexion gh requise")
        if hasattr(self, "settings_gh_status"):
            self.settings_gh_status.setText(message)
        self.log("[GitHub] " + message)
        if prompt_login and not user:
            answer = QMessageBox.question(
                self, "Connexion GitHub",
                "Aucun compte GitHub n'est actuellement connecté.\n\nSouhaites-tu te connecter maintenant ?",
                QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No,
                QMessageBox.StandardButton.Yes
            )
            if answer == QMessageBox.StandardButton.Yes:
                self.login_github()

    def login_github(self):
        """Authentification GitHub entièrement pilotée depuis l'interface française."""
        if not shutil.which("gh"):
            QMessageBox.warning(self, "GitHub", "GitHub CLI (gh) n'est pas installé.\n\nInstalle-le avec : sudo dnf install gh")
            return

        if getattr(self, "_gh_login_process", None) and self._gh_login_process.state() != QProcess.ProcessState.NotRunning:
            QMessageBox.information(self, "GitHub", "Une procédure de connexion est déjà en cours.")
            return

        self._gh_login_buffer = ""
        self._gh_login_code = ""
        self._gh_login_url = "https://github.com/login/device"
        self._gh_login_dialog = QDialog(self)
        self._gh_login_dialog.setWindowTitle("Connexion à GitHub")
        self._gh_login_dialog.setMinimumWidth(470)
        dialog_layout = QVBoxLayout(self._gh_login_dialog)
        intro = QLabel("DevCenter attend la validation de ton compte GitHub dans le navigateur.")
        intro.setWordWrap(True)
        dialog_layout.addWidget(intro)
        self._gh_code_label = QLabel("Récupération du code de connexion…")
        self._gh_code_label.setObjectName("accent")
        self._gh_code_label.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self._gh_code_label.setStyleSheet("font-size: 24px; font-weight: 700; letter-spacing: 2px;")
        dialog_layout.addWidget(self._gh_code_label)
        help_label = QLabel("Si le navigateur ne s'ouvre pas, utilise le bouton ci-dessous. Le code est temporaire et ne doit être communiqué à personne.")
        help_label.setWordWrap(True)
        dialog_layout.addWidget(help_label)
        buttons = QDialogButtonBox()
        self._gh_copy_button = buttons.addButton("Copier le code", QDialogButtonBox.ButtonRole.ActionRole)
        self._gh_copy_button.setEnabled(False)
        self._gh_open_button = buttons.addButton("Ouvrir GitHub", QDialogButtonBox.ButtonRole.ActionRole)
        self._gh_close_button = buttons.addButton("Fermer", QDialogButtonBox.ButtonRole.RejectRole)
        self._gh_copy_button.clicked.connect(self.copy_github_code)
        self._gh_open_button.clicked.connect(lambda: QDesktopServices.openUrl(QUrl(self._gh_login_url)))
        self._gh_close_button.clicked.connect(self._gh_login_dialog.reject)
        dialog_layout.addWidget(buttons)
        self._gh_login_dialog.show()

        process = QProcess(self)
        process.setProcessChannelMode(QProcess.ProcessChannelMode.MergedChannels)
        process.readyReadStandardOutput.connect(self._read_github_login_output)
        process.finished.connect(self._github_login_finished)
        process.errorOccurred.connect(self._github_login_error)
        self._gh_login_process = process
        self.log("[GitHub] Démarrage de l'authentification sécurisée par navigateur (HTTPS).")
        process.start("gh", ["auth", "login", "--hostname", "github.com", "--git-protocol", "https", "--web"])

    def _read_github_login_output(self):
        process = self._gh_login_process
        chunk = bytes(process.readAllStandardOutput()).decode("utf-8", errors="replace")
        if not chunk:
            return
        self._gh_login_buffer += chunk
        self.log("[GitHub] " + chunk.strip())
        url_match = re.search(r"https://github\\.com/login/device", self._gh_login_buffer)
        if url_match:
            self._gh_login_url = url_match.group(0)
        code_match = re.search(r"(?<![A-Z0-9])([A-Z0-9]{4}-[A-Z0-9]{4})(?![A-Z0-9])", self._gh_login_buffer)
        if code_match:
            code = code_match.group(1)
            if code != self._gh_login_code:
                self._gh_login_code = code
                self._gh_code_label.setText(code)
                self._gh_copy_button.setEnabled(True)
                QDesktopServices.openUrl(QUrl(self._gh_login_url))
                self.log("[GitHub] Code temporaire reçu. Page de validation ouverte dans le navigateur.")
        # gh attend normalement Entrée avant d'ouvrir l'URL : on valide cette étape automatiquement.
        if "Press Enter" in self._gh_login_buffer or "Appuyez sur Entrée" in self._gh_login_buffer:
            if not getattr(self, "_gh_login_enter_sent", False):
                self._gh_login_enter_sent = True
                process.write(b"\\n")

    def copy_github_code(self):
        if self._gh_login_code:
            from PySide6.QtWidgets import QApplication
            QApplication.clipboard().setText(self._gh_login_code)
            self._gh_copy_button.setText("Code copié")

    def _github_login_finished(self, exit_code, exit_status):
        self._gh_login_enter_sent = False
        self.check_github(prompt_login=False)
        user = github_module.user()
        if exit_code == 0 and user:
            self.log("[GitHub] Connexion réussie : " + user)
            if hasattr(self, "_gh_login_dialog"):
                self._gh_login_dialog.accept()
            QMessageBox.information(self, "GitHub", "Connexion réussie.\n\nCompte connecté : " + user)
            self.refresh_repos()
        else:
            details = self._gh_login_buffer.strip() or "Aucun détail fourni par GitHub CLI."
            self.log("[GitHub] Échec ou procédure interrompue.")
            if hasattr(self, "_gh_login_dialog") and self._gh_login_dialog.isVisible():
                QMessageBox.warning(self._gh_login_dialog, "Connexion GitHub", "La connexion n'a pas abouti.\n\n" + details[-1800:])

    def _github_login_error(self, error):
        self.log("[GitHub] Erreur de lancement : " + str(error))
        QMessageBox.critical(self, "GitHub", "Impossible de lancer GitHub CLI (gh). Vérifie son installation.")

    def switch_account(self):
        name,ok=QInputDialog.getText(self,"Compte GitHub","Identifiant d'un compte déjà connecté :")
        if not ok or not name.strip(): return
        p=github_module.run(["gh","auth","switch","--hostname","github.com","--user",name.strip()],timeout=20)
        self.log(p.stdout); self.check_github()

    def save_path(self):
        self.cfg["github_dir"]=self.gh_path.text().strip() or "~/GitHub"; write_config(self.cfg); self.log("Dossier GitHub enregistré."); self.refresh_local_folders()

    @staticmethod
    def normalize_git_url(url):
        value = (url or "").strip().removesuffix(".git")
        value = value.replace("https://github.com/", "").replace("http://github.com/", "")
        value = value.replace("git@github.com:", "")
        return value.rstrip("/").casefold()

    def local_git_info(self, folder):
        """Retourne le dépôt distant lié et l'état local/upstream connu par Git."""
        if not (folder / ".git").exists():
            return {"is_git": False, "remote": "", "branch": "—", "sync": "Pas un dépôt Git", "status": ""}
        def git(*args):
            result = github_module.run(["git", "-C", str(folder), *args], timeout=10)
            return result.stdout.strip()
        try:
            remote = git("remote", "get-url", "origin")
        except Exception:
            remote = ""
        try:
            branch = git("branch", "--show-current") or "(branche détachée)"
        except Exception:
            branch = "(indisponible)"
        try:
            status = git("status", "--short", "--branch")
        except Exception as exc:
            status = str(exc)
        first = status.splitlines()[0] if status else ""
        if not remote:
            sync = "Git local — aucun dépôt distant"
        elif "..." in first:
            tracking = first.split("...", 1)[1]
            ahead = re.search(r"ahead (\\d+)", tracking)
            behind = re.search(r"behind (\\d+)", tracking)
            parts = []
            if ahead: parts.append(f"{ahead.group(1)} à envoyer")
            if behind: parts.append(f"{behind.group(1)} à récupérer")
            sync = "À jour (dernier fetch)" if not parts else " / ".join(parts)
        elif branch == "(branche détachée)":
            sync = "Branche détachée"
        else:
            sync = "Distant lié — suivi non configuré"
        changes = len(status.splitlines()[1:]) if status else 0
        if changes:
            sync += f" • {changes} modification(s) locale(s)"
        return {"is_git": True, "remote": remote, "branch": branch, "sync": sync, "status": status}

    def find_local_repo(self, remote_url, repo_name=""):
        wanted = self.normalize_git_url(remote_url)
        for folder in getattr(self, "local_folders", []):
            info = self.local_git_info(folder)
            if info["is_git"] and wanted and self.normalize_git_url(info["remote"]) == wanted:
                return folder, info
        # Fallback by exact repository folder name, but only if its origin matches owner/repo.
        candidate = self.local_root() / repo_name
        if candidate.is_dir() and (candidate / ".git").exists():
            info = self.local_git_info(candidate)
            if wanted and self.normalize_git_url(info["remote"]) == wanted:
                return candidate, info
        return None, None

    def refresh_repos(self):
        try:
            self.repos = github_module.repos()
        except Exception as e:
            QMessageBox.warning(self, "GitHub", str(e)); self.log(str(e)); return
        root = self.local_root()
        self.local_folders = sorted(
            (p for p in root.iterdir() if p.is_dir() and not p.name.startswith(".")),
            key=lambda p: p.name.casefold()
        ) if root.exists() and root.is_dir() else []
        self.repo_table.setRowCount(len(self.repos))
        for i, repo in enumerate(self.repos):
            folder, info = self.find_local_repo(repo.get("url", ""), repo.get("name", ""))
            presence = "Présent et lié" if folder else "Absent du PC"
            path = str(folder) if folder else "—"
            values = [repo.get("nameWithOwner", ""), repo.get("visibility", ""),
                      repo.get("url", ""), presence, path]
            for j, value in enumerate(values):
                self.repo_table.setItem(i, j, QTableWidgetItem(value))
        self.log(f"{len(self.repos)} dépôts GitHub chargés et comparés aux dossiers locaux.")
        self.refresh_local_folders()

    def selected(self):
        i=self.repo_table.currentRow()
        if i<0 or i>=len(self.repos): QMessageBox.information(self,"GitHub","Sélectionne un dépôt."); return None
        return self.repos[i]

    def local_path(self, r):
        root = Path(self.gh_path.text().strip() or "~/GitHub").expanduser()
        folder, info = self.find_local_repo(r.get("url", ""), r.get("name", ""))
        return str(folder if folder else root / r["name"])

    def clone_repo(self):
        r=self.selected()
        if not r:return
        try:
            path,out=github_module.clone(r["nameWithOwner"],self.gh_path.text()); self.log(f"Cloné : {path}\n{out}")
        except Exception as e: QMessageBox.warning(self,"Clonage",str(e)); self.log(str(e))

    def sync_repo(self):
        r=self.selected()
        if not r:return
        try: self.log(github_module.sync_to_pc(self.local_path(r))); QMessageBox.information(self,"GitHub","Synchronisation terminée.")
        except Exception as e: self.log(str(e)); QMessageBox.warning(self,"Synchronisation",str(e))

    def replace_pc(self):
        r=self.selected()
        if not r:return
        ans=QMessageBox.warning(self,"Remplacer le PC","Une copie complète du dossier sera créée dans DevCenter/backups/github. Les fichiers non suivis seront ensuite supprimés du dossier actif. Continuer ?",QMessageBox.StandardButton.Yes|QMessageBox.StandardButton.No,QMessageBox.StandardButton.No)
        if ans!=QMessageBox.StandardButton.Yes:return
        try: out=github_module.replace_pc(self.local_path(r),ROOT/"backups"/"github"); self.log(out); QMessageBox.information(self,"Remplacement",out)
        except Exception as e: self.log(str(e)); QMessageBox.critical(self,"Remplacement",str(e))

    def replace_remote(self):
        r=self.selected()
        if not r:return
        ans=QMessageBox.warning(self,"Remplacer GitHub","Les modifications locales seront commit. Une branche de sauvegarde distante sera créée avant le push avec force-with-lease. Continuer ?",QMessageBox.StandardButton.Yes|QMessageBox.StandardButton.No,QMessageBox.StandardButton.No)
        if ans!=QMessageBox.StandardButton.Yes:return
        try: out=github_module.replace_github(self.local_path(r)); self.log(out); QMessageBox.information(self,"Remplacement",out)
        except Exception as e: self.log(str(e)); QMessageBox.critical(self,"Remplacement",str(e))

    def get_site_password(self, name):
        try:
            import keyring
            return keyring.get_password("DevCenter-Sites", name) or ""
        except Exception:
            return ""

    def set_site_password(self, name, password):
        try:
            import keyring
            if password:
                keyring.set_password("DevCenter-Sites", name, password)
            else:
                try: keyring.delete_password("DevCenter-Sites", name)
                except Exception: pass
            return True
        except Exception as exc:
            self.log(f"[Trousseau] Impossible d'enregistrer le mot de passe du site {name}: {exc}")
            return False

    def load_site_profiles_table(self):
        if not hasattr(self, "settings_sites_table"):
            return
        profiles = self.cfg.get("site_profiles")
        if profiles is None:
            profiles = [
                {"name":"OVH","url":"https://www.ovh.com/manager/","username":""},
                {"name":"ChatGPT","url":"https://chatgpt.com/","username":""},
                {"name":"GitHub","url":"https://github.com/","username":""},
            ]
            self.cfg["site_profiles"] = profiles
            write_config(self.cfg)
        self.settings_sites_table.setRowCount(len(profiles))
        for row, profile in enumerate(profiles):
            name = profile.get("name", "")
            self.settings_sites_table.setItem(row,0,QTableWidgetItem(name))
            self.settings_sites_table.setItem(row,1,QTableWidgetItem(profile.get("url","")))
            self.settings_sites_table.setItem(row,2,QTableWidgetItem(profile.get("username","")))
            password=QLineEdit(); password.setEchoMode(QLineEdit.EchoMode.Password)
            password.setPlaceholderText("Mot de passe")
            password.setText(self.get_site_password(name))
            self.settings_sites_table.setCellWidget(row,3,password)

    def add_site_profile(self):
        row=self.settings_sites_table.rowCount()
        self.settings_sites_table.insertRow(row)
        for col,value in enumerate((f"Nouveau site {row+1}","https://","")):
            self.settings_sites_table.setItem(row,col,QTableWidgetItem(value))
        password=QLineEdit(); password.setEchoMode(QLineEdit.EchoMode.Password); password.setPlaceholderText("Mot de passe")
        self.settings_sites_table.setCellWidget(row,3,password)
        self.settings_sites_table.selectRow(row)

    def delete_site_profile(self):
        row=self.settings_sites_table.currentRow()
        if row < 0:
            QMessageBox.information(self,"Sites & Accès","Sélectionne d'abord un site.")
            return
        item=self.settings_sites_table.item(row,0)
        name=item.text().strip() if item else ""
        if name:
            self.set_site_password(name,"")
        self.settings_sites_table.removeRow(row)

    def save_site_profiles(self):
        profiles=[]; used=set()
        for row in range(self.settings_sites_table.rowCount()):
            vals=[]
            for col in range(3):
                item=self.settings_sites_table.item(row,col)
                vals.append(item.text().strip() if item else "")
            name,url,username=vals
            password_widget=self.settings_sites_table.cellWidget(row,3)
            password=password_widget.text() if password_widget else ""
            if not name or not url.startswith(("http://","https://")):
                QMessageBox.warning(self,"Sites & Accès",f"Vérifie le nom et l'URL à la ligne {row+1}.")
                return
            if name.casefold() in used:
                QMessageBox.warning(self,"Sites & Accès",f"Le nom « {name} » est utilisé plusieurs fois.")
                return
            used.add(name.casefold())
            profiles.append({"name":name,"url":url,"username":username})
            if password and not self.set_site_password(name,password):
                QMessageBox.warning(self,"Trousseau sécurisé",f"Le mot de passe de {name} n'a pas pu être enregistré. Vérifie KWallet / Secret Service.")
                return
        self.cfg["site_profiles"]=profiles
        write_config(self.cfg)
        self.render_sites_page()
        self.log(f"[Sites] {len(profiles)} accès enregistrés.")
        QMessageBox.information(self,"Sites & Accès","Les accès ont été enregistrés et la page Sites & Accès a été actualisée.")

    def save_settings_github_path(self):
        path = self.settings_github_dir.text().strip() or "~/GitHub"
        self.cfg["github_dir"] = path
        write_config(self.cfg)
        if hasattr(self, "gh_path"):
            self.gh_path.setText(path)
        self.log(f"[GitHub] Dossier local enregistré : {path}")
        QMessageBox.information(self, "GitHub", "Chemin GitHub enregistré.")

    def get_server_password(self, alias):
        try:
            import keyring
            return keyring.get_password("DevCenter", alias) or ""
        except Exception:
            return ""

    def set_server_password(self, alias, password):
        try:
            import keyring
            if password:
                keyring.set_password("DevCenter", alias, password)
            else:
                try: keyring.delete_password("DevCenter", alias)
                except Exception: pass
            return True
        except Exception as exc:
            self.log(f"[Trousseau] Impossible d'enregistrer le mot de passe pour {alias}: {exc}")
            return False

    def server_profile(self, alias):
        return next((p for p in self.cfg.get("ssh_profiles", []) if p.get("alias") == alias), {})

    def ssh_target(self, alias=None):
        alias = alias or self.alias()
        profile = self.server_profile(alias)
        host = (profile.get("host") or profile.get("target") or alias or "").strip()
        user = (profile.get("username") or "").strip()
        return f"{user}@{host}" if user and "@" not in host else host

    def load_server_profiles_table(self):
        if not hasattr(self, "settings_servers_table"):
            return
        profiles = self.cfg.get("ssh_profiles", [])
        self.settings_servers_table.setRowCount(len(profiles))
        for row, profile in enumerate(profiles):
            alias = profile.get("alias") or profile.get("label") or f"serveur-{row+1}"
            host = profile.get("host") or profile.get("target") or alias
            self.settings_servers_table.setItem(row, 0, QTableWidgetItem(alias))
            self.settings_servers_table.setItem(row, 1, QTableWidgetItem(host))
            type_box = QComboBox()
            type_box.addItems(["Linux / SSH", "Serveur web", "AdGuard Home", "Synology / NAS", "Autre"])
            type_box.setCurrentText(profile.get("type", "Linux / SSH"))
            self.settings_servers_table.setCellWidget(row, 2, type_box)
            self.settings_servers_table.setItem(row, 3, QTableWidgetItem(profile.get("username", "")))
            password = QLineEdit()
            password.setEchoMode(QLineEdit.EchoMode.Password)
            password.setPlaceholderText("Mot de passe")
            password.setText(self.get_server_password(alias))
            self.settings_servers_table.setCellWidget(row, 4, password)
            self.settings_servers_table.setItem(row, 5, QTableWidgetItem(str(profile.get("port", 22))))

    def add_server_profile(self):
        row = self.settings_servers_table.rowCount()
        self.settings_servers_table.insertRow(row)
        defaults = {0:f"Serveur-{row+1}", 1:"192.168.1.x", 3:"", 5:"22"}
        for col, value in defaults.items():
            self.settings_servers_table.setItem(row, col, QTableWidgetItem(value))
        type_box = QComboBox(); type_box.addItems(["Linux / SSH", "Serveur web", "AdGuard Home", "Synology / NAS", "Autre"])
        self.settings_servers_table.setCellWidget(row, 2, type_box)
        password = QLineEdit(); password.setEchoMode(QLineEdit.EchoMode.Password); password.setPlaceholderText("Mot de passe")
        self.settings_servers_table.setCellWidget(row, 4, password)
        self.settings_servers_table.selectRow(row)

    def delete_server_profile(self):
        row = self.settings_servers_table.currentRow()
        if row < 0:
            QMessageBox.information(self, "Serveurs", "Sélectionne d'abord un serveur.")
            return
        alias_item = self.settings_servers_table.item(row, 0)
        alias = alias_item.text().strip() if alias_item else ""
        if alias:
            profile = self.server_profile(alias)
            target = self.ssh_target(alias)
            if servers_module.tunnel_status(target):
                QMessageBox.warning(self, "Serveurs", "Ferme d'abord le tunnel de ce serveur.")
                return
            self.set_server_password(alias, "")
        self.settings_servers_table.removeRow(row)

    def save_server_profiles(self):
        profiles = []
        used = set()
        for row in range(self.settings_servers_table.rowCount()):
            values = []
            for col in (0,1,3,5):
                item = self.settings_servers_table.item(row, col)
                values.append(item.text().strip() if item else "")
            alias, host, username, port_text = values
            type_widget = self.settings_servers_table.cellWidget(row, 2)
            server_type = type_widget.currentText() if type_widget else "Linux / SSH"
            password_widget = self.settings_servers_table.cellWidget(row, 4)
            password = password_widget.text() if password_widget else ""
            if not alias or not host or not port_text.isdigit() or not (1 <= int(port_text) <= 65535):
                QMessageBox.warning(self, "Serveurs", f"Vérifie le nom, l'adresse et le port à la ligne {row+1}.")
                return
            if alias.casefold() in used:
                QMessageBox.warning(self, "Serveurs", f"Le nom « {alias} » est utilisé plusieurs fois.")
                return
            used.add(alias.casefold())
            profiles.append({"alias": alias, "label": alias, "host": host, "username": username, "port": int(port_text), "type": server_type})
            if password and not self.set_server_password(alias, password):
                QMessageBox.warning(self, "Trousseau sécurisé", f"Le mot de passe de {alias} n'a pas pu être enregistré dans le trousseau. Vérifie KWallet / Secret Service.")
                return
        self.cfg["ssh_profiles"] = profiles
        write_config(self.cfg)
        self.rebuild_servers_page()
        self.log(f"[Serveurs] Configuration enregistrée : {len(profiles)} serveur(s).")
        QMessageBox.information(self, "Serveurs", "Configuration enregistrée et page Serveurs actualisée.")

    def rebuild_servers_page(self):
        page = self.pages["servers"]
        layout = page.layout()
        while layout.count() > 2:
            item = layout.takeAt(2)
            widget = item.widget()
            if widget:
                widget.deleteLater()
        self.vps_results = {}
        self.vps_status_cards = {}
        self.servers_ui(layout)
        QTimer.singleShot(400, self.refresh_all_vps)

    def servers_ui(self, lay):
        profiles = self.cfg.get("ssh_profiles", [{"label":"OVH","alias":"ovh"},{"label":"PWA","alias":"pwa"}])
        self.vps_cards_host = QWidget()
        self.vps_cards_grid = QGridLayout(self.vps_cards_host)
        self.vps_cards_grid.setContentsMargins(0,0,0,0)
        self.vps_cards_grid.setHorizontalSpacing(10)
        self.vps_cards_grid.setVerticalSpacing(10)
        self.vps_status_cards = {}
        self.vps_card_order = []
        for profile in profiles:
            alias = profile.get("alias") or profile.get("label")
            card = self.card(alias, "En attente…", "Test de connexion au démarrage")
            card.setMinimumWidth(0)
            card.setSizePolicy(QSizePolicy.Policy.Expanding, QSizePolicy.Policy.Preferred)
            self.vps_status_cards[alias] = card
            self.vps_card_order.append(card)
        lay.addWidget(self.vps_cards_host)
        self.layout_server_cards()

        statusbar = QHBoxLayout()
        self.vps_last_check = QLabel("Supervision automatique : toutes les 60 secondes")
        self.vps_last_check.setObjectName("muted"); statusbar.addWidget(self.vps_last_check, 1)
        refresh = QPushButton("Actualiser tous les serveurs"); refresh.clicked.connect(self.refresh_all_vps); statusbar.addWidget(refresh)
        lay.addLayout(statusbar)

        selectrow = QHBoxLayout(); selectrow.addWidget(QLabel("Serveur sélectionné"))
        self.ssh_profile = QComboBox()
        for profile in profiles:
            alias = profile.get("alias") or profile.get("label")
            self.ssh_profile.addItem(f'{alias} — {profile.get("type", "Linux / SSH")}', alias)
        selectrow.addWidget(self.ssh_profile, 1)
        test = QPushButton("Tester la connexion"); test.clicked.connect(self.test_ssh); selectrow.addWidget(test)
        term = QPushButton("Ouvrir le terminal"); term.clicked.connect(self.open_ssh); selectrow.addWidget(term)
        lay.addLayout(selectrow)

        self.server_tabs = QTabWidget()
        tunnel_page = QWidget(); tl = QVBoxLayout(tunnel_page)
        frame = QFrame(); frame.setObjectName("card"); fl = QVBoxLayout(frame)
        title = QLabel("TUNNEL — MARIADB"); title.setObjectName("accent"); fl.addWidget(title)
        row = QHBoxLayout(); row.addWidget(QLabel("Port local"))
        self.tunnel_local_port = QLineEdit("3307"); self.tunnel_local_port.setMaximumWidth(90); row.addWidget(self.tunnel_local_port)
        row.addWidget(QLabel("Port distant"))
        self.tunnel_remote_port = QLineEdit("3306"); self.tunnel_remote_port.setMaximumWidth(90); row.addWidget(self.tunnel_remote_port)
        self.tunnel_state = QLabel("Fermé"); self.tunnel_state.setObjectName("muted"); row.addWidget(self.tunnel_state, 1)
        ob = QPushButton("Ouvrir le tunnel"); ob.clicked.connect(self.open_vps_tunnel); row.addWidget(ob)
        cb = QPushButton("Fermer le tunnel"); cb.clicked.connect(self.close_vps_tunnel); row.addWidget(cb)
        fl.addLayout(row); tl.addWidget(frame); tl.addStretch()

        docker_page = QWidget(); dl = QVBoxLayout(docker_page)
        docker_actions = QHBoxLayout()
        docker_actions.addWidget(QLabel("Liste complète des conteneurs (actifs et arrêtés)"), 1)
        docker_refresh = QPushButton("Actualiser")
        docker_refresh.clicked.connect(self.refresh_selected_vps)
        docker_actions.addWidget(docker_refresh)
        dl.addLayout(docker_actions)
        self.docker_table = QTableWidget(0, 3); self.docker_table.setHorizontalHeaderLabels(["Conteneur", "État", "Image"])
        self.docker_table.horizontalHeader().setSectionResizeMode(0, QHeaderView.ResizeMode.ResizeToContents)
        self.docker_table.horizontalHeader().setSectionResizeMode(1, QHeaderView.ResizeMode.ResizeToContents)
        self.docker_table.horizontalHeader().setSectionResizeMode(2, QHeaderView.ResizeMode.Stretch)
        self.docker_table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers); dl.addWidget(self.docker_table)

        compose_page = QWidget(); cl = QVBoxLayout(compose_page)
        compose_actions = QHBoxLayout()
        compose_actions.addWidget(QLabel("Tous les projets Compose, y compris arrêtés"), 1)
        compose_refresh = QPushButton("Actualiser")
        compose_refresh.clicked.connect(self.refresh_selected_vps)
        compose_actions.addWidget(compose_refresh)
        cl.addLayout(compose_actions)
        self.compose_table = QTableWidget(0, 3); self.compose_table.setHorizontalHeaderLabels(["Projet", "État", "Fichiers"])
        self.compose_table.horizontalHeader().setSectionResizeMode(0, QHeaderView.ResizeMode.ResizeToContents)
        self.compose_table.horizontalHeader().setSectionResizeMode(1, QHeaderView.ResizeMode.ResizeToContents)
        self.compose_table.horizontalHeader().setSectionResizeMode(2, QHeaderView.ResizeMode.Stretch)
        self.compose_table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers); cl.addWidget(self.compose_table)

        self.server_tabs.addTab(tunnel_page, "Tunnel")
        self.server_tabs.addTab(docker_page, "Conteneurs Docker")
        self.server_tabs.addTab(compose_page, "Docker Compose")
        lay.addWidget(self.server_tabs, 1)
        self.ssh_profile.currentIndexChanged.connect(self.on_server_selected)
        self.update_server_controls()
        self.update_tunnel_label()

    def layout_server_cards(self):
        if not hasattr(self, "vps_cards_grid"):
            return
        # La zone centrale reste assez large pour deux cartes côte à côte
        # même lorsque la fenêtre DevCenter est réduite à environ la moitié
        # de l'écran. Une seule colonne uniquement sur les fenêtres étroites.
        width = self.vps_cards_host.width() or (self.width() - 280)
        columns = 1 if width < 520 else (2 if width < 1050 else 4)
        while self.vps_cards_grid.count():
            item = self.vps_cards_grid.takeAt(0)
            if item.widget():
                item.widget().setParent(self.vps_cards_host)
        for index, card in enumerate(self.vps_card_order):
            self.vps_cards_grid.addWidget(card, index // columns, index % columns)
        for col in range(columns):
            self.vps_cards_grid.setColumnStretch(col, 1)

    def open_dashboard_error(self, item):
        alias = item.data(Qt.ItemDataRole.UserRole)
        if not alias:
            return
        self.show_page("servers")
        index = self.ssh_profile.findData(alias) if hasattr(self, "ssh_profile") else -1
        if index >= 0:
            self.ssh_profile.setCurrentIndex(index)
        self.log(f"[Tableau de bord] Ouverture du serveur à corriger : {alias}")

    def _card_value(self, frame, value, detail=None):
        labels = frame.findChildren(QLabel)
        if len(labels) >= 2:
            labels[1].setText(value)
            if value.startswith("EN LIGNE"):
                labels[1].setStyleSheet("color:#35C978;font-weight:800;")
            elif "TLS À CORRIGER" in value or "VÉRIFICATION" in value:
                labels[1].setStyleSheet("color:#FFB547;font-weight:800;")
            elif "HORS LIGNE" in value or "ERREUR" in value:
                labels[1].setStyleSheet("color:#FF5C5C;font-weight:800;")
            else:
                labels[1].setStyleSheet("")
        if detail is not None and len(labels) >= 3: labels[2].setText(detail)

    def on_server_selected(self):
        self.update_server_controls()
        self.update_tunnel_label()
        self.render_selected_server()

    def update_server_controls(self):
        if not hasattr(self, "ssh_profile"):
            return
        is_ssh = self.server_profile(self.alias()).get("type", "Linux / SSH") == "Linux / SSH"
        for button in self.findChildren(QPushButton):
            if button.text() in ("Tester la connexion", "Ouvrir le terminal"):
                button.setEnabled(is_ssh)

    def update_tunnel_label(self):
        if not hasattr(self, "tunnel_state"): return
        alias = self.alias()
        target = self.ssh_target(alias)
        active = servers_module.tunnel_status(target)
        self.tunnel_state.setText(f"Ouvert — 127.0.0.1:{self.tunnel_local_port.text()} → {target}:127.0.0.1:{self.tunnel_remote_port.text()}" if active else "Fermé")

    def refresh_selected_vps(self):
        alias = self.alias()
        if not alias:
            return
        if self.server_profile(alias).get("type", "Linux / SSH") not in ("Linux / SSH", "Serveur web", "AdGuard Home"):
            QMessageBox.information(self, "Serveurs", "La supervision de ce type de serveur sera ajoutée dans un prochain module.")
            return
        if self.vps_refreshing:
            self.vps_last_check.setText("Une actualisation est déjà en cours…")
            return
        self.vps_refreshing = True
        self.vps_last_check.setText(f"Actualisation de {alias}…")
        card = self.vps_status_cards.get(alias)
        if card:
            self._card_value(card, "VÉRIFICATION…", "Actualisation demandée")
        worker = VPSWorker(
                alias,
                (self.server_profile(alias).get("host") or self.server_profile(alias).get("target") or alias)
                if self.server_profile(alias).get("type") in ("Serveur web", "AdGuard Home") else self.ssh_target(alias),
                self.get_server_password(alias),
                self.server_profile(alias).get("port", 443 if self.server_profile(alias).get("type") == "Serveur web" else 3000),
                self.server_profile(alias).get("username", "")
            )
        worker.server_type = self.server_profile(alias).get("type", "Linux / SSH")
        worker.signals.finished.connect(self._on_vps_result)
        self.vps_workers[alias] = worker
        self._vps_pending = {alias}
        self.vps_pool.start(worker)

    def refresh_all_vps(self):
        if self.vps_refreshing: return
        self.vps_refreshing = True
        self.vps_last_check.setText("Vérification des serveurs en cours…")
        aliases = [p.get("alias") for p in self.cfg.get("ssh_profiles", []) if p.get("alias") and p.get("type", "Linux / SSH") in ("Linux / SSH", "Serveur web", "AdGuard Home")]
        if not aliases:
            self.vps_refreshing = False
            from datetime import datetime
            self.vps_last_check.setText("Aucun serveur Linux / SSH à vérifier • " + datetime.now().strftime("%H:%M:%S"))
            return
        for profile in self.cfg.get("ssh_profiles", []):
            if profile.get("alias") and profile.get("type", "Linux / SSH") not in ("Linux / SSH", "Serveur web", "AdGuard Home"):
                card = self.vps_status_cards.get(profile["alias"])
                if card:
                    self._card_value(card, "CONFIGURÉ", profile.get("type", "Autre") + " — supervision à intégrer")
        self._vps_pending = set(aliases)
        for alias in aliases:
            card = self.vps_status_cards.get(alias)
            if card: self._card_value(card, "Vérification…", "Contrôle en cours")
            worker = VPSWorker(
                alias,
                (self.server_profile(alias).get("host") or self.server_profile(alias).get("target") or alias)
                if self.server_profile(alias).get("type") in ("Serveur web", "AdGuard Home") else self.ssh_target(alias),
                self.get_server_password(alias),
                self.server_profile(alias).get("port", 443 if self.server_profile(alias).get("type") == "Serveur web" else 3000),
                self.server_profile(alias).get("username", "")
            )
            worker.server_type = self.server_profile(alias).get("type", "Linux / SSH")
            worker.signals.finished.connect(self._on_vps_result)
            self.vps_workers[alias] = worker; self.vps_pool.start(worker)

    def _on_vps_result(self, alias, result, error):
        self.vps_results[alias] = (result, error)
        card = self.vps_status_cards.get(alias)
        profile = self.server_profile(alias)
        if profile.get("type") in ("Serveur web", "AdGuard Home"):
            if error:
                if card: self._card_value(card, "ERREUR DE CONTRÔLE WEB", error)
            elif result is None:
                if card: self._card_value(card, "HORS LIGNE", "Aucune réponse du contrôle HTTP(S)")
            elif result.returncode == 0:
                lines = result.stdout.splitlines()
                status = next((line for line in lines if line.startswith("ADGUARD_STATUS:")), None)
                if status:
                    status = status.split(":",1)[1].strip()
                else:
                    status = next((line for line in lines if line.startswith("HTTP ")), "Réponse HTTP reçue")
                if "ADGUARD_AUTH_WARNING:" in result.stdout:
                    auth_detail = next((line.split(":",1)[1].strip() for line in lines if line.startswith("ADGUARD_AUTH_WARNING:")), "Identifiants refusés")
                    if card: self._card_value(card, "AUTHENTIFICATION À CORRIGER", auth_detail)
                elif "WEB_TLS_WARNING" in result.stdout:
                    if card: self._card_value(card, "TLS À CORRIGER", status + " • certificat non validé")
                else:
                    if card: self._card_value(card, "EN LIGNE", status)
            else:
                detail = (result.stderr or result.stdout).replace("WEB_ERROR\\n", "").replace("WEB_STATUS\\n", "").replace("WEB_URL\\n", "").strip() or "Serveur web inaccessible"
                if card: self._card_value(card, "HORS LIGNE — WEB", detail)
        elif error or result is None or result.returncode != 0:
            detail = error or (result.stderr or result.stdout if result is not None else "Aucune réponse SSH")
            if card: self._card_value(card, "HORS LIGNE — SSH", detail)
        else:
            sections = self.parse_vps_output(result.stdout)
            host = " ".join(sections.get("HOSTNAME", [])).strip() or alias
            uptime = " ".join(sections.get("UPTIME", [])).strip()
            load = " ".join(sections.get("LOAD", [])).strip()
            details = [host]
            if uptime:
                details.append(uptime)
            if load:
                details.append(f"Charge système (1/5/15 min) : {load}")
            if card:
                self._card_value(card, "EN LIGNE", " • ".join(details))
        self.refresh_dashboard_servers()
        self._vps_pending.discard(alias)
        if not self._vps_pending:
            self.vps_refreshing = False
            from datetime import datetime
            self.vps_last_check.setText("Dernière vérification : " + datetime.now().strftime("%H:%M:%S") + " • Prochaine dans 60 s")
            self.render_selected_server()

    def parse_vps_output(self, output):
        sections = {}; current = None
        for line in output.splitlines():
            if line in ("HOSTNAME","UPTIME","LOAD","MEMORY","DISK","DOCKER","COMPOSE"):
                current = line; sections[current] = []
            elif current: sections[current].append(line)
        return sections

    def render_selected_server(self):
        alias = self.alias()
        result, error = self.vps_results.get(alias, (None, "Pas encore vérifié"))
        self.docker_table.setRowCount(0); self.compose_table.setRowCount(0)
        if self.server_profile(alias).get("type", "Linux / SSH") != "Linux / SSH":
            message = "Contrôle web disponible sur la carte serveur. Les outils Docker/SSH ne s'appliquent pas à ce type de serveur."
            self.docker_table.setRowCount(1); self.docker_table.setItem(0, 0, QTableWidgetItem(message))
            self.compose_table.setRowCount(1); self.compose_table.setItem(0, 0, QTableWidgetItem(message))
            return
        if error or result is None or result.returncode != 0:
            self.docker_table.setRowCount(1); self.docker_table.setItem(0, 0, QTableWidgetItem("Serveur inaccessible"))
            self.compose_table.setRowCount(1); self.compose_table.setItem(0, 0, QTableWidgetItem("Serveur inaccessible"))
            return
        sections = self.parse_vps_output(result.stdout)
        docker_lines = [line.strip() for line in sections.get("DOCKER", []) if line.strip()]
        docker_error = next((line for line in docker_lines if line.startswith("ERREUR:")), None)
        if docker_error:
            self.docker_table.setRowCount(1)
            self.docker_table.setItem(0, 0, QTableWidgetItem(docker_error))
        else:
            for line in docker_lines:
                parts = line.split("|", 2)
                if len(parts) < 3:
                    continue
                row = self.docker_table.rowCount(); self.docker_table.insertRow(row)
                for col, value in enumerate(parts):
                    self.docker_table.setItem(row, col, QTableWidgetItem(value))
            if self.docker_table.rowCount() == 0:
                self.docker_table.setRowCount(1)
                self.docker_table.setItem(0, 0, QTableWidgetItem("Aucun conteneur trouvé"))
        import json
        raw = "\n".join(sections.get("COMPOSE", [])).strip()
        compose_error = raw if raw.startswith("ERREUR:") else None
        try: projects = json.loads(raw) if raw.startswith("[") else []
        except Exception: projects = []
        if compose_error:
            self.compose_table.setRowCount(1)
            self.compose_table.setItem(0, 0, QTableWidgetItem(compose_error))
        for item in projects:
            row = self.compose_table.rowCount(); self.compose_table.insertRow(row)
            vals = [str(item.get("Name", item.get("name", ""))), str(item.get("Status", item.get("status", ""))), str(item.get("ConfigFiles", item.get("configFiles", "")))]
            for col, value in enumerate(vals): self.compose_table.setItem(row, col, QTableWidgetItem(value))
        if self.compose_table.rowCount() == 0:
            self.compose_table.setRowCount(1)
            self.compose_table.setItem(0, 0, QTableWidgetItem("Aucun projet Compose trouvé"))

    def open_vps_tunnel(self):
        try:
            message = servers_module.open_tunnel(self.ssh_target(), self.tunnel_local_port.text(), self.tunnel_remote_port.text(), password=self.get_server_password(self.alias()), ssh_port=self.server_profile(self.alias()).get("port",22))
            self.tunnel_state.setText(message); self.log("[Tunnel] " + message)
        except Exception as e:
            self.tunnel_state.setText("Erreur d'ouverture")
            QMessageBox.warning(self, "Tunnel", str(e))
            self.log("[Tunnel] " + str(e))

    def close_vps_tunnel(self):
        try:
            message = servers_module.close_tunnel(self.ssh_target())
            self.tunnel_state.setText("Fermé"); self.log("[Tunnel] " + message)
        except Exception as e:
            QMessageBox.warning(self, "Tunnel", str(e))

    def alias(self): return self.ssh_profile.currentData()

    def test_ssh(self):
        if self.server_profile(self.alias()).get("type", "Linux / SSH") != "Linux / SSH":
            QMessageBox.information(self, "Serveurs", "Le test de connexion adapté à ce type de serveur sera ajouté avec son module.")
            return
        try:
            p=servers_module.test(self.ssh_target(), password=self.get_server_password(self.alias()), port=self.server_profile(self.alias()).get("port",22)); self.log("[Connexion] "+p.stdout)
            if p.returncode: QMessageBox.warning(self,"SSH",p.stdout)
        except Exception as e: self.log(str(e)); QMessageBox.warning(self,"SSH",str(e))

    def open_ssh(self):
        if self.server_profile(self.alias()).get("type", "Linux / SSH") != "Linux / SSH":
            QMessageBox.information(self, "Serveurs", "L'ouverture de session sera ajoutée avec le module de ce type de serveur.")
            return
        if not shutil.which("konsole"): QMessageBox.warning(self,"Konsole","Konsole est introuvable."); return
        QProcess.startDetached("konsole",["-e","ssh","-p",str(self.server_profile(self.alias()).get("port",22)),self.ssh_target()])


    def audible_ui(self, lay):
        self.audible_libation_script = Path(__file__).resolve().parent.parent / "tools" / "audible" / "audible_libation.sh"
        self.audible_m4b_script = Path(__file__).resolve().parent.parent / "tools" / "audible" / "m4b_manager.sh"
        intro=QLabel("Ouvre les scripts Audible dans un terminal séparé. Les scripts restent indépendants et modifiables : leurs menus, couleurs et affichages d'origine sont conservés.")
        intro.setObjectName("muted"); intro.setWordWrap(True); lay.addWidget(intro)

        f=QFrame(); f.setObjectName("card"); v=QVBoxLayout(f)
        h=QLabel("AUDIBLE — LIBATION"); h.setObjectName("heading"); v.addWidget(h)
        d=QLabel("Gestion des comptes Audible, scan de la bibliothèque, consultation des livres et extraction en M4B.")
        d.setObjectName("muted"); d.setWordWrap(True); v.addWidget(d)
        st=QLabel(self.audible_dependency_status(["libationcli","jq","ffprobe"])); st.setObjectName("muted"); v.addWidget(st)
        b=QPushButton("Lancer le script Audible / Libation"); b.clicked.connect(self.launch_audible_libation); v.addWidget(b)
        lay.addWidget(f)

        f2=QFrame(); f2.setObjectName("card"); v2=QVBoxLayout(f2)
        h2=QLabel("GESTIONNAIRE M4B — XINYXCREATION 3.3.2"); h2.setObjectName("heading"); v2.addWidget(h2)
        d2=QLabel("Conversion MP3 vers M4B, chapitres, couvertures, métadonnées, analyse et correction des fichiers M4B.")
        d2.setObjectName("muted"); d2.setWordWrap(True); v2.addWidget(d2)
        row=QHBoxLayout(); row.addWidget(QLabel("Dossier de travail"))
        self.audible_m4b_dir=QLineEdit(self.cfg.get("audible_m4b_dir","/home/audiobook")); row.addWidget(self.audible_m4b_dir,1)
        choose=QPushButton("Parcourir…"); choose.clicked.connect(self.choose_audible_m4b_dir); row.addWidget(choose)
        save=QPushButton("Enregistrer"); save.clicked.connect(self.save_audible_settings); row.addWidget(save); v2.addLayout(row)
        st2=QLabel(self.audible_dependency_status(["ffmpeg","ffprobe"])); st2.setObjectName("muted"); v2.addWidget(st2)
        b2=QPushButton("Lancer le script Gestionnaire M4B"); b2.clicked.connect(self.launch_audible_m4b); v2.addWidget(b2)
        lay.addWidget(f2); lay.addStretch()

    def audible_dependency_status(self, commands):
        import shutil as _shutil
        missing=[c for c in commands if not _shutil.which(c)]
        return ("Dépendances manquantes : "+", ".join(missing)) if missing else ("Dépendances détectées : "+", ".join(commands))

    def choose_audible_m4b_dir(self):
        current=str(Path(self.audible_m4b_dir.text() or "/home/audiobook").expanduser())
        folder=QFileDialog.getExistingDirectory(self,"Choisir le dossier de travail M4B",current)
        if folder: self.audible_m4b_dir.setText(folder)

    def save_audible_settings(self):
        self.cfg["audible_m4b_dir"]=self.audible_m4b_dir.text().strip() or "/home/audiobook"
        write_config(self.cfg); self.log("Dossier de travail M4B enregistré.")

    def _launch_audible_terminal(self, command):
        import shutil as _shutil
        choices=[("konsole",["--hold","-e","bash","-lc",command]),
                 ("kgx",["--","bash","-lc",command]),
                 ("gnome-terminal",["--","bash","-lc",command]),
                 ("xterm",["-hold","-e","bash","-lc",command])]
        for term,args in choices:
            if _shutil.which(term):
                if QProcess.startDetached(term,args):
                    self.log("Script Audible lancé dans "+term+"."); return
        QMessageBox.warning(self,"Terminal introuvable","Aucun terminal compatible trouvé (Konsole, GNOME Console, GNOME Terminal ou xterm).")

    def launch_audible_libation(self):
        if not self.audible_libation_script.is_file():
            QMessageBox.warning(self,"Script absent",str(self.audible_libation_script)); return
        import shlex
        self._launch_audible_terminal("bash "+shlex.quote(str(self.audible_libation_script)))

    def launch_audible_m4b(self):
        import shlex
        folder=str(Path(self.audible_m4b_dir.text().strip() or "/home/audiobook").expanduser())
        if not Path(folder).is_dir():
            QMessageBox.warning(self,"Dossier introuvable","Le dossier de travail n'existe pas :\n"+folder); return
        self.save_audible_settings()
        command="M4B_ROOT_DIR="+shlex.quote(folder)+" bash "+shlex.quote(str(self.audible_m4b_script))
        self._launch_audible_terminal(command)

    def maintenance(self,arg):
        self.manager.start("maintenance",sys.executable,["-m","devcenter.maintenance",arg],cwd=str(ROOT))

    def copy_to_clipboard(self, value, label):
        clipboard = QApplication.clipboard()
        clipboard.setText(str(value), QClipboard.Mode.Clipboard)
        QTimer.singleShot(100, lambda: self.statusBar().showMessage(
            f"{label} copié dans le presse-papiers." if clipboard.text(QClipboard.Mode.Clipboard) == str(value)
            else "Échec de copie dans le presse-papiers.", 5000
        ))

    def copy_site_password(self, site_name):
        password = self.get_site_password(site_name)
        if not password:
            QMessageBox.information(self, "Sites & Accès", f"Aucun mot de passe enregistré pour {site_name}.")
            return
        self.copy_to_clipboard(password, f"Mot de passe de {site_name}")

    def render_sites_page(self, layout=None):
        page = self.pages.get("sites")
        if layout is None and page is not None:
            layout = page.layout()
        if layout is None:
            return
        # Les deux premiers éléments sont le titre et la description communs de la page.
        while layout.count() > 2:
            item = layout.takeAt(2)
            widget = item.widget()
            if widget:
                widget.deleteLater()
        intro = QLabel("Accès rapides à tes sites et services. Les identifiants enregistrés sont consultables dans Paramètres → Sites & Accès.")
        intro.setObjectName("muted"); intro.setWordWrap(True); layout.addWidget(intro)
        profiles = self.cfg.get("site_profiles", [])
        if not profiles:
            empty = QLabel("Aucun accès enregistré. Ajoute tes sites dans Paramètres → Sites & Accès.")
            empty.setObjectName("muted"); layout.addWidget(empty)
        for site in profiles:
            name = site.get("name", "Site")
            url = site.get("url", "")
            username = site.get("username", "")
            site_card = QFrame(); site_card.setObjectName("card")
            site_layout = QHBoxLayout(site_card)
            text_col = QVBoxLayout()
            site_title = QLabel(name); site_title.setObjectName("heading")
            site_url = QLabel(url); site_url.setObjectName("muted")
            site_url.setTextInteractionFlags(Qt.TextInteractionFlag.TextSelectableByMouse)
            user_label = QLabel(f"Identifiant : {username}" if username else "Identifiant non renseigné")
            user_label.setObjectName("muted")
            text_col.addWidget(site_title); text_col.addWidget(site_url); text_col.addWidget(user_label)
            site_layout.addLayout(text_col, 1)
            open_button = QPushButton("Ouvrir")
            open_button.clicked.connect(lambda checked=False, target=url: QDesktopServices.openUrl(QUrl(target)))
            site_layout.addWidget(open_button)
            if username:
                copy_user = QPushButton("Copier identifiant")
                copy_user.clicked.connect(lambda checked=False, value=username: self.copy_to_clipboard(value, "Identifiant"))
                site_layout.addWidget(copy_user)
            copy_password = QPushButton("Copier mot de passe")
            copy_password.clicked.connect(lambda checked=False, site_name=name: self.copy_site_password(site_name))
            site_layout.addWidget(copy_password)
            layout.addWidget(site_card)
        layout.addStretch()

    def refresh_dashboard_servers(self):
        panel = getattr(self, "dashboard_errors", None)
        if panel is None:
            return
        panel.clear()
        for row, profile in enumerate(self.cfg.get("ssh_profiles", [])):
            alias = profile.get("alias") or profile.get("label") or f"Serveur {row+1}"
            entry = self.vps_results.get(alias)
            if not entry:
                continue
            result, error = entry
            server_type = profile.get("type", "Linux / SSH")
            message = ""
            if server_type in ("Serveur web", "AdGuard Home"):
                if error:
                    message = f"ERREUR DE CONTRÔLE — {alias} : {error}"
                elif result is None or result.returncode != 0:
                    detail = ((result.stderr or result.stdout).strip() if result else "Aucune réponse HTTP")
                    message = f"SERVEUR INACCESSIBLE — {alias} : {detail or 'Aucune réponse HTTP'}"
                elif "ADGUARD_AUTH_WARNING:" in result.stdout:
                    detail = next((line.split(":",1)[1].strip() for line in result.stdout.splitlines() if line.startswith("ADGUARD_AUTH_WARNING:")), "Identifiants refusés")
                    message = f"AUTHENTIFICATION ADGUARD À CORRIGER — {alias} : {detail}"
                elif "WEB_TLS_WARNING" in result.stdout:
                    message = f"CERTIFICAT TLS À CORRIGER — {alias}"
            elif error or result is None or result.returncode != 0:
                detail = str(error or ((result.stderr or result.stdout).strip() if result else "Aucune réponse SSH"))
                message = f"SSH INACCESSIBLE — {alias} : {detail}"
            if message:
                item = QListWidgetItem(message)
                item.setData(Qt.ItemDataRole.UserRole, alias)
                item.setToolTip("Cliquer pour ouvrir la supervision de ce serveur")
                panel.addItem(item)

    def show_page(self,key):
        if key == "sites":
            self.render_sites_page()
        elif key == "dashboard":
            self.refresh_dashboard_servers()
        self.stack.setCurrentWidget(self.page_scrolls[key]); self.title.setText(dict(ITEMS)[key])
        for name,b in self.nav.items():
            b.setProperty("active",name==key); b.style().unpolish(b); b.style().polish(b)

    def log(self,msg):
        """Journal d'activité visible en bas de fenêtre."""
        if hasattr(self, "console"):
            self.console.append(str(msg).rstrip())

    def handle_uncaught_exception(self, exc_type, exc_value, exc_tb):
        """Capture les exceptions non gérées, y compris celles des slots Qt."""
        full_traceback = "".join(traceback.format_exception(exc_type, exc_value, exc_tb))
        self.record_anomaly(exc_type.__name__, str(exc_value), full_traceback)

    def record_anomaly(self, error_type, message, full_traceback):
        timestamp = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
        record = {
            "timestamp": timestamp,
            "type": str(error_type),
            "message": str(message),
            "traceback": str(full_traceback),
        }
        try:
            ERROR_HISTORY_FILE.parent.mkdir(parents=True, exist_ok=True)
            with ERROR_HISTORY_FILE.open("a", encoding="utf-8") as history_file:
                history_file.write(json.dumps(record, ensure_ascii=False) + "\n")
        except Exception as storage_error:
            # Ne jamais masquer l'anomalie initiale si l'écriture échoue.
            self.log(f"[ANOMALIE] Impossible d'enregistrer l'historique : {storage_error}")
        self.log(f"[ANOMALIE] {timestamp} — {error_type}: {message}")
        self.log("[ANOMALIE] Traceback complet enregistré dans Historique.")
        self.refresh_error_history()

    def refresh_error_history(self):
        view = getattr(self, "history_view", None)
        if view is None:
            return
        records = []
        try:
            if ERROR_HISTORY_FILE.exists():
                for line in ERROR_HISTORY_FILE.read_text(encoding="utf-8").splitlines():
                    try:
                        records.append(json.loads(line))
                    except json.JSONDecodeError:
                        records.append({"timestamp": "Date inconnue", "type": "Entrée illisible", "message": line, "traceback": line})
        except OSError as exc:
            view.setPlainText(f"Impossible de lire l'historique : {exc}")
            return
        if not records:
            view.setPlainText("Aucune anomalie enregistrée.")
            return
        blocks = []
        for record in reversed(records):
            blocks.append(
                f"[{record.get('timestamp', 'Date inconnue')}] {record.get('type', 'Erreur')}\n"
                f"{record.get('message', '')}\n\n"
                f"{record.get('traceback', 'Traceback non disponible')}\n"
                + "=" * 90
            )
        view.setPlainText("\n".join(blocks))
        view.verticalScrollBar().setValue(0)

    def clear_error_history(self):
        answer = QMessageBox.question(
            self, "Effacer l'historique", "Supprimer définitivement toutes les anomalies enregistrées ?",
            QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No,
            QMessageBox.StandardButton.No,
        )
        if answer != QMessageBox.StandardButton.Yes:
            return
        try:
            ERROR_HISTORY_FILE.unlink(missing_ok=True)
            self.refresh_error_history()
            self.log("[Historique] Historique des anomalies effacé.")
        except OSError as exc:
            self.record_anomaly(type(exc).__name__, str(exc), traceback.format_exc())

    def resizeEvent(self, event):
        super().resizeEvent(event)
        self.layout_server_cards()

    def closeEvent(self,event):
        ans=QMessageBox.question(self,"Quitter DevCenter","Fermer DevCenter et arrêter les processus lancés ?",QMessageBox.StandardButton.Yes|QMessageBox.StandardButton.No,QMessageBox.StandardButton.Yes)
        if ans==QMessageBox.StandardButton.Yes:
            self.manager.stop_all()
            servers_module.close_all_tunnels()
            event.accept()
        else:event.ignore()

STYLE = "QTabWidget::pane{border:1px solid #465365;border-radius:7px;top:-1px;background:#171D25;} QTabBar::tab{background:#202A36;color:#AAB6C5;border:1px solid #3A4656;border-bottom:none;padding:10px 18px;margin-right:4px;border-top-left-radius:7px;border-top-right-radius:7px;font-weight:600;} QTabBar::tab:selected{background:#FF7F00;color:#15191F;border:1px solid #FF9A32;border-bottom:3px solid #FFFFFF;font-weight:800;} QTabBar::tab:hover:!selected{background:#354252;color:#FFFFFF;} QMainWindow,QWidget{background:#11151B;color:#E8EDF3;font-family:'Noto Sans';font-size:10pt;} #sidebar{background:#171D25;border-right:1px solid #29313C;} #brand{font-size:23pt;font-weight:800;} #muted{color:#98A4B3;font-size:9pt;} QPushButton#nav{text-align:left;padding:11px 13px;border:0;border-radius:7px;color:#B9C3CF;background:transparent;} QPushButton#nav:hover{background:#242D38;color:white;} QPushButton#nav[active='true']{background:#332719;color:#FF9A2F;border-left:3px solid #FF7F00;font-weight:700;} #title{font-size:20pt;font-weight:700;} #status{color:#9FE0B0;background:#1D3529;border-radius:12px;padding:7px 12px;font-size:8pt;font-weight:700;} #heading{font-size:17pt;font-weight:700;} #card{background:#1A222C;border:1px solid #2A3542;border-radius:10px;padding:12px;} #accent{color:#FF9633;font-size:15pt;font-weight:800;} #console{background:#0B0F14;border:1px solid #29313C;border-radius:8px;color:#A9D6B2;font-family:monospace;font-size:9pt;} QPushButton,QLineEdit,QComboBox,QTableWidget{background:#252F3B;border:1px solid #354252;border-radius:6px;padding:6px;color:#E8EDF3;} QHeaderView::section{background:#252F3B;color:#E8EDF3;padding:6px;} QStatusBar{color:#AAB5C2;}"
