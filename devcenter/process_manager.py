from PySide6.QtCore import QObject, QProcess, Signal

class ProcessManager(QObject):
    output = Signal(str)
    state_changed = Signal(str)

    def __init__(self, parent=None):
        super().__init__(parent)
        self.processes = {}

    def start(self, key, program, arguments=None, cwd=None):
        current = self.processes.get(key)
        if current and current.state() != QProcess.ProcessState.NotRunning:
            self.output.emit(f"[{key}] Déjà en cours.")
            return False
        process = QProcess(self)
        if cwd:
            process.setWorkingDirectory(cwd)
        process.setProcessChannelMode(QProcess.ProcessChannelMode.MergedChannels)
        process.readyReadStandardOutput.connect(
            lambda p=process, k=key: self.output.emit(
                f"[{k}] " + bytes(p.readAllStandardOutput()).decode(errors="replace")
            )
        )
        process.started.connect(lambda k=key: self.state_changed.emit(f"{k} démarré"))
        process.errorOccurred.connect(lambda error, k=key: self.output.emit(f"[{k}] Erreur : {error}"))
        process.finished.connect(lambda code, status, k=key: self._finished(k, code))
        self.processes[key] = process
        process.start(program, arguments or [])
        return True

    def stop(self, key):
        process = self.processes.get(key)
        if process and process.state() != QProcess.ProcessState.NotRunning:
            process.terminate()
            if not process.waitForFinished(2500):
                process.kill()

    def stop_all(self):
        for key in list(self.processes):
            self.stop(key)

    def _finished(self, key, code):
        self.output.emit(f"[{key}] Terminé (code {code}).")
        self.state_changed.emit(f"{key} arrêté")
