import os, sys
print('Before import, QT_QPA_PLATFORM_PLUGIN_PATH=', os.environ.get('QT_QPA_PLATFORM_PLUGIN_PATH'))
try:
    from PyQt5.QtCore import QLibraryInfo
    print('PYQT_VERSION_STR:', __import__('PyQt5').QtCore.PYQT_VERSION_STR)
    print('QLibraryInfo.PluginsPath:', QLibraryInfo.location(QLibraryInfo.PluginsPath))
    print('QLibraryInfo.LibrariesPath:', QLibraryInfo.location(QLibraryInfo.LibrariesPath))
    # Try to instantiate QCoreApplication without showing any window
    from PyQt5.QtWidgets import QApplication
    app = QApplication.instance() or QApplication([])
    print('QApplication created, platform name:', app.platformName())
    app.quit()
except Exception as e:
    print('Error:', e)
    raise
finally:
    print('After test, QT_QPA_PLATFORM_PLUGIN_PATH=', os.environ.get('QT_QPA_PLATFORM_PLUGIN_PATH'))
