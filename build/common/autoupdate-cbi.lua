require("luci.sys")
require("luci.dispatcher")

m=Map("autoupdate",translate("AutoUpdate"),translate("AutoUpdate LUCI supports one-click firmware upgrade and scheduled upgrade"))

s=m:section(TypedSection,"login","")
s.addremove=false
s.anonymous=true

o = s:option(Flag, "enable", translate("Enable AutoUpdate"),translate("Automatically update firmware during the specified time"))
o.default = 0
o.optional = false

week=s:option(ListValue,"week",translate("xWeek Day"))
week:value(7,translate("Everyday"))
week:value(1,translate("Monday"))
week:value(2,translate("Tuesday"))
week:value(3,translate("Wednesday"))
week:value(4,translate("Thursday"))
week:value(5,translate("Friday"))
week:value(6,translate("Saturday"))
week:value(0,translate("Sunday"))
week.default=0

hour=s:option(Value,"hour",translate("xHour"))
hour.datatype = "range(0,23)"
hour.rmempty = false

pass=s:option(Value,"minute",translate("xMinute"))
pass.datatype = "range(0,59)"
pass.rmempty = false

local github_url = luci.sys.exec("grep Github= /bin/openwrt_info | cut -c8-100")
o=s:option(Value,"github",translate("Github Url"))
o.default=github_url

luci.sys.call ( "/usr/share/autoupdate/Check_Update.sh > /dev/null")
local cloud_version = luci.sys.exec("cat /tmp/cloud_version")
local current_version = luci.sys.exec("grep CURRENT_Version= /etc/openwrt_ver | cut -c17-100")
local current_model = luci.sys.exec("jsonfilter -e '@.model.id' < /etc/board.json | tr ',' '_'")
local firmware_type = luci.sys.exec("grep CURRENT_Model= /etc/openwrt_ver | cut -c15-100")
local luci_edition = luci.sys.exec("grep NEI_Luci= /etc/openwrt_ver | cut -c10-100")
local status_url = luci.dispatcher.build_url("admin", "system", "autoupdate", "status")

