# Patches the compiled bar-gruvvy-watermelon pack in place:
#   1. weather provider dropped; the temperature slot reads the machine's ACPI
#      thermal zone through shellExec instead (see cpu-temp.ps1).
#   2. center pill (focused window title) uses the taskbar start-icon colors,
#      and polls GlazeWM because it has no title-changed event.
#   3. 24h clock, Cascadia Mono, fixed yellow temperature icon.
#
# Idempotent - re-run after a pack update, it re-applies whatever is missing.
param(

    [double]$PillStroke = 0.5, # px of -webkit-text-stroke on the center pill, fattens the text
    [int]$TempSeconds = 10,    # how often the thermal zone is polled
    [int]$TitleMs = 300,       # how often the focused window title is re-read
    [string]$TempColor = '#E5C76B',   # sun icon, fixed - no ramp
    [string]$BarFont = "'Cascadia Mono'",
    [switch]$Revert
)
$ErrorActionPreference = 'Stop'

$pack = Get-ChildItem "$env:APPDATA\zebar\downloads" -Directory -Filter 'zacccharv.bar-gruvvy-watermelon@*' |
        Sort-Object Name | Select-Object -Last 1
if (-not $pack) { throw 'pack not installed' }
$js   = Join-Path $pack.FullName 'dist\assets\bar.glazewm-a6zTGHRW.js'
$css  = Join-Path $pack.FullName 'dist\assets\bar-CzgcAVql.css'
$pkg  = Join-Path $pack.FullName 'zpack.json'

# The temperature slot reads the ACPI thermal zone instead of the weather now,
# which means the widget has to be allowed to run one specific command. The
# regex pins it to exactly this script - no other powershell invocation passes.
$tempScript = Join-Path $PSScriptRoot 'cpu-temp.ps1'
$tempArgs   = '"-NoProfile","-ExecutionPolicy","Bypass","-File","' + ($tempScript -replace '\\', '\\') + '"'
$tempRegex  = '^' + [regex]::Escape("-NoProfile -ExecutionPolicy Bypass -File $tempScript") + '$'

foreach ($f in $js, $css, $pkg) {
    if (-not (Test-Path "$f.orig")) { Copy-Item $f "$f.orig" }
    Copy-Item "$f.orig" $f -Force   # always patch a pristine bundle
}

