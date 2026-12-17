'use strict';

// Disposable local browser integration support. Never attaches to a user profile.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const { spawn } = require('node:child_process');
const { createHash } = require('node:crypto');

const delay = milliseconds => new Promise(resolve => setTimeout(resolve, milliseconds));

class LocalBrowser {
  constructor(root, { port = 18768, debugPort = 0 } = {}) {
    this.root = root;
    this.port = port;
    this.debugPort = debugPort;
    this.base = `http://localhost:${port}/`;
    this.webCompiler = process.env.GLEEC_TEST_WEB_COMPILER ?? 'javascript';
    assert.ok(['javascript','wasm'].includes(this.webCompiler), 'Select javascript or wasm for browser acceptance');
    this.profile = fs.mkdtempSync(path.join(os.tmpdir(), 'gleec-browser-release-'));
    this.events = new Set();
    this.pending = new Map();
    this.sequence = 0;
    this.downloads = path.join(this.profile, 'test-downloads');
    fs.mkdirSync(this.downloads);
  }

  async serve({previousBuild} = {}) {
    const hosted = process.env.GLEEC_TEST_HOSTED_URL;
    if (hosted) {
      assert.equal(previousBuild, undefined, 'Build switching is local only');
      assert.equal(this.webCompiler, 'javascript', 'Hosted acceptance requires the deployed JavaScript build');
      const target = new URL(hosted);
      assert.equal(target.protocol, 'https:');
      assert.match(target.hostname, /^(?:walletrc|gleec-wallet-official)--pull-\d+-merge-(?:[a-f0-9]{7,40}-)?[a-z0-9]{6,40}\.web\.app$/);
      assert.equal(target.pathname, '/');
      assert.equal(target.search + target.hash + target.username + target.password + target.port, '');
      const expected = process.env.GLEEC_TEST_EXPECTED_BUILD_SHA256;
      assert.match(expected ?? '', /^[a-f0-9]{64}$/, 'Hosted checks require an independently verified bundle digest');
      this.base = target.href;
      const response = await fetch(new URL('main.dart.js', this.base));
      assert.equal(response.status, 200);
      const actual = createHash('sha256').update(Buffer.from(await response.arrayBuffer())).digest('hex');
      assert.equal(actual, expected, 'The hosted app must match the approved build');
      this.buildFingerprint = actual;
      return;
    }
    const isWasm = this.webCompiler === 'wasm';
    const source = path.join(this.root, isWasm ? 'build/web-wasm' : 'build/web');
    const entrypoint = isWasm ? 'main.dart.wasm' : 'main.dart.js';
    const currentBuild = this.snapshotBuild(source, entrypoint, 'compiled-fixture');
    this.buildFingerprint = currentBuild.fingerprint;
    if(process.env.GLEEC_TEST_EXPECTED_BUILD_SHA256){
      assert.equal(this.buildFingerprint,process.env.GLEEC_TEST_EXPECTED_BUILD_SHA256,
        'Use only the exact release build approved for this regression round');
    }
    let build = currentBuild.directory;
    if (previousBuild) {
      const legacy = this.snapshotBuild(previousBuild, 'main.dart.js', 'legacy-fixture');
      assert.ok(fs.existsSync(path.join(legacy.directory, 'services/wallet_credentials.js')),
        'Use a compiled build with the pre-Dart JavaScript vault');
      build = legacy.directory;
    }
    const hosting = JSON.parse(fs.readFileSync(path.join(this.root, 'firebase.json'))).hosting;
    const headers = Object.fromEntries(hosting.headers.find(item => item.source === '**').headers
      .map(item => [item.key, item.value]));
    const mime = { '.html':'text/html', '.js':'text/javascript', '.mjs':'text/javascript', '.json':'application/json',
      '.wasm':'application/wasm', '.svg':'image/svg+xml', '.png':'image/png', '.webp':'image/webp',
      '.jpg':'image/jpeg', '.ttf':'font/ttf', '.otf':'font/otf', '.woff2':'font/woff2', '.css':'text/css' };
    this.server = http.createServer((request, response) => {
      let filename;
      try {
        const pathname = decodeURIComponent(new URL(request.url, this.base).pathname);
        filename = path.resolve(build, `.${pathname}`);
        if (!filename.startsWith(`${build}${path.sep}`) && filename !== build) throw new Error('Path');
        if (fs.existsSync(filename) && fs.statSync(filename).isDirectory()) filename = path.join(filename, 'index.html');
        if (!fs.existsSync(filename) && !path.extname(filename)) filename = path.join(build, 'index.html');
        if (!fs.existsSync(filename)) { response.writeHead(404, headers); response.end(); return; }
      } catch (_) { response.writeHead(400); response.end(); return; }
      response.writeHead(200, { ...headers, 'Content-Type': filename.endsWith('apple-app-site-association')
        ? 'application/json' : mime[path.extname(filename)] ?? 'application/octet-stream',
        'Cache-Control':'no-cache', 'Content-Length':fs.statSync(filename).size });
      fs.createReadStream(filename).pipe(response);
    });
    await new Promise((resolve, reject) => { this.server.once('error', reject); this.server.listen(this.port, '127.0.0.1', resolve); });
    this.base = `http://localhost:${this.server.address().port}/`;
    return () => { build = currentBuild.directory; };
  }

