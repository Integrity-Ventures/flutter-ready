import json,subprocess,os
d=json.load(open('data/latest.json'))
p=[x for x in d['plugins'] if x['name']=='flutter_js'][0]
n=len(d['plugins'])
cwd=os.getcwd()
def el(src,body,cls=''):
    return f'<div class="el {cls}">{body}<span class="src">src: {src}</span></div>'
css='''*{box-sizing:border-box}body{margin:0;font:14px system-ui;background:#f6f7f9;color:#14181f;padding:14px}
.el{background:#fff;border:1px solid #cfd5de;border-radius:8px;padding:8px 10px;margin:0 0 8px}
.src{display:block;font:11px monospace;color:#0b5cad;margin-top:4px}
h1{font-size:20px;margin:0}.red{border-left:6px solid #c62828}.amber{border-left:6px solid #e0a000}
.big{font-size:26px;font-weight:700}table{width:100%;border-collapse:collapse}td{padding:3px 4px;border-top:1px solid #eee}
a{color:#0b5cad}pre{margin:0;font:12px monospace;white-space:pre-wrap}'''
dl=[el('deadlines.json deadlines[].date + title (cocoapods-readonly)','<b>CocoaPods registry read-only</b><br>Passed — 2 Dec 2026','red'),
 el('deadlines.json deadlines[].date + title (play-16kb-alignment)','<b>16 KB page size</b><br>1 Feb 2027 · <a href="https://developer.android.com/16kb-page-size">developer.android.com/16kb-page-size</a>','amber')]
cli=el('CLI output: flutter_ready check','<pre>flutter_ready check\nswiftpm: no tag, no archive (FAIL)\nalignment: 1 .so, aligned</pre>')
def idx():
    rows=''.join(f'<tr><td>{x["name"]}</td><td>{"blocked" if x["swiftpm"]["nativeIos"] and not(x["swiftpm"]["tag"] or x["swiftpm"]["archive"]) else "ok"}</td></tr>' for x in d['plugins'][:5])
    return ''.join([el('latest.json generatedAt',f'<h1>Flutter Ready board</h1>updated {d["generatedAt"][:10]}'),
     el('latest.json plugins[] (count)',f'<div class="big">{n}</div>plugins tracked'),
     *dl,
     el('latest.json plugins[].name, plugins[].swiftpm.tag / .archive / .nativeIos',f'<table>{rows}</table>'),cli])
def plug():
    s=p['swiftpm']
    return ''.join([el('latest.json plugins[].name, plugins[].version',f'<h1>{p["name"]}</h1>v{p["version"]}'),
     el('latest.json plugins[].swiftpm.tag / .archive','<b>Blocked</b> — SwiftPM tag: false, archive: false','red'),
     el('latest.json plugins[].swiftpm.nativeIos',f'Native iOS code: {str(s["nativeIos"]).lower()}'),
     el('latest.json plugins[].alignment.soFiles[].aligned / .minAlign',f'{p["alignment"]["soFiles"][0]["path"]}<br>aligned: true, minAlign 2097152'),
     el('latest.json plugins[].android.compileSdk / .agp',f'compileSdk {p["android"]["compileSdk"]}, AGP {p["android"]["agp"]}'),
     el('latest.json plugins[].downloadCount30Days / .likeCount',f'{p["downloadCount30Days"]:,} downloads (30d) · {p["likeCount"]} likes'),
     *dl,cli])
for name,fn in(('index',idx),('plugin',plug)):
    open(f'10xs/workflow/evidence/mockup-src/{name}.html','w').write(f'<style>{css}</style>{fn()}')
    for w in(1280,400):
        subprocess.run(['google-chrome','--headless','--no-sandbox','--hide-scrollbars',f'--window-size={w},800',f'--screenshot={cwd}/10xs/workflow/evidence/mockup-{name}-{w}x800.png',f'file://{cwd}/10xs/workflow/evidence/mockup-src/{name}.html'],check=True,capture_output=True)
