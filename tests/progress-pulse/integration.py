"""Optional developer tests only. Python 3.9+ and pwsh on Linux. No downloads."""
import concurrent.futures as cf
import datetime as dt
import hashlib
import json
from pathlib import Path
import os, platform, shutil, subprocess, tempfile, time

assert platform.system() == 'Linux' and __debug__, 'Use Linux, no -O'
ps = shutil.which('pwsh')
assert ps
src = Path(__file__).resolve().parents[2] / 'copilot' / 'progress-pulse'
clock = time.monotonic
def utc():
    return dt.datetime.now(dt.timezone.utc).isoformat()
def txt(file):
    return file.read_text('utf-8') if file.exists() else ''
def wait(check, why, timeout=9):
    end = clock()+timeout
    while clock()<end:
        if check():
            print('PASS',why,flush=True)
            return
        time.sleep(.1)
    for f in base.rglob('*.log'):
        print(f,txt(f)[-1200:])
    raise AssertionError(why)
def key(s):
    return hashlib.sha256(s.encode()).hexdigest()[:24]
def folder(s):
    return base/key(s)
def log(s):
    return txt(folder(s)/'updates.log')
def invoke(event,s=None,extra=None,raw=None,interval=1):
    data=dict(cwd='/unused',prompt='NEVER_LOG_PROMPT')
    if s is not None:
        data['sessionId']=s
    data.update(extra or {})
    cmd=[ps,'-NoProfile','-NonInteractive','-File',str(script),'-Event',event,'-IntervalSeconds',str(interval)]
    r=subprocess.run(cmd,cwd=repo.parent,text=True,input=json.dumps(data) if raw is None else raw,
                     capture_output=True,timeout=12,check=True)
    assert not r.stderr and len(r.stdout.splitlines())==1,r
    obj=json.loads(r.stdout)
    if event=='sessionStart' and s and raw is None:
        assert set(obj)=={'additionalContext'} and '~/.copilot/progress-pulse/'+key(s)+'/status.json' in obj['additionalContext'],obj
    else:
        assert obj=={},obj
    return obj
def status(s,state='working',target=None):
    t=utc()
    payload=dict(startedAt=t,updatedAt=t,state=state,done=['scan & read'],pending=[] if state=='done' else ['test'],
                 current='測試',etaMinutes={'min':2,'max':7},etaBasis='suite',blocker='need access' if state=='blocked' else None)
    target=target or folder(s)/'status.json'
    temp=target.with_suffix('.tmp')
    temp.write_text(json.dumps(payload,ensure_ascii=False),encoding='utf-8')
    temp.replace(target)

with tempfile.TemporaryDirectory() as scratch, tempfile.TemporaryDirectory(prefix="pulse [qa] & 測試 ' ") as work:
    os.environ['TMPDIR']=scratch
    repo=Path(work)/'local repo'
    shutil.copytree(src,repo/'.copilot/hooks')
    script=repo/'.copilot/hooks/progress-pulse.ps1'
    base=repo/'.copilot/progress-pulse'
    hooks=json.loads(script.with_suffix('.json').read_text())
    assert hooks['version']==1
    assert set(hooks['hooks'])=={'sessionStart','userPromptSubmitted','agentStop','sessionEnd'}
    for name,entries in hooks['hooks'].items():
        h,=entries
        assert h['powershell'].endswith("'__PULSE_SCRIPT__' -Event "+name)
        assert h['timeoutSec']==15 and h['type']=='command' and 'cwd' not in h
    print('PASS JSON and hook targets')
    a,b='same/a','same:a'
    invoke('sessionStart',a)
    assert 'START interval' not in log(a)
    (folder(a)/'watcher.pid').write_text(str(os.getpid()))
    (folder(a)/'watcher.lock').touch()
    status(a,'done')
    invoke('userPromptSubmitted',a)
    wait(lambda:'No current status' in log(a),'old done ignored, stale PID and abandoned lock harmless, spaced Unicode path')
    (folder(a)/'status.json').write_text('{"state":"done"')
    wait(lambda:'invalid status' in log(a),'partial write does not stop watcher')
    status(a)
    wait(lambda:'測試' in log(a),'recovers after replacement')
    invoke('sessionStart',b,{'initialPrompt':'NEVER_LOG_PROMPT'})
    wait(lambda:'START interval' in log(b),'session with initial prompt starts')
    invoke('sessionEnd')
    invoke('sessionEnd',raw='{bad')
    invoke('sessionStart',raw='[]')
    assert (folder(a)/'active.txt').exists() and (folder(b)/'active.txt').exists()
    assert len(txt(base/'hook-errors.log').splitlines())==3
    print('PASS missing ID and malformed events fail open without guessing')
    status(a,'done')
    wait(lambda:'FINAL done' in log(a) and not (folder(a)/'active.txt').exists(),'terminal A stops only A')
    assert (folder(b)/'active.txt').exists()
    invoke('userPromptSubmitted',a)
    wait(lambda:log(a).count('START interval')==2,'next prompt rearms')
    invoke('agentStop',a)
    wait(lambda:log(a).count('FINAL')==2,'turn end finalizes')
    invoke('sessionEnd',extra={'session_id':b})
    wait(lambda:'FINAL' in log(b),'snake case end independently stops B')
    c='concurrent'
    with cf.ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(lambda _:invoke('userPromptSubmitted',c),range(4)))
    wait(lambda:log(c).count('PULSE')>=2,'simultaneous launches produce pulses')
    assert log(c).count('START interval')==1,log(c)
    print('PASS one active watcher across 4 concurrent hook calls')
    status(c,'blocked')
    wait(lambda:'FINAL blocked' in log(c),'blocked stops')
    assert 'need access' in log(c)
    invoke('manual')
    manual=base/'manual'
    wait(lambda:'PULSE' in txt(manual/'updates.log'),'manual mode works without session marker setup')
    invoke('manualStop')
    wait(lambda:'FINAL' in txt(manual/'updates.log'),'manual stop')
    cap='cap'
    folder(cap).mkdir()
    (folder(cap)/'active.txt').write_text('2020-01-01T00:00:00.0000000+00:00')
    r=subprocess.run([ps,'-NoProfile','-File',str(script),'-Event','watch','-Key',key(cap)],capture_output=True,timeout=6,check=True)
    assert 'time limit' in log(cap) and not (folder(cap)/'active.txt').exists()
    print('PASS 12h limit with backdated start')
    assert not list(base.rglob('active.txt'))
    assert not any(txt(f) for f in Path(scratch).rglob('*.err'))
    assert not any('NEVER_LOG_PROMPT' in txt(f) for f in base.rglob('*.log'))
    assert len(txt(base/'hook-errors.log').splitlines())==3
    print('PASS no orphan markers, child errors or prompt leakage; single-object stdout')
