import sys, os
print('Python executable:', sys.executable)
print('sys.version:', sys.version)
try:
    import PyQt5
    from PyQt5.QtCore import QLibraryInfo
    print('PyQt5 ok')
    try:
        print('PYQT_VERSION_STR:', PyQt5.QtCore.PYQT_VERSION_STR)
        print('QT_VERSION_STR:', PyQt5.QtCore.QT_VERSION_STR)
    except Exception:
        pass
    print('PyQt5 __file__:', getattr(PyQt5, '__file__', '(no __file__)'))
    try:
        plugins = QLibraryInfo.location(QLibraryInfo.PluginsPath)
        print('QLibraryInfo.PluginsPath:', plugins)
    except Exception as e:
        print('QLibraryInfo error:', e)
except Exception as e:
    print('Import PyQt5 failed:', e)

print('QT_QPA_PLATFORM_PLUGIN_PATH:', os.environ.get('QT_QPA_PLATFORM_PLUGIN_PATH'))
print('PATH entries containing Qt/PyQt5/Qt5:')
for p in os.environ.get('PATH','').split(os.pathsep):
    if any(x in p for x in ('Qt','PyQt5','Qt5','plugins')):
        print(' -', p)

# try to locate site-packages PyQt5 plugins/platforms
import site
cands = []
if hasattr(site, 'getsitepackages'):
    cands.extend(site.getsitepackages())
cands.append(site.getusersitepackages())
for p in cands:
    p = os.path.abspath(p)
    if not os.path.isdir(p):
        continue
    qt_plugins = os.path.join(p, 'PyQt5', 'Qt', 'plugins')
    platforms = os.path.join(qt_plugins, 'platforms')
    print('\nsite-packages:', p)
    print('  plugins exists:', os.path.exists(qt_plugins))
    print('  platforms exists:', os.path.exists(platforms))
    if os.path.isdir(platforms):
        for fn in os.listdir(platforms):
            print('   -', fn)

# also search venv for platforms folder
venv_root = os.path.dirname(os.path.dirname(sys.executable))
print('\nvenv root:', venv_root)
for root, dirs, files in os.walk(venv_root):
    if os.path.basename(root).lower() == 'platforms':
        print('Found platforms dir at:', root)
        for fn in files:
            print('   file:', fn)
        break
print('\ndone')