status = s:option(DummyValue, "_upgrade_status", translate("升级状态"))
status.rawhtml = true
status.cfgvalue = function()
	return [==[
<div id="au-card" class="au-card is-idle">
  <div class="au-head">
    <span class="au-badge" id="au-badge"></span>
    <span class="au-title">升级状态</span>
    <span class="au-time" id="au-time">—</span>
  </div>
  <div class="au-msg" id="au-msg"></div>
  <div class="au-progress">
    <div class="au-bar"><div class="au-fill" id="au-fill"></div></div>
    <span class="au-pct" id="au-pct">0%</span>
  </div>
  <div class="au-steps" id="au-steps">
    <div class="au-step"><i></i><span>准备</span></div>
    <div class="au-step"><i></i><span>检查</span></div>
    <div class="au-step"><i></i><span>下载</span></div>
    <div class="au-step"><i></i><span>校验</span></div>
    <div class="au-step"><i></i><span>写入</span></div>
  </div>
</div>
<style>
#au-card{
  --au-accent:var(--theme-primary,var(--cb-accent,#0891b2));
  --au-accent-strong:var(--theme-secondary,var(--cb-accent-strong,#06b6d4));
  --au-accent-t:var(--primary-soft,var(--cb-accent-t,rgba(8,145,178,.12)));
  --au-card-bg:var(--bg-card,var(--cb-card,#fff));
  --au-border:var(--border-subtle,var(--cb-border,#e2e8f0));
  --au-text:var(--text-primary,var(--cb-text,#0f172a));
  --au-text-2:var(--text-secondary,var(--cb-text-2,#334155));
  --au-text-3:var(--text-muted,var(--cb-text-3,#64748b));
  --au-track:var(--surface-3,var(--cb-seg-track,rgba(148,163,184,.22)));
  --au-chip:var(--bg-elevated,var(--cb-chip,rgba(148,163,184,.10)));
  --au-chip-edge:var(--border-hairline,var(--cb-chip-edge,transparent));
  --au-shadow:var(--kpi-card-shadow,var(--cb-shadow,0 2px 10px rgba(0,0,0,.06)));
  position:relative;overflow:hidden;margin:2px 0 6px;padding:15px 17px;
  background:linear-gradient(135deg,var(--au-accent-t),transparent 62%),var(--au-card-bg);
  border:1px solid var(--au-border);border-radius:12px;
  box-shadow:var(--au-shadow);font-family:var(--font-sans,inherit);color:var(--au-text);
}
#au-card:after{content:"";position:absolute;inset:0;pointer-events:none;opacity:0;
  background:linear-gradient(105deg,transparent 38%,rgba(127,127,127,.14) 50%,transparent 62%)}
#au-card.is-running:after{opacity:1;animation:au-shine 2.8s linear infinite}
@keyframes au-shine{from{transform:translateX(-100%)}to{transform:translateX(100%)}}
#au-card .au-head{display:flex;align-items:center;gap:10px;margin-bottom:9px}
#au-card .au-badge{width:30px;height:30px;flex:0 0 auto;border-radius:9px;display:grid;place-items:center;
  background:var(--au-accent-t);color:var(--au-accent)}
#au-card .au-badge svg{width:17px;height:17px}
#au-card.is-running .au-badge svg{animation:au-spin 1.8s linear infinite}
@keyframes au-spin{to{transform:rotate(360deg)}}
#au-card .au-title{font-size:14px;font-weight:700;color:var(--au-text);letter-spacing:.02em}
#au-card .au-time{margin-left:auto;font:11px/1 var(--font-mono,var(--cb-mono,monospace));color:var(--au-text-3);
  background:var(--au-chip);border:1px solid var(--au-chip-edge);
  border-radius:99px;padding:5px 9px;white-space:nowrap}
#au-card .au-msg{min-height:20px;padding:1px 0 11px;font-size:13px;line-height:1.6;
  color:var(--au-text-2);overflow-wrap:anywhere}
/* 空闲与普通升级阶段只保留进度条；写入阶段显示明确的防断电/重启提示 */
#au-card.is-idle .au-msg,#au-card.is-running:not(.is-flashing) .au-msg{display:none}
#au-card.is-running.is-flashing .au-msg{display:block;color:var(--au-accent)}
#au-card.is-rebooting .au-msg{display:block;color:var(--au-accent)}
#au-card .au-progress{display:flex;align-items:center;gap:12px}
#au-card .au-bar{position:relative;flex:1;height:9px;border-radius:99px;overflow:hidden;
  background:var(--au-track);box-shadow:inset 0 1px 2px rgba(0,0,0,.09)}
#au-card .au-fill{height:100%;width:0;border-radius:99px;
  background:linear-gradient(90deg,var(--au-accent),var(--au-accent-strong));
  box-shadow:0 0 12px var(--au-accent-t);transition:width .8s ease,background .3s}
#au-card.is-flashing .au-fill{
  background:linear-gradient(90deg,var(--au-accent) 25%,var(--au-accent-strong) 50%,var(--au-accent) 75%);
  background-size:200% 100%;animation:au-stripe 1.4s linear infinite}
@keyframes au-stripe{from{background-position:200% 0}to{background-position:-200% 0}}
#au-card .au-pct{min-width:42px;text-align:right;font:600 13px/1 var(--font-mono,var(--cb-mono,monospace));
  color:var(--au-accent);font-variant-numeric:tabular-nums}
#au-card .au-steps{display:flex;justify-content:space-between;gap:4px;margin-top:14px}
#au-card .au-step{flex:1;min-width:0;display:flex;flex-direction:column;align-items:center;gap:6px}
#au-card .au-step i{width:13px;height:13px;border-radius:50%;background:var(--au-track);
  border:2px solid var(--au-border);transition:all .35s}
#au-card .au-step span{font-size:10px;color:var(--au-text-3);white-space:nowrap;transition:color .35s}
#au-card .au-step.done i{background:var(--au-accent);border-color:var(--au-accent)}
#au-card .au-step.done span{color:var(--au-text-2)}
#au-card .au-step.active i{background:var(--au-accent);border-color:var(--au-accent);
  box-shadow:0 0 0 4px var(--au-accent-t);animation:au-pulse 1.5s ease-in-out infinite}
#au-card .au-step.active span{color:var(--au-accent);font-weight:700}
@keyframes au-pulse{50%{box-shadow:0 0 0 7px transparent}}
#au-card.is-error{--au-accent:var(--danger,var(--cb-red,#e64545));--au-accent-strong:var(--danger,var(--cb-red,#e64545));--au-accent-t:var(--pill-alert-bg,var(--cb-red-t,rgba(230,69,69,.12)))}
#au-card.is-done{--au-accent:var(--ok,var(--cb-green,#2c9c69));--au-accent-strong:var(--ok,var(--cb-green,#2c9c69));--au-accent-t:var(--pill-ok-bg,var(--cb-green-t,rgba(44,156,105,.12)))}
#au-card.is-cancelled,#au-card.is-idle{--au-accent:var(--faint,var(--cb-gray,#64748b));--au-accent-strong:var(--faint,var(--cb-gray,#64748b));--au-accent-t:var(--pill-neutral-bg,var(--cb-accent-t,rgba(127,127,127,.1)))}
#au-card.is-error:after,#au-card.is-done:after{opacity:0;animation:none}
html[data-mode="dark"] #au-card{
  --au-card-bg:#101420;--au-border:rgba(148,163,184,.18);--au-text:#f8fafc;
  --au-text-2:#cbd5e1;--au-text-3:#94a3b8;--au-track:rgba(148,163,184,.22);
  --au-chip:rgba(148,163,184,.10);--au-chip-edge:rgba(148,163,184,.18);
  --au-shadow:0 4px 10px -3px rgba(2,6,23,.55);
}
@media(max-width:520px){#au-card .au-step span{font-size:9px}}
</style>
<script>
(function(){
'use strict';
var card=document.getElementById('au-card');
if(!card){return;}
var msg=document.getElementById('au-msg');
var fill=document.getElementById('au-fill');
var pctEl=document.getElementById('au-pct');
var timeEl=document.getElementById('au-time');
var badge=document.getElementById('au-badge');
var steps=[].slice.call(document.querySelectorAll('#au-steps .au-step'));
var statusUrl=]==] .. string.format("%q", status_url) .. [==[;
var ICONS={
  idle:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>',
  running:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M20 12a8 8 0 1 1-2.3-5.6"/><path d="M20 4v5h-5"/></svg>',
  done:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/></svg>',
  error:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16.5v.01"/></svg>',
  cancelled:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M8.5 12h7"/></svg>'
};
var PHASES=[
  {re:/准备运行环境|已开始后台升级|正在下载并校验固件/,p:8,s:0},
  {re:/获取云端固件版本信息/,p:22,s:1},
  {re:/比对云端固件和本地固件版本/,p:34,s:1},
  {re:/正在下载固件/,p:58,s:2},
  {re:/固件下载完成，正在校验文件/,p:74,s:3},
  {re:/固件校验通过，准备升级/,p:84,s:3},
  {re:/正在备份配置/,p:90,s:4},
  {re:/正在写入固件|即将重启/,p:98,s:4}
];
var lastPct=0;
var isFlashing=false;
var flashTimer=null;
var failCount=0;
function stopFlash(){if(flashTimer){window.clearInterval(flashTimer);flashTimer=null;}}
function startFlash(){
  if(flashTimer){return;}
  flashTimer=window.setInterval(function(){
    if(!isFlashing){stopFlash();return;}
    var cur=parseFloat(pctEl.textContent)||98;
    if(cur<99.4){cur=Math.min(99.4,cur+0.1);fill.style.width=cur.toFixed(1)+'%';pctEl.textContent=Math.round(cur)+'%';}
  },1200);
}
function setStatus(raw){
  /* 状态文件里任何被误写进来的标签一律剥离，只显示纯文本 */
  raw=(raw||'').replace(/<[^>]*>/g,'').replace(/^\s+|\s+$/g,'');
  if(!raw){raw='未开始升级';}
  var m=raw.match(/^\[([^\]]+)\]\s*/);
  var stamp=m?m[1]:'';
  var text=m?raw.slice(m[0].length).replace(/^\s+|\s+$/g,''):raw;
  msg.textContent=text||'未开始升级';
  timeEl.textContent=stamp||'—';
  var cls='idle',p=0,s=-1,flashing=false;
  if(/升级失败/.test(text)){cls='error';p=lastPct;}
  else if(/测试模式运行完毕/.test(text)){cls='done';p=100;s=5;lastPct=100;}
  else if(/升级已取消/.test(text)){cls='cancelled';p=lastPct;}
  else if(/未开始升级/.test(text)){cls='idle';p=0;lastPct=0;}
  else{
    for(var i=0;i<PHASES.length;i++){
      if(PHASES[i].re.test(text)){cls='running';p=PHASES[i].p;s=PHASES[i].s;lastPct=p;break;}
    }
    if(cls!=='running'){cls='running';p=12;s=0;lastPct=12;}
    if(/正在写入固件|即将重启/.test(text)){flashing=true;}
  }
  isFlashing=flashing;
  card.className='au-card is-'+cls+(flashing?' is-flashing':'');
  badge.innerHTML=ICONS[cls]||ICONS.idle;
  fill.style.width=p+'%';
  pctEl.textContent=p+'%';
  for(var j=0;j<steps.length;j++){
    steps[j].className='au-step'+(s>j?' done':'')+(s===j?' active':'');
  }
  if(flashing){
    msg.textContent='正在写入固件,路由器即将自动重启。请勿断电或手动重启,约需 1-3 分钟,期间页面可能暂时无法访问。';
    startFlash();
  }else{
    stopFlash();
  }
}
function showRebooting(){
  stopFlash();
  card.className='au-card is-running is-flashing is-rebooting';
  badge.innerHTML=ICONS.running;
  fill.style.width='100%';
  pctEl.textContent='100%';
  msg.textContent='固件写入完成,路由器正在重启。请等待约 1-3 分钟后重新打开本页面;若页面未自动刷新,请手动刷新。';
  for(var k=0;k<steps.length;k++){steps[k].className='au-step done';}
}
function refreshStatus(){
  if(!window.fetch){return;}
  fetch(statusUrl,{cache:'no-store'}).then(function(r){return r.text();}).then(function(t){
    failCount=0;
    setStatus(t);
  }).catch(function(){
    failCount++;
    if(isFlashing && failCount>=3){showRebooting();}
  });
}
document.addEventListener('click',function(e){
  var t=e.target;
  if(!t){return;}
  var name=t.name||'';
  if(name.indexOf('_button_upgrade_firmware')!==-1){
    setStatus('已开始后台升级，正在准备运行环境');
    if('value' in t){t.value='升级中...';}
    window.setTimeout(function(){t.disabled=true;},200);
  }
},true);
setStatus('');
refreshStatus();
window.setInterval(refreshStatus,2000);
})();
</script>
]==]
end

button_upgrade_firmware = s:option (Button, "_button_upgrade_firmware", translate("升级到最新版本"),
translatef("若有更新可点击上方 手动更新 后请耐心等待至路由器重启.") .. "<br><br>当前固件版本: " .. current_version .. "<br>云端固件版本: " .. cloud_version.. "<br><br>设备名称: " .. current_model .. "<br>内核版本: " .. luci_edition .. "<br>固件类型: " .. firmware_type)
button_upgrade_firmware.inputtitle = translate ("Do Upgrade")
button_upgrade_firmware.write = function()
	luci.sys.call ("echo '已开始后台升级，正在下载并校验固件。请等待路由器自动重启，期间不要断电。' >/tmp/autoupdate_status")
	luci.sys.call ("nohup bash /bin/AutoUpdate.sh -F >/tmp/AutoUpdate.luci.log 2>&1 &")
end

local e=luci.http.formvalue("cbi.apply")
if e then
	io.popen("/etc/init.d/autoupdate restart")
end

return m