  snapshotBuild(source, entrypoint, label) {
    assert.ok(fs.existsSync(path.join(source, 'main.dart.js')), 'Build the release app first');
    assert.ok(fs.existsSync(path.join(source, entrypoint)), 'Build the selected release compiler first');
    assert.equal(fs.existsSync(path.join(source, 'assets/assets/debug_data.json')),false,
      'Stop: rebuild with the explicit public asset manifest before browser validation');
    for(const name of ['AssetManifest.bin','AssetManifest.json','AssetManifest.bin.json']){
      const filename=path.join(source,'assets',name);
      if(!fs.existsSync(filename))continue;
      let manifest=fs.readFileSync(filename);
      if(name.endsWith('.bin.json'))manifest=Buffer.from(JSON.parse(manifest.toString('utf8')),'base64');
      assert.equal(manifest.includes(Buffer.from('assets/debug_data.json')),false,
        'Stop: the compiled asset manifest still advertises a private fixture');
    }
    const digest = filename => createHash('sha256').update(fs.readFileSync(filename)).digest('hex');
    const fingerprint = digest(path.join(source, entrypoint));
    const directory = path.join(this.profile, label);
    fs.cpSync(source, directory, {recursive:true,dereference:true});
    assert.equal(digest(path.join(source, entrypoint)), fingerprint,
      'Wait for the shared Flutter build to finish before taking a fixture snapshot');
    assert.equal(digest(path.join(directory, entrypoint)), fingerprint);
    return {directory, fingerprint};
  }

