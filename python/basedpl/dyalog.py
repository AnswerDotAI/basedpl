"""Run Dyalog APL through RIDE for reference checks.

Import `Apl` and `AplError` from `basedpl.dyalog`. Sessions return Dyalog output or JSON-converted Python values, not BPL arrays. Importing this module does not start Dyalog or register notebook magics.

Install Dyalog separately. The examples use a local interpreter and run with `ship-test --flags dyalog`. The default test run skips them.

Docs: https://bpl.fast.ai/dyalog.md"""

import atexit, json, os, re, socket, subprocess
from pathlib import Path
from shutil import which
from fastcore.basics import store_attr
from .notebooks import AplOut

__all__ = ['find_dyalog', 'start_dyalog', 'ride_send', 'ride_recv', 'AplError', 'AplPrompt', 'ride_run', 'Apl']


def find_dyalog():
    "Locate the Dyalog interpreter binary"
    if p:=which('mapl') or which('dyalog'): return p
    apps = sorted(Path('/Applications').glob('Dyalog-*.app'))
    if apps: return str(apps[-1]/'Contents/Resources/Dyalog/mapl')
    vers = sorted(Path('/opt/mdyalog').glob('*/*/*/mapl'))
    if vers: return str(vers[-1])
    raise FileNotFoundError('Dyalog APL not found: install it from dyalog.com')


def start_dyalog(
    dyalog=None, # Path to the interpreter binary; `find_dyalog()` result if None
    timeout=10, # Socket timeout during the startup handshake, in seconds
):
    "Spawn a Dyalog interpreter that connects to a local socket over RIDE; return `(socket,Popen)`"
    if not dyalog: dyalog = find_dyalog()
    with socket.create_server(('127.0.0.1', 0)) as lsn:
        lsn.settimeout(timeout)
        port = lsn.getsockname()[1]
        env = os.environ | dict(RIDE_INIT=f'CONNECT:127.0.0.1:{port}', RIDE_SPAWNED='1', MAXAPLCORES=os.environ.get('MAXAPLCORES','0'),
            DYALOGQUIETUCMDBUILD='1', DYALOG_LINEEDITOR_MODE='1', ENABLE_CEF='0', LOG_FILE_INUSE='0')
        dn = subprocess.DEVNULL
        proc = subprocess.Popen([dyalog], env=env, stdin=dn, stdout=dn, stderr=dn)
        try: sock,_ = lsn.accept()
        except BaseException:
            proc.kill()
            proc.wait()
            raise
    sock.settimeout(timeout)
    return sock,proc


def ride_send(sock, msg):
    "Send one RIDE message: a handshake `str`, or a `[cmd,args]` list sent as JSON"
    if not isinstance(msg,str): msg = json.dumps(msg, separators=(',',':'))
    b = ('RIDE'+msg).encode()
    sock.sendall((len(b)+4).to_bytes(4,'big')+b)


def _recvall(sock, n):
    parts = []
    while n:
        b = sock.recv(n)
        if not b: raise ConnectionError('Dyalog closed the connection')
        parts.append(b)
        n -= len(b)
    return b''.join(parts)


def ride_recv(sock):
    "Receive one RIDE message, JSON-decoded unless it's a handshake string"
    hdr = _recvall(sock, 8)
    assert hdr[4:8]==b'RIDE', f"Bad RIDE header: {hdr}"
    msg = _recvall(sock, int.from_bytes(hdr[:4],'big')-8).decode()
    msg = re.sub(r'[\x00-\x1f]', lambda m: f'\\u{ord(m[0]):04x}', msg)
    return json.loads(msg) if msg[0]=='[' else msg


class AplError(Exception):
    "A Dyalog diagnostic; `reset=True` means the interpreter was replaced and its workspace was lost"
    def __init__(self, msg, reset=False):
        super().__init__(msg)
        self.reset = reset