if (-not $Revert) {
    $edits = @(
        # The weather provider is gone: that slot shows the machine's own
        # temperature now, so there is nothing left to fetch from open-meteo
        # (and no ipinfo lookup left to fail).
        @{ file = $js
           from = 'weather:{type:"weather"},'
           to   = '' },
        # temperature = ACPI thermal zone, polled through shellExec. Keeps the
        # last good reading, so a failed poll shows a stale number, never 0.
        @{ file = $js
           from = 'He(di(r.raw,Q(()=>t.weather?.celsiusTemp)))'
           to   = 'He(di(r.raw,(()=>{const[_ct,_sct]=ze(null);const _rd=async()=>{try{const _o=await ge.shellExec("powershell",[' +
                  $tempArgs + ']);const _v=parseFloat(String(_o?.stdout??"").trim());if(!isNaN(_v))_sct(_v)}catch(_e){}};_rd();' +
                  "setInterval(_rd,$($TempSeconds * 1000));return _ct})()))" },
        # NVIDIA VRAM: query only the two requested fields, every 10 seconds.
        @{ file = $js
           from = 'function Xb(){const t=_n(),e=ci(0),n=ci(0),r=ci(0);'
           to   = 'function Xb(){const t=_n(),e=ci(0),n=ci(0),r=ci(0);const[_vram,_setVram]=ze(null);let _busy=false;const _readVram=async()=>{if(_busy)return;_busy=true;try{const o=await ge.shellExec("nvidia-smi",["--query-gpu=memory.used,memory.total","--format=csv,noheader,nounits"]);const m=String(o?.stdout??"").trim().split(/\r?\n/)[0].match(/^\s*(\d+)\s*,\s*(\d+)\s*$/);_setVram(m&&+m[2]>0?`${(+m[1]/1024).toFixed(1)}/${(+m[2]/1024).toFixed(1)}G`:null)}catch(_e){_setVram(null)}finally{_busy=false}};_readVram();const _vTimer=setInterval(_readVram,10000);Sr(()=>clearInterval(_vTimer));' },
        @{ file = $js
           from = 'vt(()=>Math.round(n.get()).toLocaleString(void 0,{})),"%"]}}),D(ui,{get children(){return[D(Rv,'
           to   = 'vt(()=>Math.round(n.get()).toLocaleString(void 0,{})),"%"]}}),D(ui,{get children(){return[D(Pv,{class:"w-4 h-4 text-gruvvy-watermelon-lavender"}),"VRAM ",vt(()=>_vram()??"--")]}}),D(ui,{get children(){return[D(Rv,' },
        # drop the temperature color ramp entirely - it was built for weather
        # (topped out at 25C, so any machine reading sat on cherry) and the icon
        # is a fixed color now
        @{ file = $js
           from = '{"text-gruvvy-watermelon-mint":r.get()<=-20,"text-gruvvy-watermelon-watermelon":r.get()<=-10,"text-gruvvy-watermelon-lavender":r.get()<=5,"text-gruvvy-watermelon-raspberry":r.get()<=14,"text-gruvvy-watermelon-peach":r.get()<=25,"text-gruvvy-watermelon-cherry":r.get()>=25}'
           to   = '{"temp-icon":!0}' },
        # allow that one command, and nothing else
        @{ file = $pkg
           from = '"shellCommands": []'
           to   = '"shellCommands": [{ "program": "powershell", "argsRegex": "' + ($tempRegex -replace '\\', '\\' -replace '"', '\"') + '" }, { "program": "nvidia-smi", "argsRegex": "^--query-gpu=memory[.]used,memory[.]total --format=csv,noheader,nounits$" }]' },
        # GlazeWM has no title-changed event (its event enum stops at
        # workspace_updated), so the center pill only refreshed on focus
        # changes - switching browser tabs left the old title sitting there.
        # Poll the workspace tree instead, and only emit when the tree actually
        # differs, so the workspace pills don't re-render every tick.
        @{ file = $js
           from = 'n.output(a),i??=await s.subscribe(Ge.ALL,o);'
           to   = 'n.output(a),i??=await s.subscribe(Ge.ALL,o),(()=>{let _prev="";setInterval(async()=>{try{const _d=await d();' +
                  'const _k=JSON.stringify(_d.focusedWorkspace??null);if(_k===_prev)return;_prev=_k;a={...a,..._d};n.output(a)}catch(_e){}},' +
                  "$TitleMs)})();" },
        # center pill: same marquee as the media player - scroll long titles
        @{ file = $js
           from = 'function i1(){const t=_n(),e=Q(()=>t.glazewm?.focusedMonitor.id===t.glazewm?.currentMonitor.id),n=Q(()=>{let r=t.glazewm?.focusedWorkspace.children.find(i=>i.hasFocus);if(!r)return"-";let s=0;for(;r?.type!=="window"&&s<s1;)r=r?.children.find(i=>i.hasFocus),s++;return r?.type==="window"?r.title:"-"});return D(On,{class:"text-ellipsis whitespace-nowrap max-w-[200px] 2xl:max-w-[350px] lg:max-w-[200px]",get children(){var r=r1();return qe(r,n),it(s=>{var i=n(),a={"text-gruvvy-watermelon-muted hover:text-inherit":!e()};return i!==s.e&&tr(r,"title",s.e=i),s.t=$l(r,a,s.t),s},{e:void 0,t:void 0}),r}})}'
           to   = 'var _gwMq=Ut(`<div class="overflow-clip max-w-[200px] 2xl:max-w-[350px] lg:max-w-[200px] inline-flex justify-start items-center"><span class="whitespace-nowrap absolute opacity-0 pointer-events-none block w-fit">`);function i1(){const t=_n(),e=Q(()=>t.glazewm?.focusedMonitor.id===t.glazewm?.currentMonitor.id),n=Q(()=>{let r=t.glazewm?.focusedWorkspace.children.find(i=>i.hasFocus);if(!r)return"-";let s=0;for(;r?.type!=="window"&&s<s1;)r=r?.children.find(i=>i.hasFocus),s++;return r?.type==="window"?r.title:"-"});const[_md,_smd]=ze(20),[_mr,_smr]=ze(!1);let _mt,_mc,_mo=null;He(Fd(n,c=>{if(!_mt||!_mc||!c){_smd(0),_smr(!1);return}function u(){setTimeout(()=>{_smd(0),_smr(!1),_mt&&_mc&&(_smd(Wv(_mt,_mc)),_smr(Zv(_mt,_mc)))},500)}const d=requestAnimationFrame(()=>{try{u()}catch(f){_smd(0),_smr(!1)}});return _mo||(_mo=new ResizeObserver(()=>{u()})),_mo.observe(_mc),_mo.observe(_mt),u(),Sr(()=>{_mo&&(_mo.disconnect(),_mo=null)}),()=>cancelAnimationFrame(d)}));return D(On,{get children(){var c=_gwMq(),u=c.firstChild;_mc=c,_mt=u;qe(u,n);qe(c,D(It.span,{class:"block w-fit",get animate(){return{x:_mr()&&_mt&&_mc?zv(_mt,_mc):0}},get transition(){return{duration:_mr()?_md():.25,repeat:_mr()?1/0:0,easing:_mr()?"linear":[.32,.72,0,1]}},get children(){return D(Hn,{get when(){return _mr()},get fallback(){return n()},get children(){return[vt(()=>n())," | ",vt(()=>n())]}})}}),null);it(s=>{var i=n(),a={"text-gruvvy-watermelon-muted hover:text-inherit":!e()};return i!==s.e&&tr(c,"title",s.e=i),s.t=$l(c,a,s.t),s},{e:void 0,t:void 0});return c}})}' },
        # media player: cycle between sessions (whatsapp vs youtube), since
        # currentSession only ever points at the last one that moved
        @{ file = $js
           from = 'function jv(){const t=_n(),[e,n]=ze(20),[r,s]=ze(!1),i=Q(()=>{const c=t.media?.currentSession;if(c)return $v(c)});'
           to   = 'function jv(){const t=_n(),[e,n]=ze(20),[r,s]=ze(!1),[_sx,_ssx]=ze(null),_sl=Q(()=>t.media?.allSessions??[]),_cs=Q(()=>{const l=_sl();if(!l.length)return t.media?.currentSession;const x=_sx(),f=x==null?null:l.find(z=>z.sessionId===x);return f??t.media?.currentSession??l[0]}),_cy=dir=>{const l=_sl();if(l.length<2)return;const cu=_cs(),at=Math.max(0,l.findIndex(z=>z.sessionId===cu?.sessionId));_ssx(l[(at+dir+l.length)%l.length].sessionId)},i=Q(()=>{const c=_cs();if(c)return $v(c)});' },
        @{ file = $js
           from = 'return[D(It.button,{class:"hover:text-gruvvy-watermelon-mint text-2xl origin-left inline-flex items-center mr-2",'
           to   = 'return[D(Hn,{get when(){return _sl().length>1},get children(){return D(It.button,{class:"hover:text-gruvvy-watermelon-mint origin-left inline-flex items-center mr-1 text-lg",title:"Sessao anterior",onClick:()=>_cy(-1),get children(){return"\u2039"}})}}),D(Hn,{get when(){return _sl().length>1},get children(){return D(It.button,{class:"hover:text-gruvvy-watermelon-mint origin-left inline-flex items-center mr-2 text-lg",title:"Proxima sessao",onClick:()=>_cy(1),get children(){return"\u203a"}})}}),D(It.button,{class:"hover:text-gruvvy-watermelon-mint text-2xl origin-left inline-flex items-center mr-2",' },
        # animate the workspace chips on switch
        @{ file = $js
           from = 'class:"origin-left transition-colors h-[90%] px-2 py-2 rounded-full overflow-visible hover:bg-gruvvy-watermelon-mint hover:text-gruvvy-watermelon-base border-solid border-t-1 border-transparent inline-flex items-center justify-center",get classList(){return{"text-gruvvy-watermelon-base font-bold bg-gruvvy-watermelon-watermelon":a().isDisplayed,"px-2":n()===tt.icons&&!a().isDisplayed}}'
           to   = 'class:"origin-left gw-ws h-[90%] px-2 py-2 rounded-full overflow-visible hover:bg-gruvvy-watermelon-mint hover:text-gruvvy-watermelon-base border-solid border-t-1 border-transparent inline-flex items-center justify-center",get classList(){return{"text-gruvvy-watermelon-base font-bold bg-gruvvy-watermelon-watermelon gw-ws-on":a().isDisplayed,"px-2":n()===tt.icons&&!a().isDisplayed}}' },
        # 24h clock (luxon "t" is locale time, i.e. 3:54 PM here)
        @{ file = $js
           from = 'date:{type:"date",formatting:"t"}'
           to   = 'date:{type:"date",formatting:"HH:mm"}' },
        # center pill: green fill + dark ink, like the taskbar start button
        @{ file = $js
           from = 'class:"justify-self-center"'
           to   = 'class:"justify-self-center pill-center bg-gruvvy-watermelon-watermelon text-gruvvy-watermelon-base border-gruvvy-watermelon-watermelon font-bold"' },
        # the pack asks for Hack Nerd Font Mono, which wasn't installed - the
        # whole bar was falling back to Consolas
        @{ file = $css
           from = 'font-family:Hack Nerd Font Mono,ui-monospace,monospace'
           to   = "font-family:$BarFont,ui-monospace,monospace" },
        # tailwind only emits utilities it sees at build time
        @{ file = $css
           from = ''
           to   = "`n.border-gruvvy-watermelon-watermelon{border-color:var(--color-gruvvy-watermelon-watermelon)}" +
                  "`n.pill-center{-webkit-text-stroke:${PillStroke}px currentColor}" +
                  # unlayered, so it beats the tailwind text-* utilities
                  "`n.temp-icon{color:$TempColor}" +
                  # workspace chips: motion owns `transform` inline, so the switch is
                  # animated through color and a ring instead of a scale
                  "`n.gw-ws{transition:background-color .3s cubic-bezier(0,0,.2,1),color .3s cubic-bezier(0,0,.2,1),box-shadow .3s cubic-bezier(0,0,.2,1),opacity .3s cubic-bezier(0,0,.2,1);opacity:.6}" +
                  "`n.gw-ws-on{opacity:1;box-shadow:0 0 0 2px rgba(128,229,179,.45)}" }
    )

    foreach ($e in $edits) {
        $text = [IO.File]::ReadAllText($e.file)
        if ($e.from -eq '') {
            [IO.File]::WriteAllText($e.file, $text + $e.to)
        } elseif ($text.Contains($e.from)) {
            [IO.File]::WriteAllText($e.file, $text.Replace($e.from, $e.to))
        } else {
            throw "anchor not found in $($e.file): $($e.from)"
        }
    }
}

# WebView2 caches the bundle for 7 days (zpack caching.defaultDuration), so the
# edit is invisible until its HTTP cache is dropped. Local Storage is left alone.
Stop-Process -Name zebar -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500
$profileDir = "$env:APPDATA\zebar\webview-cache\zacccharv.bar-gruvvy-watermelon\EBWebView\Default"
foreach ($c in 'Cache', 'Code Cache') {
    Remove-Item (Join-Path $profileDir $c) -Recurse -Force -ErrorAction SilentlyContinue
}
Start-Process (Join-Path $env:ProgramFiles 'glzr.io\Zebar\zebar.exe')
Write-Output ($(if ($Revert) { 'reverted' } else { 'patched' }) + ' - zebar restarted')
