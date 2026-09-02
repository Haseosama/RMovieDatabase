import struct
import sys
import win32api
import win32con

def parse_ico(path):
    with open(path, 'rb') as f:
        data = f.read()
    reserved, img_type, count = struct.unpack_from('<HHH', data, 0)
    assert reserved == 0 and img_type == 1, 'not a valid .ico file'
    entries = []
    for i in range(count):
        off = 6 + i * 16
        width, height, colorcount, res, planes, bitcount, bytesInRes, imageOffset = \
            struct.unpack_from('<BBBBHHII', data, off)
        image_data = data[imageOffset:imageOffset + bytesInRes]
        entries.append({
            'width': width, 'height': height, 'colorcount': colorcount,
            'planes': planes, 'bitcount': bitcount,
            'bytes': image_data,
        })
    return entries

def build_group_icon(entries, start_id):
    header = struct.pack('<HHH', 0, 1, len(entries))
    body = b''
    for i, e in enumerate(entries):
        body += struct.pack('<BBBBHHIH',
            e['width'] if e['width'] < 256 else 0,
            e['height'] if e['height'] < 256 else 0,
            e['colorcount'], 0,
            e['planes'], e['bitcount'],
            len(e['bytes']), start_id + i)
    return header + body

LANG_NEUTRAL = 0  # MAKELANGID(LANG_NEUTRAL, SUBLANG_NEUTRAL)

def set_icon(exe_path, ico_path):
    entries = parse_ico(ico_path)
    start_id = 101
    group_icon_data = build_group_icon(entries, start_id)

    h = win32api.BeginUpdateResource(exe_path, False)
    try:
        # Replace/add the raw icon images as RT_ICON resources.
        for i, e in enumerate(entries):
            win32api.UpdateResource(h, win32con.RT_ICON, start_id + i,
                                      e['bytes'], LANG_NEUTRAL)
        # Replace the icon group Delphi named MAINICON - this is what
        # Explorer/shortcuts/taskbar actually look at for the app icon.
        # The SAVED1 group (the .amc file-type icon) is left untouched.
        win32api.UpdateResource(h, win32con.RT_GROUP_ICON, "MAINICON",
                                  group_icon_data, LANG_NEUTRAL)
        win32api.EndUpdateResource(h, False)
    except Exception:
        win32api.EndUpdateResource(h, True)
        raise

if __name__ == '__main__':
    exe_path = sys.argv[1]
    ico_path = sys.argv[2]
    set_icon(exe_path, ico_path)
    print('Icon updated:', exe_path)