class AplPrompt(Exception):
    "A non-ready prompt: 2=⎕ input, 3=incomplete input, 4=⍞ input"
    def __init__(self, ptype):
        super().__init__(f'prompt type {ptype}')
        self.ptype = ptype


def ride_run(sock, code):
    "Run APL lines; return `(output,errno)` once the session is ready again"
    lines = [l for l in code.splitlines() if l.strip()]
    ride_send(sock, ['Execute',{'text':'\n'.join(lines)+'\n','trace':0}])
    out,err,pending = '',0,len(lines)
    while True:
        m,a = ride_recv(sock)
        if m=='AppendSessionOutput':
            if a['type']==14: pending -= 1
            elif a['type']!=1: out += a['result']
        elif m=='HadError': err = a['error']
        elif m=='SetPromptType' and a['type']!=0 and not pending:
            if a['type']!=1: raise AplPrompt(a['type'])
            return out,err


def _apljson(v):
    "An APL expression that evaluates to the Python value `v`"
    return "⎕JSON'" + json.dumps(v).replace("'", "''") + "'"


def _handshake(sock):
    supported, using = 'SupportedProtocols=2', 'UsingProtocol=2'
    if ride_recv(sock) != supported: raise ConnectionError(f'Dyalog did not offer {supported}')
    ride_send(sock, supported)
    ride_send(sock, using)
    if ride_recv(sock) != using: raise ConnectionError(f'Dyalog did not confirm {using}')
    ride_send(sock, ['Identify',{'apiVersion':1,'identity':1}])
    _,info = ride_recv(sock)
    ride_send(sock, ['SetPW',{'pw':32767}])
    while True:
        m,a = ride_recv(sock)
        if m=='SetPromptType' and a['type']==1: break
    sock.settimeout(None)
    return info


class Apl:
    "A Dyalog APL session over the RIDE protocol"
    def __init__(self, dyalog=None, timeout=10):
        store_attr()
        self._connect()

    def _connect(self):
        self.sock,self.proc = start_dyalog(self.dyalog, self.timeout)
        try: self.info = _handshake(self.sock)
        except BaseException:
            self.close()
            raise
        atexit.register(self.close)

    def close(self):
        "Shut down the interpreter and close the connection"
        atexit.unregister(self.close)
        try: ride_send(self.sock, ['Exit',{'code':0}])
        except OSError: pass
        self.sock.close()
        try: self.proc.wait(3)
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()

    def __enter__(self): return self
    def __exit__(self, *args): self.close()

    def run(self, code):
        "Run `code`, returning session output; raises `AplError` on APL errors"
        try: out,err = ride_run(self.sock, code)
        except AplPrompt as e:
            if e.ptype in (2,4):
                ride_run(self.sock, '→' if e.ptype==2 else '')
                raise AplError('Input via ⎕ or ⍞ is not supported in basedpl.dyalog') from None
            self.close()
            self._connect()
            raise AplError('Incomplete input wedged the Dyalog interpreter; started a fresh session (workspace lost). See Dyalog/ride#1401',
                reset=True) from None
        if err: raise AplError(out)
        return out

    def __call__(self, code):
        "Run `code`, returning displayable session output, or None if there is none"
        return AplOut(self.run(code)) or None

    def pyval(self, expr):
        "Evaluate `expr` and return its JSON-converted Python value"
        return json.loads(self.run(f"1(⎕JSON⍠'HighRank' 'Split')({expr})"))

    def __getitem__(self, expr): return self.pyval(expr)
    def __setitem__(self, nm, v): self.run(f'{nm}←{_apljson(v)}')

    def fn(self, code):
        "A Python callable applying APL function `code` monadically or dyadically"
        def f(*args):
            if len(args)==1: return self.pyval(f'({code}){_apljson(args[0])}')
            a,w = args
            return self.pyval(f'({_apljson(a)})({code}){_apljson(w)}')
        return f
