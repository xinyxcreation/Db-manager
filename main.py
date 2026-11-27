import sys
from PySide6.QtWidgets import QApplication
from devcenter.window import MainWindow

app = QApplication(sys.argv)
app.setApplicationName("DevCenter")
window = MainWindow()
window.show()
sys.exit(app.exec())
