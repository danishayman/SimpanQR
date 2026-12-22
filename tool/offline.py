"""Exercise the release APK on a fresh CI emulator. Never use a personal phone."""
import re
import subprocess
import time
import xml.etree.ElementTree as ET

APP = 'my.simpan.simpanqr'


def adb(*args):
    return subprocess.check_output(['adb', *args], text=True, timeout=45).strip()


def shell(*args):
    return adb('shell', *args)


def find(label, timeout=40, tap=False):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        time.sleep(1)
        if 'dumped' not in shell('uiautomator', 'dump', '/sdcard/screen.xml'):
            continue
        root = ET.fromstring(shell('cat', '/sdcard/screen.xml'))
        nodes = list(root.iter('node'))
        if label == 'Label':
            print('Picker result', [n.get('content-desc') for n in nodes if n.get('content-desc')][:10], flush=True)
        nodes.sort(key=lambda n: (n.get('class') != 'android.widget.TextView', n.get('clickable') != 'true', len(n.get('content-desc', ''))))
        for node in nodes:
            fields = [node.get(k, '').strip().lower() for k in ('content-desc','text','hint')]
            if (label == 'Label' and node.get('class') == 'android.widget.EditText') or any(field == label.lower() or (label != 'Files' and label.lower() in field) for field in fields):
                if tap:
                    x, y, right, bottom = map(int, re.findall(r'\d+', node.get('bounds')))
                    print('Selecting', label, node.get('class'), node.get('bounds'), flush=True)
                    tap_y = (y + bottom) // 2
                    if label == 'OfflineQR' and bottom-y > 220:
                        tap_y = bottom-45
                    shell('input', 'tap', str((x + right) // 2), str(tap_y))
                return True
    if 'root' in locals() and timeout > 2:
        print('Foreground', [l for l in shell('dumpsys', 'window').splitlines() if 'mCurrentFocus=' in l], flush=True)
        print('Screen', ET.tostring(root, encoding='unicode')[:3200], flush=True)
        # CI runs only with a synthetic file in an ephemeral emulator.
        print([(n.get('class'), n.get('content-desc'), n.get('text'), n.get('resource-id'))
               for n in root.iter('node') if n.get('text') or n.get('content-desc')][:35],flush=True)
    return False


def press(label):
    if not find(label, tap=True):
        raise RuntimeError('Missing control: ' + label)


def launch():
    shell('am', 'force-stop', APP)
    shell('am', 'start', '-W', '-n', APP + '/.MainActivity')
    time.sleep(4)


assert shell('getprop', 'ro.kernel.qemu') == '1'
assert 'Success' in adb('install', '-r', 'app-release.apk')
shell('cmd', 'connectivity', 'airplane-mode', 'enable')
shell('svc', 'wifi', 'disable')
assert shell('settings', 'get', 'global', 'airplane_mode_on') == '1'
adb('push', 'OfflineQR.png', '/sdcard/Download/OfflineQR.png')
shell('am', 'broadcast', '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE',
      '-d', 'file:///sdcard/Download/OfflineQR.png')
launch()
assert find('Gallery')
print('Cold launch passed in airplane mode', flush=True)
press('Files')
if not find('OfflineQR', timeout=10, tap=True):
    if not find('Show roots',timeout=4,tap=True):
        shell('input','tap','72','140')
    press('Downloads')
    press('OfflineQR')
if not find('Label',timeout=8,tap=True):
    if 'documentsui' in shell('dumpsys','window','windows').split('mCurrentFocus=')[-1][:250]:
        shell('input','keyevent','BACK')
        press('OfflineQR')
    press('Label')
shell('input', 'text', 'OfflineTest')
time.sleep(1)
if re.search(r'(mInputShown|mIsInputViewShown|isInputViewShown)=true',shell('dumpsys','input_method')):
    shell('input', 'keyevent', 'BACK')
press('Save')
assert find('Share PNG')
print('Imported and saved a synthetic QR', flush=True)
launch()
assert find('OfflineTest')
assert find('Share PNG')
print('Encrypted wallet survived force-stop and restart', flush=True)
press('Share PNG')
time.sleep(4)
assert 'ChooserActivity' in shell('dumpsys', 'activity', 'activities')
shell('input', 'keyevent', 'BACK')
assert find('OfflineTest')
print('Native share sheet opened and cancelled offline', flush=True)
press('Others')
assert find('Who do you pay often?')
assert not find('OfflineTest',timeout=2)
press('My QR codes')
assert find('OfflineTest')
print('Section isolation confirmed', flush=True)
providers = shell('dumpsys', 'appwidget')
for provider in ['Wide', 'Large']:
    assert APP + '.' + provider in providers or APP + '/.' + provider in providers
print('Both widget providers registered', flush=True)
