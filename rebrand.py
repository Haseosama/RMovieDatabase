import re
import sys
import os

ROOT = r"C:\Users\ShadowDSama\Desktop\Projet Application Android\AMC\amc_sources"

TARGET_DIRS = [
    os.path.join(ROOT, "Movie Catalog"),
    os.path.join(ROOT, "Common"),
    os.path.join(ROOT, "rkSmartViewPack"),
]

KEYWORDS = ["ant movie catalog", "antoine potten", "mickaël vanneufville", "micka\xebl vanneufville", "antp.be"]

HEADER_RE = re.compile(r"^\(\*{10,}.*?\*\)\s*", re.DOTALL)

def has_keyword(text):
    low = text.lower()
    return any(k in low for k in KEYWORDS)

def strip_header(content):
    m = HEADER_RE.match(content)
    if m and has_keyword(m.group(0)):
        return content[m.end():].lstrip('\r\n')
    return content

def rebrand_text(content):
    # Exact-phrase rename of the product name, case-preserving common variants.
    content = content.replace("Ant Movie Catalog", "RMovieDatabase")
    content = content.replace("ANT MOVIE CATALOG", "RMOVIEDATABASE")
    return content

def process_file(path):
    with open(path, 'rb') as f:
        raw = f.read()
    try:
        text = raw.decode('cp1252')
    except UnicodeDecodeError:
        text = raw.decode('latin1')
    original = text
    text = strip_header(text)
    text = rebrand_text(text)
    if text != original:
        with open(path, 'wb') as f:
            f.write(text.encode('cp1252'))
        return True
    return False

def main():
    changed = []
    for d in TARGET_DIRS:
        for root, dirs, files in os.walk(d):
            for fn in files:
                if fn.lower().endswith(('.pas', '.dfm', '.dpr')):
                    path = os.path.join(root, fn)
                    with open(path, 'rb') as f:
                        raw = f.read()
                    try:
                        text = raw.decode('cp1252')
                    except UnicodeDecodeError:
                        text = raw.decode('latin1')
                    if has_keyword(text):
                        if process_file(path):
                            changed.append(path)
    print(f"Changed {len(changed)} files")
    for p in changed:
        print(" ", p)

if __name__ == '__main__':
    main()