  async launch() {
    const binary = process.env.GLEEC_TEST_CHROME ?? (process.platform === 'darwin'
      ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' : '/usr/bin/google-chrome');
    assert.ok(fs.existsSync(binary), 'Set GLEEC_TEST_CHROME to an installed Chrome executable');
    // Chrome chooses a free port and reports it in this disposable profile.
    const activePortFile = path.join(this.profile, 'DevToolsActivePort');
    if (this.debugPort === 0) fs.rmSync(activePortFile, {force:true});
    const flags = ['--headless=new', '--no-first-run', '--no-default-browser-check',
      '--disable-background-networking', '--disable-component-update', '--disable-sync',
      `--remote-debugging-port=${this.debugPort}`, `--user-data-dir=${this.profile}`];
    // Match Flutter's web driver for the local fixture on the hosted Linux runner.
    if (process.platform === 'linux' && process.env.GLEEC_TEST_CHROME_NO_SANDBOX === 'true' &&
        !process.env.GLEEC_TEST_HOSTED_URL) {
      flags.push('--no-sandbox');
    }
    this.process = spawn(binary, [...flags, 'about:blank'], {stdio:['ignore', 'ignore', 'pipe']});
    let launchError;
    this.process.once('error', error => { launchError = error; });
    let version;
    let startupStderr = '';
    this.process.stderr.on('data', chunk => {
      if (!version) startupStderr = (startupStderr + chunk).slice(-4096);
    });
    this.process.stderr.unref?.();
    const startupFailure = message => {
      const causes = [
        [/No usable sandbox|Failed to move to new namespace|SUID sandbox helper/i, 'sandbox initialization'],
        [/error while loading shared libraries|cannot open shared object file/i, 'missing shared library'],
        [/Address already in use|bind\(\) failed/i, 'debug port binding'],
        [/crashpad_handler.*(?:Permission denied|requires --database)/i, 'crash reporter initialization'],
      ];
      const cause = causes.find(([pattern]) => pattern.test(startupStderr))?.[1];
      return new Error(cause ? `${message}. Chrome reported ${cause}.` : message);
    };
    const deadline = performance.now() + 30000;
    for (let port = this.debugPort; performance.now() < deadline; await delay(100)) {
      if (launchError) throw startupFailure(`Could not start isolated Chrome (${launchError.code ?? launchError.name})`);
      const exit = this.process.exitCode ?? this.process.signalCode;
      if (exit != null) throw startupFailure(`Isolated Chrome exited during startup (${exit})`);

      try {
        if (port === 0) {
          const value = Number(fs.readFileSync(activePortFile, 'utf8').split('\n')[0]);
          if (!Number.isInteger(value) || value < 1 || value > 65535) continue;
          port = value;
        }
        const response = await fetch(`http://127.0.0.1:${port}/json/version`, {
          signal: AbortSignal.timeout(1000),
        });
        if (!response.ok) continue;
        const candidate = await response.json();
        if (typeof candidate?.webSocketDebuggerUrl === 'string') {
          version = candidate;
          break;
        }
      } catch (_) {
        // Chrome may still be writing the marker or opening its endpoint.
      }
    }
    if (!version) throw startupFailure('Isolated Chrome did not expose a local debugging endpoint within 30 seconds');
    this.version = version.Browser;
    this.socket = new WebSocket(version.webSocketDebuggerUrl);
    this.socket.addEventListener('message', ({data}) => {
      const message=JSON.parse(data);
      if (message.id) {
        const request=this.pending.get(message.id); this.pending.delete(message.id);
        clearTimeout(request?.timer);
        if (message.error) request?.reject(new Error(`CDP command failed (${request.method}, ${message.error.code})`));
        else request?.resolve(message.result);
      } else for (const listener of this.events) listener(message);
    });
    await new Promise((resolve,reject)=>{this.socket.addEventListener('open',resolve,{once:true});this.socket.addEventListener('error',reject,{once:true});});
    await this.command('Browser.setDownloadBehavior', {behavior:'allow', downloadPath:this.downloads, eventsEnabled:true});
  }

  command(method, params={}, sessionId) {
    return new Promise((resolve,reject)=>{
      const id=++this.sequence;
      const timer=setTimeout(()=>{this.pending.delete(id);reject(new Error(`CDP command timeout: ${method}`));},30000);
      this.pending.set(id,{resolve,reject,timer,method});
      this.socket.send(JSON.stringify({id,method,params,...(sessionId?{sessionId}:{})}));
    });
  }

  async page({ initialize, existing = false }={}) {
    const targets=existing ? (await this.command('Target.getTargets')).targetInfos : [];
    const target=targets.find(item=>item.type==='page'&&item.url.startsWith(this.base)) ??
      await this.command('Target.createTarget',{url:'about:blank'});
    const {sessionId}=await this.command('Target.attachToTarget',{targetId:target.targetId,flatten:true});
    const send=(method,params)=>this.command(method,params,sessionId);
    const evaluate=async expression=>{
      const result=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true,userGesture:true});
      if(result.exceptionDetails)throw new Error(`Browser fixture evaluation failed (${result.exceptionDetails.exception?.className??'unknown'})`);
      return result.result.value;
    };
    const page={targetId:target.targetId,sessionId,send,evaluate};
    this.events.add(message=>{
      if(message.sessionId===sessionId&&message.method==='Page.javascriptDialogOpening'&&message.params.type==='beforeunload') {
        send('Page.handleJavaScriptDialog',{accept:true}).catch(()=>{});
      }
    });
    await send('Page.enable'); await send('Runtime.enable'); await send('Network.enable');
    await send('Page.setLifecycleEventsEnabled',{enabled:true});
    await send('Emulation.setDeviceMetricsOverride',{width:1280,height:1000,deviceScaleFactor:1,mobile:false});
    await send('Emulation.setFocusEmulationEnabled',{enabled:true});
    // Mimics a slower CI runner locally, e.g. GLEEC_TEST_CPU_THROTTLE=6.
    const throttle=Number(process.env.GLEEC_TEST_CPU_THROTTLE??1);
    if(throttle>1)await send('Emulation.setCPUThrottlingRate',{rate:throttle});
    await send('Page.bringToFront');
    if(initialize) await send('Page.addScriptToEvaluateOnNewDocument',{source:initialize});
    return page;
  }

  async navigate(page, url=this.base) {
    const readyLoaders=new Set();
    const listener=message=>{
      if(message.sessionId===page.sessionId&&message.method==='Page.lifecycleEvent'&&
        ['DOMContentLoaded','load'].includes(message.params.name))readyLoaders.add(message.params.loaderId);
    };
    this.events.add(listener);
    try {
      const response=await page.send('Page.navigate',{url});
      assert.equal(response.errorText,undefined,'Local fixture navigation must succeed');
      // A navigation response can precede document replacement. Never let the
      // next semantic lookup operate on the departing wallet's stale DOM.
      if(response.loaderId){
        const deadline=performance.now()+30000;
        while(!readyLoaders.has(response.loaderId)&&performance.now()<deadline)await delay(50);
        assert.ok(readyLoaders.has(response.loaderId),'The new local document must finish parsing');
      }
    }finally{this.events.delete(listener);}
  }

  async wait(page, expression, {timeout=30000, label='browser condition'}={}) {
    const until=performance.now()+timeout;
    while(performance.now()<until){
      try {const result=await page.evaluate(expression);if(result)return result;} catch(_) {}
      await delay(100);
    }
    throw new Error(`Timed out waiting for ${label}`);
  }

  async semantics(page, compiler = this.webCompiler) {
    await this.wait(page,"document.querySelector('flt-semantics-placeholder')||document.querySelector('[role=button]')",{label:'Flutter semantics'});
    if (compiler === 'wasm') {
      const loaded = await page.evaluate("performance.getEntriesByType('resource').map(entry=>new URL(entry.name).pathname)");
      assert.ok(loaded.includes('/main.dart.wasm'), 'The acceptance flow must load the Dart2Wasm application');
      assert.equal(loaded.includes('/main.dart.js'), false, 'JavaScript fallback must not satisfy Wasm acceptance');
    }
    await page.evaluate("document.querySelector('flt-semantics-placeholder')?.click(); true");
  }

  // Reports the document as hidden (or restores the real state) and fires
  // 'visibilitychange', which Flutter web and the credential bridge read as
  // leaving or returning to the app. The renderer keeps painting, so the
  // privacy cover can be observed; a real background tab stops drawing frames.
  // A window blur alone no longer covers the wallet on desktop or web.
  async visibility(page, state) {
    assert.ok(['hidden','visible'].includes(state),'Select hidden or visible');
    await page.evaluate(state==='hidden'
      ? "(()=>{Object.defineProperty(document,'visibilityState',{configurable:true,get:()=>'hidden'});Object.defineProperty(document,'hidden',{configurable:true,get:()=>true});document.dispatchEvent(new Event('visibilitychange'));return true;})()"
      : "(()=>{delete document.visibilityState;delete document.hidden;if(document.visibilityState!=='visible')throw new Error('The fixture tab is not in front');document.dispatchEvent(new Event('visibilitychange'));return true;})()");
  }

  async buttons(page) {
    return page.evaluate("Array.from(document.querySelectorAll('[role=button]')).map(el=>el.getAttribute('aria-label')||el.textContent||'')");
  }

  async click(page, label, {pointer=false}={}) {
    const expression=`Array.from(document.querySelectorAll('[role=button],[role=switch],[role=checkbox],[role=radio]')).find(el=>{
      const bounds=el.getBoundingClientRect();
      return (el.getAttribute('aria-label')||el.textContent||'').trim()===${JSON.stringify(label)}
        &&el.getAttribute('aria-disabled')!=='true'&&!el.closest('[aria-hidden=true]')
        &&bounds.width>0&&bounds.height>0;
    })`;
    // A semantics node can precede the route's painted, interactive frame.
    // Navigate and activate like a real user: settle the painted target and
    // scroll it into view, then click exactly once. Never retry the action or
    // an OS ceremony. These waits belong to this driver, not the application.
    const deadline=performance.now()+30000;
    let candidate;
    let stableSince=0;
    while(performance.now()<deadline){
      const point=await page.evaluate(`(()=>{
        const element=${expression};
        if(!element||element.getAttribute('aria-disabled')==='true'||element.closest('[aria-hidden=true]'))return null;
        const r=element.getBoundingClientRect();if(r.width<=0||r.height<=0)return null;
        const x=r.x+r.width/2,y=r.y+r.height/2;
        const inView=x>=0&&y>=0&&x<innerWidth&&y<innerHeight;
        const hit=inView?document.elementFromPoint(x,y):null;
        return {x,y,id:element.id,inView,hit:!!hit&&(hit===element||element.contains(hit)),
          scrollX:Math.max(1,Math.min(innerWidth-1,x)),scrollY:Math.max(1,Math.min(innerHeight-1,y))};
      })()`);
      if(point&&!point.inView){
        candidate=undefined;
        await page.send('Input.dispatchMouseEvent',{type:'mouseWheel',x:point.scrollX,y:point.scrollY,
          deltaX:0,deltaY:point.y<0?-400:400});
        await delay(150);continue;
      }
      if(!point?.hit){candidate=undefined;await delay(100);continue;}
      const same=candidate&&point.id===candidate.id&&Math.abs(point.x-candidate.x)<0.5&&Math.abs(point.y-candidate.y)<0.5;
      if(!same){candidate=point;stableSince=performance.now();}
      else if(performance.now()-stableSince>=500){
        if(pointer){
          await page.send('Input.dispatchMouseEvent',{type:'mousePressed',button:'left',clickCount:1,x:point.x,y:point.y});
          await page.send('Input.dispatchMouseEvent',{type:'mouseReleased',button:'left',clickCount:1,x:point.x,y:point.y});
        }else{
          await page.evaluate(`(()=>{const element=${expression};if(!element||element.id!==${JSON.stringify(point.id)}||element.getAttribute('aria-disabled')==='true')throw new Error('Control changed before activation');element.click();return true;})()`);
        }
        return;
      }
      await delay(100);
    }
    // Report only public control shape. Field values, page text and wallet
    // credentials must never enter browser acceptance logs.
    const shape=await page.evaluate(`Array.from(document.querySelectorAll('[role=button],[role=switch],[role=checkbox],[role=radio]'))
      .filter(el=>(el.getAttribute('aria-label')||el.textContent||'').trim()===${JSON.stringify(label)})
      .map(el=>{
        const bounds=el.getBoundingClientRect();
        return {
          disabled:el.getAttribute('aria-disabled')==='true',
          hidden:!!el.closest('[aria-hidden=true]'),
          hasArea:bounds.width>0&&bounds.height>0,
          inViewport:bounds.bottom>0&&bounds.top<innerHeight&&bounds.right>0&&bounds.left<innerWidth,
        };
      })`);
    console.error('Fixture control shape',JSON.stringify(shape));
    throw new Error(`Timed out waiting for painted button ${label}`);
  }

  async fill(page, label, value) {
    // Flutter 3.50 can retain a zero-sized editing node with the same label.
    // Choose the rendered input before focusing or editing; a stale node's
    // value is not evidence that the user-visible form accepted the text.
    const selector=`Array.from(document.querySelectorAll('input,textarea,[role=textbox]')).find(el=>{
      const bounds=el.getBoundingClientRect();
      const labels=(el.getAttribute('aria-label')||el.getAttribute('placeholder')||'').split('\\n');
      return labels.some(part=>part.trim()===${JSON.stringify(label)})
        &&!el.readOnly&&!el.disabled&&!el.closest('[aria-hidden=true]')
        &&bounds.width>0&&bounds.height>0;
    })`;
    try {
      await this.wait(page,`(()=>{const field=${selector};if(!field)return false;field.focus();return true;})()`,{label:`editable fixture field: ${label}`});
    } catch (error) {
      // Diagnose shape/label matching only. Never return field values or text.
      const shape = await page.evaluate(`Array.from(document.querySelectorAll('input,textarea,[role=textbox]')).map(el=>({tag:el.tagName,readOnly:el.readOnly===true,labelMatches:(el.getAttribute('aria-label')||'')===${JSON.stringify(label)},labelContains:(el.getAttribute('aria-label')||'').includes(${JSON.stringify(label)}),placeholderMatches:(el.getAttribute('placeholder')||'')===${JSON.stringify(label)}}))`);
      console.error('Fixture field shape', JSON.stringify(shape));
      throw error;
    }
    await delay(50);
    const modifiers=process.platform==='darwin'?4:2;
    await page.send('Input.dispatchKeyEvent',{type:'keyDown',key:'a',code:'KeyA',modifiers});
    await page.send('Input.dispatchKeyEvent',{type:'keyUp',key:'a',code:'KeyA',modifiers});
    await page.send('Input.insertText',{text:value});
    await this.wait(page,`(${selector})?.value===${JSON.stringify(value)}`,{label:'fixture field accepted input'});
  }

  async upload(page, label, filename) {
    await this.wait(page,`Array.from(document.querySelectorAll('[role=button]')).some(el=>(el.getAttribute('aria-label')||el.textContent||'').trim()===${JSON.stringify(label)})`,{label:`file upload control ${label}`});
    await page.send('Page.setInterceptFileChooserDialog',{enabled:true});
    let listener,timer;
    const chooser=new Promise((resolve,reject)=>{
      timer=setTimeout(()=>{this.events.delete(listener);reject(new Error('Fixture file chooser did not open'));},30000);
      listener=message=>{if(message.sessionId===page.sessionId&&message.method==='Page.fileChooserOpened'){
        clearTimeout(timer);this.events.delete(listener);resolve(message.params);
      }};
      this.events.add(listener);
    });
    // Attach rejection handling immediately while the async click is pending.
    // Any failure must reach the caller's cleanup instead of terminating Node.
    chooser.catch(()=>{});
    try {
      await this.click(page,label);
      const event=await chooser;
      assert.ok(event.backendNodeId,'The fixture upload must come from the app file input');
      await page.send('DOM.setFileInputFiles',{files:[filename],backendNodeId:event.backendNodeId});
    } finally {clearTimeout(timer);this.events.delete(listener);await page.send('Page.setInterceptFileChooserDialog',{enabled:false});}
  }

  async stopBrowser() {
    if(!this.process)return;
    // A signalled process keeps exitCode null and sets signalCode instead.
    const running=()=>this.process.exitCode==null&&this.process.signalCode==null;
    const settle=async tries=>{for(let count=0;count<tries&&running();count++)await delay(100);};
    if(running()) {
      await this.command('Browser.close').catch(()=>{});
      await settle(100);
      if(running()){this.process.kill('SIGTERM');await settle(50);}
      if(running()){this.process.kill('SIGKILL');await settle(20);}
    }
    this.socket?.close(); this.process=null;
    for(const request of this.pending.values()){clearTimeout(request.timer);request.reject(new Error('Isolated browser stopped'));}
    this.pending.clear(); this.events.clear();
  }

  async cleanup() {
    await this.stopBrowser();
    if(this.server)await new Promise(resolve=>this.server.close(resolve));
    assert.ok(path.basename(this.profile).startsWith('gleec-browser-release-'));
    // Chrome helpers can still be writing the profile after the browser
    // exits. Cleanup runs in each suite's `finally`, so a throw here would
    // replace the suite's own failure with ENOTEMPTY.
    try {fs.rmSync(this.profile,{recursive:true,force:true,maxRetries:10,retryDelay:200});}
    catch(error){console.warn(`Isolated browser profile not removed (${error.code ?? error.name})`);}
  }
}

module.exports={LocalBrowser,delay};
