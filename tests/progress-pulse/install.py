"""Optional developer tests. Linux, Python 3.9+, pwsh. Isolated temporary homes."""
import json
import os
import datetime as dt
import re
import time
from pathlib import Path
import platform
import subprocess
import tempfile

assert platform.system() == "Linux" and __debug__
root = Path(__file__).resolve().parents[2]
switch = "-WithProgressPulse"
def run(*args, code=0, more=None):
    r = subprocess.run(args, cwd=root, env={**env, **(more or {})},
                       timeout=60, capture_output=True, text=True)
    assert r.returncode == code, (args, r.stdout[-1800:], r.stderr[-1400:])
    return r.stdout

def ps(script, *args, **kwargs):
    return run('pwsh', '-NoProfile', '-NonInteractive', '-File',
               'scripts/' + script + '.ps1', *args, **kwargs)

def snapshot(path):
    return {f: (f.stat().st_mtime_ns, f.stat().st_size) for f in path.rglob('*') if f.is_file()}

with tempfile.TemporaryDirectory(prefix="pulse installer ") as scratch:
    home = Path(scratch)/"Lee's $test [a] & 公司"
    home.mkdir()
    env = dict(os.environ, HOME=str(home), APPDATA=str(home / 'appdata'))
    env.pop('COPILOT_HOME',None)
    folder = home/'.copilot'
    ins, ver = 'install-skills', 'verify-install'
    assert 'WOULD INSTALL' in ps(ins, switch, '-DryRun')
    assert 'WOULD ADD' in ps(ins, switch, '-Check', code=1)
    ps(ins, switch, '-Project', str(home/'project'), code=1)
    ps(ins, switch, '-Target', str(home/'custom'), code=1)
    ps(ins, switch, more={'COPILOT_HOME':str(home/'elsewhere')}, code=1)
    assert not folder.exists()
    print('PASS read-only previews, incompatible scopes rejected')
    assert 'added:56 ' in ps(ins)
    assert not (folder/'hooks').exists()
    assert 'RESULT: PASS' in ps(ver)
    assert 'Pulse missing' in ps(ver, switch, code=1)
    print('PASS default personal install is skills only')
    hooks = folder/'hooks'
    hooks.mkdir()
    other = hooks/'existing.json'
    other.write_text('{}')
    (folder/'skills/other').mkdir()
    assert 'up-to-date:56 ' in ps(ins,switch)
    assert 'RESULT: PASS' in ps(ver,switch)
    h = json.loads((hooks/'progress-pulse.json').read_text())['hooks']
    assert len(h)==5 and 'postToolUse' in h
    for e,(c,) in h.items():
        assert c['powershell']=="& '"+str(hooks/'progress-pulse.ps1').replace("'","''")+"' -Event "+e
    print('PASS generated personal hook commands, paths with special characters')
    # Run actual generated commands. A mock hook payload replaces VS Code.
    # Keep output redirection outside the bracketed path on Linux.
    env['TMPDIR']=scratch
    def call(event):
        r=subprocess.run(['pwsh','-NoProfile','-NonInteractive','-Command',h[event][0]['powershell']],
                         cwd=root,env=env,input='{"sessionId":"office"}',text=True,
                         capture_output=True,timeout=9,check=True)
        assert not r.stderr and len(r.stdout.splitlines())==1,r
        return json.loads(r.stdout)
    text=call('sessionStart')['additionalContext']
    match=re.search(r'progress-pulse/([0-9a-f]{24})/status.json',text)
    state=folder/'progress-pulse'/match[1]
    flag=state.parent/'test-10s.flag'
    flag.touch()
    assert call('userPromptSubmitted')=={}
    assert call('postToolUse')=={}
    t=dt.datetime.now(dt.timezone.utc).isoformat()
    status=dict(state='working',startedAt=t,updatedAt=t,done=['setup'],pending=['wait'],
                current='timer test',etaMinutes=dict(min=0,max=1),etaBasis='25s wait')
    (state/'status.json').write_text(json.dumps(status))
    def mark(action,*args):
        return run('pwsh','-NoProfile','-File',str(hooks/'progress-pulse.ps1'),
                   '-Event','checkpoint','-Key',match[1],'-Order','w01','-Rev','1',
                   '-Action',action,*args)
    token=mark('Start').split('turn=')[1].split('.')[0]
    err=['-Turn',token,'-Kind','test','-Signature','101']
    assert 'OK' in mark('Error',*err)
    assert 'WARN test' in mark('Error',*err)
    assert 'WARN test' in call('postToolUse')['additionalContext']
    assert call('postToolUse')=={}
    assert 'WARN test' in mark('Check','-Turn',token)
    assert 'STOP' in mark('Hold','-Turn',token)
    print('PASS installed smoke with repeated test error, root context and checkpoint fallback')
    time.sleep(11)
    status.update(state='done',current='complete',pending=[],updatedAt=dt.datetime.now(dt.timezone.utc).isoformat())
    (state/'status.json').write_text(json.dumps(status))
    assert call('agentStop')=={}
    time.sleep(2.5)
    assert call('sessionEnd')=={}
    flag.unlink()
    log=(state/'updates.log').read_text()
    assert 'START interval=10s' in log and 'PULSE working | ETA ' in log and 'FINAL done' in log,log
    assert 'setup' in log and 'wait' in log and not (state/'active.txt').exists()
    print('PASS all five installed shell commands and ten-second flag')
    before = snapshot(folder)
    ps(ins,switch,'-Check')
    assert 'up-to-date:56 ' in ps(ins,switch)
    assert snapshot(folder)==before
    print('PASS byte and timestamp idempotence')
    changed = hooks/'commander-watch.ps1'
    original = changed.read_bytes()
    changed.write_text('local edit')
    assert 'Pulse missing' in ps(ver,switch,code=1)
    assert 'WOULD INSTALL' in ps(ins,switch,'-Check',code=1)
    assert changed.read_text()=='local edit'
    ps(ins,switch)
    assert changed.read_bytes()==original
    assert next(folder.glob('skills-backup/*/pulse/hooks/commander-watch.ps1')).read_text()=='local edit'
    assert other.read_text()=='{}' and (folder/'skills/other').is_dir()
    print('PASS detects, backs up and repairs drift while preserving unrelated files')
    dup = home/'an app' / '.github/skills/progress'
    dup.mkdir(parents=True)
    assert 'progress@workspace/.github/skills' in ps(ver,switch,'-Workspace',str(home/'an app'))
    print('PASS detects duplicate workspace copy')
    proj=home/'demo'
    args=['-Project',str(proj),'-Only','progress','-WithInstructions']
    ps(ins,*args)
    inst=proj/'.github/copilot-instructions.md'
    inst.write_text('Other rules 測試\n'+inst.read_text()+'Tail\n',encoding='utf-8')
    first=inst.read_bytes()
    ps(ins,*args)
    ps(ins,*args,'-Check')
    assert inst.read_bytes()==first and inst.read_text().count('BEGIN adhd-combo core')==1
    print('PASS project core merges once, preserves surrounding Unicode')
    ps(ins,switch,'-Only','progress',more={'COPILOT_HOME':str(folder)})
    (hooks/'commander-watch.ps1').unlink()
    (hooks/'commander-watch.ps1').symlink_to(other)
    ps(ins,switch,code=1)
    assert other.read_text()=='{}'
    print('PASS linked Pulse file rejected')
    shell = home/'shell'
    shell.mkdir()
    env['HOME']=str(shell)
    assert 'added:56 ' in run('sh','scripts/install-skills.sh')
    assert 'up-to-date:56 ' in run('sh','scripts/install-skills.sh','--check')
    assert 'RESULT: PASS' in run('sh','scripts/verify-install.sh')
    assert not (shell/'.copilot/hooks').exists()
    print('PASS shell installers and verifier cover 56 skills without hooks')
