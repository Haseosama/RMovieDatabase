"""Builds a correct VS_VERSIONINFO resource blob from scratch and patches it
into a compiled exe via the Win32 resource-update API.

Written after brcc32 (Delphi 7's resource compiler) turned out to have an
off-by-one bug in how it encodes VERSIONINFO string lengths - values were
read back missing their final character. Constructing the structure by hand
avoids relying on brcc32 for this, and gives simple, reliable control over
version bumps going forward.
"""
import struct
import sys
import win32api
import win32con

LANG_NEUTRAL = 0


def pad4(data: bytes) -> bytes:
    while len(data) % 4:
        data += b'\x00'
    return data


def wchar_z(s: str) -> bytes:
    return (s + '\0').encode('utf-16-le')


def build_string_struct(key: str, value: str) -> bytes:
    key_b = wchar_z(key)
    val_b = wchar_z(value)
    value_len_wchars = len(value) + 1  # includes null terminator, in WCHARs
    full = struct.pack('<HHH', 0, value_len_wchars, 1) + key_b
    full = pad4(full)
    full += val_b
    wlength = len(full)
    full = struct.pack('<H', wlength) + full[2:]
    return pad4(full)


def build_string_table(lang_hex: str, values: dict) -> bytes:
    key_b = wchar_z(lang_hex)
    body = struct.pack('<HHH', 0, 0, 1) + key_b
    body = pad4(body)
    for k, v in values.items():
        body += build_string_struct(k, v)
    wlength = len(body)
    body = struct.pack('<H', wlength) + body[2:]
    return pad4(body)


def build_string_file_info(lang_hex: str, values: dict) -> bytes:
    key_b = wchar_z('StringFileInfo')
    body = struct.pack('<HHH', 0, 0, 1) + key_b
    body = pad4(body)
    body += build_string_table(lang_hex, values)
    wlength = len(body)
    body = struct.pack('<H', wlength) + body[2:]
    return pad4(body)


def build_var_file_info(lang: int, codepage: int) -> bytes:
    var_key_b = wchar_z('Translation')
    var_body = struct.pack('<HHH', 0, 4, 0) + var_key_b
    var_body = pad4(var_body)
    var_body += struct.pack('<HH', lang, codepage)
    var_wlength = len(var_body)
    var_body = struct.pack('<H', var_wlength) + var_body[2:]
    var_body = pad4(var_body)

    key_b = wchar_z('VarFileInfo')
    body = struct.pack('<HHH', 0, 0, 1) + key_b
    body = pad4(body)
    body += var_body
    wlength = len(body)
    body = struct.pack('<H', wlength) + body[2:]
    return pad4(body)


def build_fixed_file_info(major, minor, release, build,
                           prod_major, prod_minor, prod_release, prod_build):
    return struct.pack('<13I',
        0xFEEF04BD,           # dwSignature
        0x00010000,           # dwStrucVersion
        (major << 16) | minor,             # dwFileVersionMS
        (release << 16) | build,           # dwFileVersionLS
        (prod_major << 16) | prod_minor,   # dwProductVersionMS
        (prod_release << 16) | prod_build, # dwProductVersionLS
        0x3F,                  # dwFileFlagsMask
        0x0,                   # dwFileFlags
        0x00040004,            # dwFileOS = VOS_NT_WINDOWS32
        0x1,                   # dwFileType = VFT_APP
        0x0,                   # dwFileSubtype
        0x0,                   # dwFileDateMS
        0x0)                   # dwFileDateLS


def build_version_info(version_tuple, product_tuple, lang, codepage, string_values):
    key_b = wchar_z('VS_VERSION_INFO')
    fixed = build_fixed_file_info(*version_tuple, *product_tuple)
    body = struct.pack('<HHH', 0, len(fixed), 0) + key_b
    body = pad4(body)
    body += fixed
    body = pad4(body)

    lang_hex = f'{lang:04x}{codepage:04x}'
    body += build_string_file_info(lang_hex, string_values)
    body += build_var_file_info(lang, codepage)

    wlength = len(body)
    body = struct.pack('<H', wlength) + body[2:]
    return pad4(body)


def set_version(exe_path, major, minor, release, build, comments):
    version_tuple = (major, minor, release, build)
    string_values = {
        'CompanyName': 'RMovieDatabase',
        'FileDescription': 'RMovieDatabase',
        'FileVersion': f'{major}.{minor}.{release}.{build}',
        'InternalName': 'RMovieDatabase',
        'OriginalFilename': 'RMovieDatabase.exe',
        'ProductName': 'RMovieDatabase',
        'ProductVersion': f'{major}.{minor}.{release}.{build}',
        'Comments': comments,
    }
    data = build_version_info(version_tuple, version_tuple, 0x409, 1252, string_values)

    h = win32api.BeginUpdateResource(exe_path, False)
    try:
        win32api.UpdateResource(h, win32con.RT_VERSION, 1, data, LANG_NEUTRAL)
        win32api.EndUpdateResource(h, False)
    except Exception:
        win32api.EndUpdateResource(h, True)
        raise


if __name__ == '__main__':
    exe_path = sys.argv[1]
    major, minor, release, build = (int(x) for x in sys.argv[2].split('.'))
    comments = sys.argv[3] if len(sys.argv) > 3 else ''
    set_version(exe_path, major, minor, release, build, comments)
    print('Version info updated:', exe_path, f'{major}.{minor}.{release}.{build}')
